import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import 'question_form.dart';

/// The marking scheme: checked by the teacher, then locked before grading.
class RubricScreen extends ConsumerWidget {
  const RubricScreen({super.key, required this.assessmentId});
  final String assessmentId;

  String get _path => '/assessments/$assessmentId/rubric';

  Future<void> _save(WidgetRef ref, Rubric rubric) async {
    await ref.read(apiProvider).put(_path, rubric.toJson());
    ref.invalidate(rubricProvider(assessmentId));
    await ref.read(rubricProvider(assessmentId).future);
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Rubric rubric, [
    int? index,
  ]) async {
    final previous = index == null ? null : rubric.questions[index];
    final result = await showFormSheet<QuestionEdit>(
      context,
      title: previous == null ? 'Nouvelle question' : 'Modifier la question',
      builder: (_) => QuestionForm(
        question: previous,
        exercise: rubric.questions.lastOrNull?.exercise,
        pointStep: rubric.pointStep,
      ),
    );
    if (result == null || !context.mounted) return;
    final questions = [...rubric.questions];
    switch (result) {
      case QuestionDeleted():
        questions.removeAt(index!);
      case QuestionSaved(:final question) when index == null:
        questions.add(question);
      case QuestionSaved(:final question):
        questions[index!] = question;
    }
    await attempt(
      context,
      () => _save(ref, rubric.copyWith(questions: questions)),
    );
  }

  Future<void> _rules(
    BuildContext context,
    WidgetRef ref,
    Rubric rubric,
  ) async {
    final changed = await showFormSheet<Rubric>(
      context,
      title: 'Règles de notation',
      builder: (_) => _RulesForm(rubric),
    );
    if (changed != null && context.mounted) {
      await attempt(context, () => _save(ref, changed));
    }
  }

