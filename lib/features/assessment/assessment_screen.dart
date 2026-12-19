import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/outbox.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/score_mark.dart';
import '../capture/outbox_notice.dart';
import '../capture/scanner.dart';

/// One assessment, from its marking scheme to its validated copies.
class AssessmentScreen extends ConsumerWidget {
  const AssessmentScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assessment = ref.watch(assessmentProvider(id));
    final draft = assessment.value?.isDraft ?? true;
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (!draft)
            TextButton.icon(
              onPressed: () => context.push('/assessments/$id/gradebook'),
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text('Relevé'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: draft || assessment.value!.isClosed
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push('/assessments/$id/capture'),
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Photographier'),
            ),
      body: PageWidth(
        child: RefreshIndicator(
          onRefresh: () async {
            refreshAssessment(ref, id);
            await ref.read(assessmentProvider(id).future);
          },
          child: AsyncView(
            value: assessment,
            onRetry: () => ref.invalidate(assessmentProvider(id)),
            builder: (a) => ListView(
              padding: const .fromLTRB(16, 0, 16, 110),
              children: [
                Text(a.title, style: context.text.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  [
                    a.subject,
                    if (a.heldOn case final day?) formatDay(day),
                    'sur ${formatPoints(a.maxScore)}',
                  ].join(' · '),
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: 20),
                OutboxNotice(assessmentId: id),
                if (a.isDraft)
                  _PrepareRubric(assessment: a)
                else ...[
                  _RubricTile(assessmentId: id),
                  const SizedBox(height: 24),
                  _Copies(assessmentId: id, maxScore: a.maxScore),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Before any copy: the marking scheme, drafted by the AI or typed.
class _PrepareRubric extends ConsumerWidget {
  const _PrepareRubric({required this.assessment});
  final Assessment assessment;

  Future<void> _photograph(BuildContext context, WidgetRef ref) async {
    final id = assessment.id;
    final rubric = await ref.read(rubricProvider(id).future);
    if (!context.mounted) return;
    final replace = rubric.questions.isNotEmpty;
    if (replace &&
        !await confirm(
          context,
          title: 'Remplacer votre barème ?',
          message:
              'Les ${rubric.questions.length} questions déjà saisies seront '
              'remplacées par celles lues sur l’épreuve.',
          action: 'Remplacer',
          danger: true,
        )) {
      return;
    }
    final photos = await scanPages();
    if (photos.isEmpty) return;

    final folder = await (await getTemporaryDirectory()).createTemp('exam');
    try {
      final files = <String>[];
      for (final (i, photo) in photos.indexed) {
        final target = p.join(folder.path, '$i.jpg');
        await ref.read(photoShrinkerProvider)(photo, target);
        files.add(target);
      }
      final api = ref.read(apiProvider);
      await api.upload('PUT', '/assessments/$id/exam-pages', files);
      await api.post('/assessments/$id/extraction', {'replace': replace});
    } finally {
      try {
        await folder.delete(recursive: true);
      } on FileSystemException {
        // The system empties its temporary folder anyway.
      }
    }
    ref.invalidate(assessmentProvider(id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The questions appear on the server when the reading ends.
    ref.listen(
      assessmentProvider(assessment.id).select((a) => a.value?.extraction),
      (before, now) {
        if (before != now) ref.invalidate(rubricProvider(assessment.id));
      },
    );
    final rubric = ref.watch(rubricProvider(assessment.id)).value;
    final count = rubric?.questions.length ?? 0;
    final reading = assessment.extraction.isRunning;
    void open() => context.push('/assessments/${assessment.id}/rubric');

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 14,
      children: [
        Text('Préparer le barème', style: context.text.titleLarge),
        Text(
          'Les points et les réponses attendues servent de règle pour toutes '
          'les copies. Vous pourrez tout modifier avant de commencer.',
          style: context.text.bodyMedium!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        if (reading)
          const Notice(
            icon: Icons.hourglass_empty,
            busy: true,
            text:
                'Lecture de l’épreuve en cours. Cela prend environ une minute, '
                'vous pouvez quitter cette page.',
          )
        else if (assessment.extraction == .failed)
          Notice(
            icon: Icons.error_outline,
            tone: .warning,
            text: aiErrorMessage(assessment.extractionError),
          ),
        if (count > 0 && !reading) ...[
          Card(
            child: ListTile(
              contentPadding: const .symmetric(horizontal: 16, vertical: 6),
              leading: const Icon(Icons.checklist_rtl),
              title: const Text('Barème en préparation'),
              subtitle: Text(
                '${plural(count, 'question')}, '
                '${formatPoints(rubric!.total)} points sur '
                '${formatPoints(rubric.maxScore)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: open,
            ),
          ),
          FilledButton(
            onPressed: open,
            child: const Text('Vérifier le barème'),
          ),
          ActionButton(
            kind: .text,
            label: 'Photographier l’épreuve à nouveau',
            onPressed: () => _photograph(context, ref),
          ),
        ] else if (!reading) ...[
          ActionButton(
            icon: Icons.document_scanner_outlined,
            label: 'Photographier l’épreuve',
            onPressed: () => _photograph(context, ref),
          ),
          OutlinedButton(
            onPressed: open,
            child: const Text('Saisir le barème moi-même'),
          ),
        ],
      ],
    );
  }
}

class _RubricTile extends ConsumerWidget {
  const _RubricTile({required this.assessmentId});
  final String assessmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rubric = ref.watch(rubricProvider(assessmentId)).value;
    return Card(
      child: ListTile(
        contentPadding: const .symmetric(horizontal: 16, vertical: 4),
        leading: Icon(
          rubric?.isLocked ?? true ? Icons.lock_outline : Icons.edit_outlined,
        ),
        title: const Text('Barème'),
        subtitle: rubric == null
            ? null
            : Text(
                rubric.isLocked
                    ? plural(rubric.questions.length, 'question')
                    : 'Nouvelle version en préparation',
              ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/assessments/$assessmentId/rubric'),
      ),
    );
  }
}

class _Copies extends ConsumerWidget {
  const _Copies({required this.assessmentId, required this.maxScore});
  final String assessmentId;
  final double maxScore;

  /// What needs the teacher comes first.
  static int _order(CopySummary c) => switch (c.status) {
    _ when c.ai.isRunning => 2,
    .toReview => 0,
    .pending => 1,
    .validated => 3,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locked = ref.watch(
      rubricProvider(
        assessmentId,
      ).select((r) => r.value?.isLocked ?? false ? r.value!.id : null),
    );
    return AsyncView(
      value: ref.watch(copiesProvider(assessmentId)),
      onRetry: () => ref.invalidate(copiesProvider(assessmentId)),
      builder: (items) {
        if (items.isEmpty) {
          return const EmptyState(
            icon: Icons.document_scanner_outlined,
            title: 'Aucune copie',
            message:
                'Photographiez les copies l’une après l’autre, même sans '
                'réseau : elles partiront dès que possible.',
          );
        }
        final copies = [...items]
          ..sort((a, b) => _order(a).compareTo(_order(b)));
        final outdated = locked == null
            ? 0
            : items.where((c) => c.rubricVersionId != locked).length;
        return Column(
          crossAxisAlignment: .stretch,
          children: [
            Text(plural(items.length, 'copie'), style: context.text.titleLarge),
            const SizedBox(height: 12),
            if (outdated > 0) ...[
              Notice(
                icon: Icons.history,
                tone: .warning,
                text:
                    '${plural(outdated, 'copie corrigée', 'copies corrigées')} '
                    'avec un ancien barème.',
                action: ActionButton(
                  kind: .text,
                  label: 'Corriger à nouveau',
                  onPressed: () async {
                    final result = await ref
                        .read(apiProvider)
                        .post('/assessments/$assessmentId/regrade');
                    refreshAssessment(ref, assessmentId);
                    if (context.mounted) {
                      showMessage(
                        context,
                        '${plural(result['queued'] as int, 'copie envoyée', 'copies envoyées')} à la correction.',
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              child: Column(
                children: [
                  for (final (i, copy) in copies.indexed) ...[
                    if (i > 0) const Divider(),
                    _CopyTile(copy, maxScore),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CopyTile extends StatelessWidget {
  const _CopyTile(this.copy, this.maxScore);
  final CopySummary copy;
  final double maxScore;

  @override
  Widget build(BuildContext context) {
    final (label, icon, tone) = switch (copy) {
      CopySummary(ai: .queued || .processing) => (
        'Correction en cours',
        Icons.hourglass_empty,
        Tone.neutral,
      ),
      CopySummary(status: .validated) => ('Validée', Icons.check, Tone.success),
      CopySummary(status: .toReview) => (
        'À valider',
        Icons.rate_review_outlined,
        Tone.info,
      ),
      CopySummary(aiError: _?) => (
        'À corriger vous-même',
        Icons.warning_amber_rounded,
        Tone.warning,
      ),
      CopySummary(ai: .done) => (
        'Questions à compléter',
        Icons.warning_amber_rounded,
        Tone.warning,
      ),
      _ => ('À corriger', Icons.edit_outlined, Tone.neutral),
    };
    final name =
        copy.studentName ??
        (copy.detectedName == null
            ? 'Élève à choisir'
            : '« ${copy.detectedName} »');
    return InkWell(
      onTap: () => context.push('/submissions/${copy.id}'),
      child: Padding(
        padding: const .fromLTRB(16, 12, 12, 12),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 6,
                children: [
                  Text(name, style: context.text.titleMedium),
                  Pill(label, icon: icon, tone: tone),
                ],
              ),
            ),
            if (copy.totalScore != null)
              ScoreMark(
                score: copy.totalScore,
                maxScore: maxScore,
                validated: copy.status == .validated,
                size: 74,
              )
            else
              Icon(Icons.chevron_right, color: context.colors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
