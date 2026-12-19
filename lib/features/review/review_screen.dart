import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/score_mark.dart';
import '../capture/capture_screen.dart';
import 'photo_pane.dart';
import 'question_review.dart';

/// The teacher's desk: the photo of the copy, and the proposed marks.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  /// Points changed on screen and not yet confirmed by the server.
  final _edits = <String, double>{};

  /// Changes not sent yet: a timer leaves this map when it sends.
  final _timers = <String, Timer>{};

  /// Last answer of the server to a change, fresher than the provider.
  Copy? _latest;

  /// Still usable in `dispose`, unlike `ref`.
  late final Api _api = ref.read(apiProvider);

  @override
  void initState() {
    super.initState();
    _api;
  }

  @override
  void dispose() {
    // Leaving right after a change must not lose it.
    _timers.forEach((question, timer) {
      timer.cancel();
      unawaited(
        _api
            .put('/submissions/${widget.id}/scores/$question', {
              'points': _edits[question],
            })
            .then<void>((_) {}, onError: (_) {}),
      );
    });
    super.dispose();
  }

  void _setPoints(String questionId, double points) {
    unawaited(HapticFeedback.selectionClick());
    setState(() => _edits[questionId] = points);
    _timers[questionId]?.cancel();
    // Several taps on "+" make a single request.
    _timers[questionId] = Timer(
      const Duration(milliseconds: 700),
      () => attempt(context, () => _send(questionId)),
    );
  }

  Future<void> _send(String questionId) async {
    _timers.remove(questionId)?.cancel();
    final points = _edits[questionId];
    if (points == null) return;
    try {
      final body = await ref.read(apiProvider).put(
        '/submissions/${widget.id}/scores/$questionId',
        {'points': points},
      );
      if (!mounted) return;
      setState(() {
        _latest = Copy.fromJson(body as Json);
        // Keep a newer change made meanwhile.
        if (_edits[questionId] == points) _edits.remove(questionId);
      });
    } catch (_) {
      if (mounted) setState(() => _edits.remove(questionId));
      rethrow;
    }
  }

  Future<void> _validate(Copy copy) async {
    for (final question in [..._edits.keys]) {
      await _send(question);
    }
    final body = await ref
        .read(apiProvider)
        .post('/submissions/${widget.id}/validate');
    if (!mounted) return;
    unawaited(HapticFeedback.mediumImpact());
    setState(() => _latest = Copy.fromJson(body as Json));
    refreshAssessment(ref, copy.assessmentId);
  }

  Future<void> _next(Copy copy) async {
    final copies = await ref.read(copiesProvider(copy.assessmentId).future);
    if (!mounted) return;
    // Those marked by the AI first, then those to mark by hand.
    final others = copies.where((c) => c.id != copy.id && !c.ai.isRunning);
    final next =
        others.where((c) => c.status == .toReview).firstOrNull ??
        others.where((c) => c.status == .pending).firstOrNull;
    if (next == null) {
      context.pop();
    } else {
      context.pushReplacement('/submissions/${next.id}');
    }
  }

  Future<void> _assign(Copy copy) async {
    final assessment = await ref.read(
      assessmentProvider(copy.assessmentId).future,
    );
    if (!mounted) return;
    final student = await pickStudent(context, assessment.classroomId);
    if (student == null || !mounted) return;
    await attempt(context, () async {
      final body = await ref.read(apiProvider).patch(
        '/submissions/${copy.id}',
        {'studentId': student.id},
      );
      setState(() => _latest = Copy.fromJson(body as Json));
      ref.invalidate(copiesProvider(copy.assessmentId));
    });
  }

  Future<void> _regrade(Copy copy) => attempt(context, () async {
    await ref.read(apiProvider).post('/submissions/${copy.id}/grade');
    setState(() => _latest = null);
    ref.invalidate(copyProvider(widget.id));
    ref.invalidate(copiesProvider(copy.assessmentId));
  });

  Future<void> _delete(Copy copy) async {
    final ok = await confirm(
      context,
      title: 'Supprimer cette copie ?',
      message: 'Ses photos et ses points seront effacés définitivement.',
      action: 'Supprimer',
      danger: true,
    );
    if (!ok || !mounted) return;
    final deleted = await attempt(
      context,
      () => ref.read(apiProvider).delete('/submissions/${copy.id}'),
    );
    if (!deleted || !mounted) return;
    refreshAssessment(ref, copy.assessmentId);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(copyProvider(widget.id));
    // Newer data from the server (a new reading) replaces the local answer.
    ref.listen(copyProvider(widget.id), (_, next) {
      if (next is AsyncData<Copy> && !next.isLoading) {
        setState(() => _latest = null);
      }
    });
    final copy = _latest ?? value.value;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: copy == null ? null : _StudentName(copy, () => _assign(copy)),
        actions: [
          if (copy != null && copy.status != .validated)
            PopupMenuButton<VoidCallback>(
              tooltip: 'Plus d’actions',
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                if (!copy.ai.isRunning)
                  PopupMenuItem(
                    value: () => _regrade(copy),
                    child: const Text('Relancer la correction'),
                  ),
                PopupMenuItem(
                  value: () => _delete(copy),
                  child: const Text('Supprimer la copie'),
                ),
              ],
            ),
        ],
      ),
      bottomNavigationBar: copy == null
          ? null
          : _ValidationBar(
              copy: copy,
              edited: _edits.keys.toSet(),
              onValidate: () => _validate(copy),
              onNext: () => _next(copy),
            ),
      body: AsyncView(
        value: copy == null ? value : AsyncData(copy),
        onRetry: () => ref.invalidate(copyProvider(widget.id)),
        builder: (copy) => LayoutBuilder(
          builder: (context, constraints) {
            final photos = PhotoPane(copyId: copy.id);
            final questions = _questions(copy);
            // Side by side on a tablet or in landscape.
            return constraints.maxWidth >= 700
                ? Row(
                    children: [
                      Expanded(child: photos),
                      Expanded(child: questions),
                    ],
                  )
                : Column(
                    children: [
                      SizedBox(
                        height: constraints.maxHeight * 0.36,
                        child: photos,
                      ),
                      Expanded(child: questions),
                    ],
                  );
          },
        ),
      ),
    );
  }

  Widget _questions(Copy copy) => ListView(
    padding: const .fromLTRB(16, 16, 16, 24),
    children: [
      if (copy.ai.isRunning) ...[
        const Notice(
          icon: Icons.hourglass_empty,
          busy: true,
          text: 'Correction en cours. Les points vont s’afficher ici.',
        ),
        const SizedBox(height: 12),
      ] else if (copy.aiError != null) ...[
        Notice(
          icon: Icons.warning_amber_rounded,
          tone: .warning,
          text: '${aiErrorMessage(copy.aiError)} Vous pouvez noter vous-même.',
          action: ActionButton(
            kind: .text,
            label: 'Relancer',
            onPressed: () => _regrade(copy),
          ),
        ),
        const SizedBox(height: 12),
      ],
      for (final (i, score) in copy.scores.indexed) ...[
        if (score.exercise != null &&
            (i == 0 || copy.scores[i - 1].exercise != score.exercise))
          Padding(
            padding: .only(top: i == 0 ? 0 : 12, bottom: 8),
            child: Text(score.exercise!, style: context.text.titleLarge),
          ),
        QuestionReview(
          key: ValueKey(score.questionId),
          score: score,
          points: _edits[score.questionId] ?? score.points,
          edited: _edits.containsKey(score.questionId),
          step: copy.pointStep,
          onChanged: copy.ai.isRunning
              ? null
              : (points) => _setPoints(score.questionId, points),
        ),
        const SizedBox(height: 10),
      ],
    ],
  );
}

