import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

sealed class QuestionEdit {}

class QuestionSaved extends QuestionEdit {
  QuestionSaved(this.question);
  final RubricQuestion question;
}

class QuestionDeleted extends QuestionEdit {}

class QuestionForm extends StatefulWidget {
  const QuestionForm({
    super.key,
    required this.pointStep,
    this.question,
    this.exercise,
  });

  final RubricQuestion? question;

  /// Exercise of the previous question, suggested for a new one.
  final String? exercise;
  final double pointStep;

  @override
  State<QuestionForm> createState() => _QuestionFormState();
}

class _QuestionFormState extends State<QuestionForm> {
  final _form = GlobalKey<FormState>();
  late final _q = widget.question;
  late final _exercise = TextEditingController(
    text: _q == null ? widget.exercise : _q.exercise,
  );
  late final _label = TextEditingController(text: _q?.label);
  late final _points = TextEditingController(
    text: _q == null ? '' : formatPoints(_q.maxPoints),
  );
  late final _prompt = TextEditingController(text: _q?.prompt);
  late final _answer = TextEditingController(text: _q?.expectedAnswer);
  late final List<_StepFields> _steps = [
    for (final s in _q?.steps ?? const <RubricStep>[])
      _StepFields(s.label, formatPoints(s.points)),
  ];
  late bool _isBonus = _q?.isBonus ?? false;
  late bool _allowNegative = _q?.allowNegative ?? false;
  String? _stepsError;

  @override
  void dispose() {
    for (final c in [_exercise, _label, _points, _prompt, _answer]) {
      c.dispose();
    }
    for (final s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  String? _checkPoints(String? text) {
    final value = parsePoints(text ?? '');
    if (value == null || value <= 0) return 'Points ?';
    final ratio = value / widget.pointStep;
    return (ratio - ratio.round()).abs() < 1e-9
        ? null
        : 'Par ${formatPoints(widget.pointStep)}';
  }

  String? _text(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  void _save() {
    if (!_form.currentState!.validate()) return;
    final points = parsePoints(_points.text)!;
    final steps = [
      for (final s in _steps)
        RubricStep(
          label: s.label.text.trim(),
          points: parsePoints(s.points.text)!,
        ),
    ];
    final sum = steps.fold(0.0, (total, s) => total + s.points);
    if (steps.isNotEmpty && (sum - points).abs() > 1e-9) {
      setState(
        () => _stepsError =
            'Les étapes font ${formatPoints(sum)} au lieu de '
            '${formatPoints(points)}.',
      );
      return;
    }
    Navigator.pop<QuestionEdit>(
      context,
      QuestionSaved(
        RubricQuestion(
          label: _label.text.trim(),
          maxPoints: points,
          exercise: _text(_exercise),
          prompt: _text(_prompt),
          expectedAnswer: _text(_answer),
          steps: steps,
          isBonus: _isBonus,
          allowNegative: _allowNegative,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        LabeledField(
          label: 'Exercice (facultatif)',
          child: TextFormField(
            controller: _exercise,
            textCapitalization: .sentences,
            decoration: const InputDecoration(hintText: 'Exercice 1'),
          ),
        ),
        Row(
          crossAxisAlignment: .start,
          spacing: 12,
          children: [
            Expanded(
              child: LabeledField(
                label: 'Question',
                child: TextFormField(
                  controller: _label,
                  autofocus: _q == null,
                  maxLength: 40,
                  decoration: const InputDecoration(
                    hintText: '1.a',
                    counterText: '',
                  ),
                  validator: filledIn,
                ),
              ),
            ),
            Expanded(
              child: LabeledField(
                label: 'Points',
                child: TextFormField(
                  controller: _points,
                  keyboardType: const .numberWithOptions(decimal: true),
                  decoration: const InputDecoration(hintText: '2,5'),
                  validator: _checkPoints,
                ),
              ),
            ),
          ],
        ),
        LabeledField(
          label: 'Réponse attendue',
          child: TextFormField(
            controller: _answer,
            minLines: 2,
            maxLines: 6,
            maxLength: 4000,
            decoration: const InputDecoration(
              counterText: '',
              helperText:
                  'Plus elle est précise, plus la correction est juste.',
            ),
          ),
        ),
        LabeledField(
          label: 'Énoncé (facultatif)',
          child: TextFormField(
            controller: _prompt,
            minLines: 1,
            maxLines: 5,
            maxLength: 4000,
            decoration: const InputDecoration(counterText: ''),
          ),
        ),
        Text('Étapes notées (facultatif)', style: context.text.titleSmall),
        const SizedBox(height: 8),
        for (final step in _steps)
          Padding(
            padding: const .only(bottom: 8),
            child: Row(
              crossAxisAlignment: .start,
              spacing: 8,
              children: [
                Expanded(
                  flex: 5,
                  child: TextFormField(
                    controller: step.label,
                    decoration: const InputDecoration(hintText: 'Formule'),
                    validator: filledIn,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: step.points,
                    keyboardType: const .numberWithOptions(decimal: true),
                    decoration: const InputDecoration(hintText: '1'),
                    validator: _checkPoints,
                  ),
                ),
                IconButton(
                  tooltip: 'Retirer cette étape',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _steps.remove(step);
                    _stepsError = null;
                  }),
                ),
              ],
            ),
          ),
        if (_stepsError case final error?)
          Padding(
            padding: const .only(bottom: 8),
            child: Text(
              error,
              style: context.text.bodySmall!.copyWith(
                color: context.colors.error,
              ),
            ),
          ),
        Align(
          alignment: .centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _steps.add(_StepFields())),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une étape'),
          ),
        ),
        SwitchListTile(
          contentPadding: .zero,
          title: const Text('Question bonus'),
          subtitle: const Text('Ne compte pas dans le total du barème'),
          value: _isBonus,
          onChanged: (v) => setState(() => _isBonus = v),
        ),
        SwitchListTile(
          contentPadding: .zero,
          title: const Text('Points négatifs possibles'),
          subtitle: const Text('Pour certains QCM'),
          value: _allowNegative,
          onChanged: (v) => setState(() => _allowNegative = v),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _save,
          child: Text(_q == null ? 'Ajouter la question' : 'Enregistrer'),
        ),
        if (_q != null)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.colors.error),
            onPressed: () =>
                Navigator.pop<QuestionEdit>(context, QuestionDeleted()),
            child: const Text('Supprimer la question'),
          ),
      ],
    ),
  );
}

class _StepFields {
  _StepFields([String label = '', String points = ''])
    : label = TextEditingController(text: label),
      points = TextEditingController(text: points);

  final TextEditingController label, points;

  void dispose() {
    label.dispose();
    points.dispose();
  }
}
