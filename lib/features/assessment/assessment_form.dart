import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';

const _subjects = [
  'Mathématiques',
  'Physique-Chimie',
  'SVT',
  'Français',
  'Histoire-Géographie',
  'Anglais',
];

Future<void> createAssessment(
  BuildContext context,
  WidgetRef ref, {
  String? classroomId,
}) async {
  var classrooms = const <Classroom>[];
  final loaded = await attempt(context, () async {
    classrooms = await ref.read(classroomsProvider.future);
  });
  if (!loaded || !context.mounted) return;
  if (classrooms.isEmpty) {
    return showMessage(context, 'Créez d’abord une classe.');
  }
  final id = await showFormSheet<String>(
    context,
    title: 'Nouveau devoir',
    builder: (_) => _AssessmentForm(
      classrooms: classrooms,
      classroomId: classroomId ?? classrooms.first.id,
    ),
  );
  if (id == null || !context.mounted) return;
  ref.invalidate(overviewProvider);
  await context.push('/assessments/$id');
}

class _AssessmentForm extends ConsumerStatefulWidget {
  const _AssessmentForm({required this.classrooms, required this.classroomId});
  final List<Classroom> classrooms;
  final String classroomId;

  @override
  ConsumerState<_AssessmentForm> createState() => _AssessmentFormState();
}

class _AssessmentFormState extends ConsumerState<_AssessmentForm> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _subject = TextEditingController();
  final _maxScore = TextEditingController(text: '20');
  late String _classroomId = widget.classroomId;
  DateTime _heldOn = .now();

  @override
  void dispose() {
    _title.dispose();
    _subject.dispose();
    _maxScore.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final body = await ref
        .read(apiProvider)
        .post('/classrooms/$_classroomId/assessments', {
          'title': _title.text.trim(),
          'subject': _subject.text.trim(),
          'maxScore': parsePoints(_maxScore.text),
          'heldOn': isoDay(_heldOn),
        });
    if (mounted) Navigator.pop(context, body['id'] as String);
  }

  Future<void> _pickDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _heldOn,
      firstDate: DateTime(_heldOn.year - 1),
      lastDate: DateTime(_heldOn.year + 1, 12, 31),
    );
    if (day != null) setState(() => _heldOn = day);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        if (widget.classrooms.length > 1)
          LabeledField(
            label: 'Classe',
            child: DropdownButtonFormField<String>(
              initialValue: _classroomId,
              items: [
                for (final c in widget.classrooms)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (id) => setState(() => _classroomId = id!),
            ),
          ),
        LabeledField(
          label: 'Titre',
          child: TextFormField(
            controller: _title,
            autofocus: true,
            textCapitalization: .sentences,
            maxLength: 120,
            decoration: const InputDecoration(
              hintText: 'Devoir n°1',
              counterText: '',
            ),
            validator: filledIn,
          ),
        ),
        LabeledField(
          label: 'Matière',
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 8,
            children: [
              TextFormField(
                controller: _subject,
                textCapitalization: .sentences,
                maxLength: 60,
                decoration: const InputDecoration(counterText: ''),
                validator: filledIn,
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final s in _subjects)
                    ActionChip(
                      label: Text(s),
                      onPressed: () => _subject.text = s,
                    ),
                ],
              ),
            ],
          ),
        ),
        Row(
          crossAxisAlignment: .start,
          spacing: 12,
          children: [
            Expanded(
              child: LabeledField(
                label: 'Noté sur',
                child: TextFormField(
                  controller: _maxScore,
                  keyboardType: const .numberWithOptions(decimal: true),
                  validator: (v) {
                    final n = parsePoints(v ?? '');
                    return n != null && n > 0 && n <= 100 && n * 4 % 1 == 0
                        ? null
                        : 'Entre 1 et 100';
                  },
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: LabeledField(
                label: 'Date du devoir',
                child: OutlinedButton.icon(
                  onPressed: _pickDay,
                  icon: const Icon(Icons.event_outlined, size: 20),
                  label: Text(formatDay(_heldOn)),
                ),
              ),
            ),
          ],
        ),
        ActionButton(label: 'Créer le devoir', onPressed: _save),
      ],
    ),
  );
}