class _StudentName extends ConsumerWidget {
  const _StudentName(this.copy, this.onTap);
  final Copy copy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classroomId = ref
        .watch(assessmentProvider(copy.assessmentId))
        .value
        ?.classroomId;
    final students = classroomId == null
        ? null
        : ref.watch(studentsProvider(classroomId)).value;
    final name = students
        ?.where((s) => s.id == copy.studentId)
        .firstOrNull
        ?.fullName;
    final missing = copy.studentId == null;
    return InkWell(
      borderRadius: .circular(8),
      onTap: onTap,
      child: Padding(
        padding: const .symmetric(horizontal: 8, vertical: 10),
        child: Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            Flexible(
              child: Text(
                missing ? 'Choisir l’élève' : name ?? '…',
                overflow: .ellipsis,
                style: context.text.titleLarge!.copyWith(
                  color: missing ? context.ink.amber : null,
                ),
              ),
            ),
            Icon(
              Icons.expand_more,
              size: 20,
              color: context.colors.onSurfaceVariant,
              semanticLabel: 'Changer d’élève',
            ),
          ],
        ),
      ),
    );
  }
}

class _ValidationBar extends StatelessWidget {
  const _ValidationBar({
    required this.copy,
    required this.edited,
    required this.onValidate,
    required this.onNext,
  });

  final Copy copy;

  /// Questions with points not saved yet.
  final Set<String> edited;
  final Future<void> Function() onValidate, onNext;

  @override
  Widget build(BuildContext context) {
    final validated = copy.status == .validated && edited.isEmpty;
    final missing = copy.scores
        .where((s) => s.points == null && !edited.contains(s.questionId))
        .length;
    final blocker = switch (copy) {
      _ when validated => null,
      Copy(studentId: null) => 'Choisissez l’élève pour valider',
      _ when copy.ai.isRunning => 'Correction en cours',
      _ when missing > 0 =>
        missing > 1
            ? 'Il reste $missing questions à noter'
            : 'Il reste une question à noter',
      _ => null,
    };
    return BottomBar(
      child: Row(
        spacing: 14,
        children: [
          ScoreMark(
            score: copy.totalScore,
            maxScore: copy.maxScore,
            validated: validated,
            size: 96,
          ),
          Expanded(
            child: validated
                ? ActionButton(
                    kind: .outlined,
                    label: 'Copie suivante',
                    icon: Icons.arrow_forward,
                    onPressed: onNext,
                  )
                : Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .stretch,
                    spacing: 4,
                    children: [
                      ActionButton(
                        label: 'Valider la note',
                        icon: Icons.check,
                        onPressed: blocker == null ? onValidate : null,
                      ),
                      if (blocker != null)
                        Text(
                          blocker,
                          textAlign: .center,
                          style: context.text.bodySmall,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