  Future<void> _lock(BuildContext context, WidgetRef ref) async {
    final ok = await confirm(
      context,
      title: 'Verrouiller le barème ?',
      message:
          'Toutes les copies seront notées avec ces règles. Pour le modifier '
          'ensuite, vous créerez une nouvelle version.',
      action: 'Verrouiller',
    );
    if (!ok) return;
    await ref.read(apiProvider).post('$_path/lock');
    ref.invalidate(rubricProvider(assessmentId));
    refreshAssessment(ref, assessmentId);
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _newVersion(BuildContext context, WidgetRef ref) async {
    final ok = await confirm(
      context,
      title: 'Modifier le barème ?',
      message:
          'Une nouvelle version sera ouverte. Les copies déjà corrigées '
          'gardent leur note jusqu’à ce que vous demandiez une nouvelle '
          'correction.',
      action: 'Modifier',
    );
    if (!ok) return;
    await ref.read(apiProvider).post('$_path/versions');
    ref.invalidate(rubricProvider(assessmentId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(rubricProvider(assessmentId));
    final notes =
        ref.watch(assessmentProvider(assessmentId)).value?.extractionNotes ??
        const [];
    final rubric = value.value;
    final editable = rubric != null && !rubric.isLocked;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Barème'),
        actions: [
          if (editable)
            IconButton(
              tooltip: 'Règles de notation',
              icon: const Icon(Icons.tune),
              onPressed: () => _rules(context, ref, rubric),
            ),
        ],
      ),
      bottomNavigationBar: rubric == null
          ? null
          : _BottomBar(
              rubric: rubric,
              onLock: () => _lock(context, ref),
              onNewVersion: () => _newVersion(context, ref),
            ),
      body: PageWidth(
        child: AsyncView(
          value: value,
          onRetry: () => ref.invalidate(rubricProvider(assessmentId)),
          builder: (rubric) => ListView(
            padding: const .fromLTRB(16, 4, 16, 24),
            children: [
              if (editable && notes.isNotEmpty) ...[
                Notice(
                  icon: Icons.fact_check_outlined,
                  tone: .warning,
                  text: 'À vérifier :\n${notes.map((n) => '• $n').join('\n')}',
                ),
                const SizedBox(height: 16),
              ],
              for (final (i, q) in rubric.questions.indexed) ...[
                if (q.exercise != null &&
                    (i == 0 || rubric.questions[i - 1].exercise != q.exercise))
                  Padding(
                    padding: .only(top: i == 0 ? 0 : 14, bottom: 8),
                    child: Text(q.exercise!, style: context.text.titleLarge),
                  ),
                _QuestionCard(
                  question: q,
                  onTap: editable ? () => _edit(context, ref, rubric, i) : null,
                ),
                const SizedBox(height: 8),
              ],
              if (rubric.questions.isEmpty)
                Padding(
                  padding: const .symmetric(vertical: 24),
                  child: Text(
                    'Ajoutez une question par réponse à noter, avec ses points '
                    'et la réponse attendue.',
                    style: context.text.bodyMedium,
                  ),
                ),
              if (editable)
                OutlinedButton.icon(
                  onPressed: () => _edit(context, ref, rubric),
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter une question'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.question, this.onTap});
  final RubricQuestion question;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const .fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: .start,
          spacing: 12,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 30),
              child: Text(question.label, style: context.text.titleMedium),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 6,
                children: [
                  if (question.prompt case final prompt?)
                    Text(prompt, maxLines: 3, overflow: .ellipsis),
                  if (question.expectedAnswer case final answer?)
                    Text(
                      'Réponse : $answer',
                      maxLines: 3,
                      overflow: .ellipsis,
                      style: context.text.bodySmall,
                    )
                  else
                    const Pill(
                      'Sans réponse attendue',
                      icon: Icons.help_outline,
                      tone: .warning,
                    ),
                  if (question.steps.isNotEmpty)
                    Text(
                      question.steps
                          .map((s) => '${s.label} ${formatPoints(s.points)}')
                          .join(' + '),
                      style: context.text.bodySmall,
                    ),
                  if (question.isBonus) const Pill('Bonus', tone: .info),
                ],
              ),
            ),
            Text(
              '${formatPoints(question.maxPoints)} pt',
              style: context.text.titleMedium!.copyWith(fontFeatures: tabular),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The total, always visible: the rubric locks only when it is right.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.rubric,
    required this.onLock,
    required this.onNewVersion,
  });

  final Rubric rubric;
  final Future<void> Function() onLock, onNewVersion;

  @override
  Widget build(BuildContext context) {
    final gap = rubric.maxScore - rubric.total;
    final right = gap.abs() < 0.001;
    return BottomBar(
      child: Row(
        spacing: 16,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .start,
              children: [
                Text(
                  maxLines: 1,
                  softWrap: false,
                  '${formatPoints(rubric.total)} / ${formatPoints(rubric.maxScore)}',
                  style: context.text.headlineSmall!.copyWith(
                    fontFeatures: tabular,
                    color: right ? null : context.ink.amber,
                  ),
                ),
                Text(
                  right
                      ? 'Total correct'
                      : gap > 0
                      ? 'Il manque ${formatPoints(gap)} point${gap >= 2 ? 's' : ''}'
                      : '${formatPoints(-gap)} point${gap <= -2 ? 's' : ''} en trop',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
          if (rubric.isLocked)
            ActionButton(
              kind: .outlined,
              icon: Icons.edit_outlined,
              label: 'Modifier',
              onPressed: onNewVersion,
            )
          else
            ActionButton(
              icon: Icons.lock_outline,
              label: 'Verrouiller',
              onPressed: right && rubric.questions.isNotEmpty ? onLock : null,
            ),
        ],
      ),
    );
  }
}

class _RulesForm extends StatefulWidget {
  const _RulesForm(this.rubric);
  final Rubric rubric;

  @override
  State<_RulesForm> createState() => _RulesFormState();
}

class _RulesFormState extends State<_RulesForm> {
  static const _choices = [0.25, 0.5, 1.0];
  late double _step = widget.rubric.pointStep;
  late double _rounding = widget.rubric.finalRoundingStep;

  Widget _choose(String label, double value, ValueChanged<double> onChanged) =>
      LabeledField(
        label: label,
        child: SegmentedButton<double>(
          showSelectedIcon: false,
          segments: [
            for (final c in _choices)
              ButtonSegment(value: c, label: Text(formatPoints(c))),
          ],
          selected: {value},
          onSelectionChanged: (s) => setState(() => onChanged(s.single)),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      _choose('Plus petite fraction de point', _step, (v) => _step = v),
      _choose('Arrondi de la note finale', _rounding, (v) => _rounding = v),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          widget.rubric.copyWith(
            pointStep: _step,
            finalRoundingStep: _rounding,
          ),
        ),
        child: const Text('Appliquer'),
      ),
    ],
  );
}
