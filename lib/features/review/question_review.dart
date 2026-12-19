import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// One question of a copy: what was read, why these points, and the points.
class QuestionReview extends StatefulWidget {
  const QuestionReview({
    super.key,
    required this.score,
    required this.points,
    required this.edited,
    required this.step,
    required this.onChanged,
  });

  final QuestionScore score;

  /// Points on screen, possibly not yet saved.
  final double? points;
  final bool edited;
  final double step;
  final ValueChanged<double>? onChanged;

  @override
  State<QuestionReview> createState() => _QuestionReviewState();
}

class _QuestionReviewState extends State<QuestionReview> {
  QuestionScore get score => widget.score;
  bool get _byTeacher => widget.edited || score.setByTeacher;

  /// The line of the warning stays after a change: if the card moved, the next
  /// tap on "+" would miss the button.
  late final bool _hadDoubt = _doubt != null;

  @override
  void initState() {
    super.initState();
    _hadDoubt;
  }

  String? get _doubt => switch (score.flagReason) {
    _ when _byTeacher => null,
    null => null,
    'illegible' => 'Réponse illisible : à noter vous-même',
    'missing' => 'Question non corrigée : à noter vous-même',
    'points_adjusted' => 'Points ajustés au barème : à vérifier',
    _ => 'L’IA hésite : à vérifier',
  };

  @override
  Widget build(BuildContext context) {
    final doubt = _doubt;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: .circular(16),
        side: BorderSide(
          color: doubt == null
              ? context.colors.outlineVariant
              : context.ink.amber,
          width: doubt == null ? 1 : 1.5,
        ),
      ),
      child: Padding(
        padding: const .all(16),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 10,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: ConstrainedBox(
                    // The height of a pill, whether there is one or not.
                    constraints: const BoxConstraints(minHeight: 28),
                    child: Text(
                      'Question ${score.label}',
                      style: context.text.titleMedium,
                    ),
                  ),
                ),
                if (score.isBonus) const Pill('Bonus', tone: .info),
                if (_byTeacher)
                  const Pill('Votre note', icon: Icons.edit_outlined),
              ],
            ),
            if (doubt != null)
              Pill(doubt, icon: Icons.warning_amber_rounded, tone: .warning)
            else if (_hadDoubt)
              const Pill('Vérifié', icon: Icons.check, tone: .success),
            if (score.transcription case final text?)
              Container(
                width: double.infinity,
                padding: const .fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(
                  color: context.colors.surfaceContainerLow,
                  border: Border(
                    left: BorderSide(color: context.ink.rule, width: 3),
                  ),
                ),
                child: Text(text),
              )
            else if (score.confidence != null && doubt == null)
              Text(
                'Pas de réponse sur la copie',
                style: context.text.bodySmall,
              ),
            if (score.justification case final text?)
              Text(text, style: context.text.bodySmall),
            SizedBox(
              width: double.infinity,
              child: _PointsControl(
                label: score.label,
                points: widget.points,
                max: score.maxPoints,
                step: widget.step,
                onChanged: widget.onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PointsControl extends StatelessWidget {
  const _PointsControl({
    required this.label,
    required this.points,
    required this.max,
    required this.step,
    required this.onChanged,
  });

  final String label;
  final double? points;
  final double max, step;
  final ValueChanged<double>? onChanged;

  @override
  Widget build(BuildContext context) {
    final value = points;
    final change = onChanged;
    VoidCallback? to(double target) => change == null || value == target
        ? null
        : () => change(target.clamp(0, max).toDouble());

    return Wrap(
      alignment: .spaceBetween,
      crossAxisAlignment: .center,
      children: [
        Row(
          mainAxisSize: .min,
          children: [
            IconButton.outlined(
              tooltip: 'Enlever ${formatPoints(step)} point',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: value == null || value <= 0 ? null : to(value - step),
              icon: const Icon(Icons.remove),
            ),
            Semantics(
              label: 'Question $label',
              value: value == null
                  ? 'pas de points'
                  : '${formatPoints(value)} sur ${formatPoints(max)}',
              liveRegion: true,
              excludeSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 92),
                child: Text.rich(
                  TextSpan(
                    text: formatPoints(value),
                    children: [
                      TextSpan(
                        text: ' / ${formatPoints(max)}',
                        style: context.text.bodySmall,
                      ),
                    ],
                  ),
                  textAlign: .center,
                  style: context.text.headlineSmall!.copyWith(
                    fontFeatures: tabular,
                  ),
                ),
              ),
            ),
            IconButton.outlined(
              tooltip: 'Ajouter ${formatPoints(step)} point',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: value != null && value >= max
                  ? null
                  : to((value ?? 0) + step),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        Row(
          mainAxisSize: .min,
          children: [
            TextButton(onPressed: to(0), child: const Text('Zéro')),
            TextButton(onPressed: to(max), child: const Text('Tout')),
          ],
        ),
      ],
    );
  }
}
