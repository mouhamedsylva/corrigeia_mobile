import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import 'roster.dart';

/// School years start in October; from August on, teachers prepare the next one.
String currentSchoolYear(DateTime now) {
  final start = now.month >= 8 ? now.year : now.year - 1;
  return '$start-${start + 1}';
}

Future<void> createClassroom(BuildContext context, WidgetRef ref) async {
  final id = await showFormSheet<String>(
    context,
    title: 'Nouvelle classe',
    builder: (_) => const _ClassroomForm(),
  );
  if (id == null || !context.mounted) return;
  ref.invalidate(classroomsProvider);
  context.go('/classes/$id');
}

class _ClassroomForm extends ConsumerStatefulWidget {
  const _ClassroomForm();

  @override
  ConsumerState<_ClassroomForm> createState() => _ClassroomFormState();
}

class _ClassroomFormState extends ConsumerState<_ClassroomForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  String _level = '4e';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final body = await ref.read(apiProvider).post('/classrooms', {
      'name': _name.text.trim(),
      'level': _level,
      'schoolYear': currentSchoolYear(.now()),
    });
    if (mounted) Navigator.pop(context, body['id'] as String);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        LabeledField(
          label: 'Niveau',
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final level in levels)
                ChoiceChip(
                  label: Text(level),
                  selected: _level == level,
                  onSelected: (_) => setState(() => _level = level),
                ),
            ],
          ),
        ),
        LabeledField(
          label: 'Nom de la classe',
          child: TextFormField(
            controller: _name,
            autofocus: true,
            textCapitalization: .sentences,
            maxLength: 60,
            decoration: InputDecoration(
              hintText: '$_level B',
              counterText: '',
              helperText: 'Année scolaire ${currentSchoolYear(.now())}',
            ),
            validator: filledIn,
          ),
        ),
        ActionButton(label: 'Créer la classe', onPressed: _save),
      ],
    ),
  );
}

Future<void> addStudents(
  BuildContext context,
  WidgetRef ref,
  String classroomId,
) async {
  final added = await showFormSheet<int>(
    context,
    title: 'Ajouter des élèves',
    builder: (_) => _StudentsForm(classroomId),
  );
  if (added == null || !context.mounted) return;
  ref.invalidate(studentsProvider(classroomId));
  ref.invalidate(classroomsProvider);
  ref.invalidate(overviewProvider);
  showMessage(context, '${plural(added, 'élève ajouté', 'élèves ajoutés')}.');
}

class _StudentsForm extends ConsumerStatefulWidget {
  const _StudentsForm(this.classroomId);
  final String classroomId;

  @override
  ConsumerState<_StudentsForm> createState() => _StudentsFormState();
}

class _StudentsFormState extends ConsumerState<_StudentsForm> {
  final _text = TextEditingController();
  List<RosterEntry> _students = const [];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref.read(apiProvider).post(
      '/classrooms/${widget.classroomId}/students/bulk',
      {
        'students': [
          for (final s in _students)
            {'lastName': s.lastName, 'firstName': s.firstName},
        ],
      },
    );
    if (mounted) Navigator.pop(context, _students.length);
  }

  @override
  Widget build(BuildContext context) {
    final last = _students.lastOrNull;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        LabeledField(
          label: 'Un élève par ligne : NOM Prénom',
          child: TextField(
            controller: _text,
            autofocus: true,
            minLines: 6,
            maxLines: 10,
            keyboardType: .multiline,
            textCapitalization: .words,
            decoration: InputDecoration(
              hintText: 'DIOP Awa\nNDIAYE Moussa',
              helperText: last == null
                  ? 'Vous pouvez coller une liste copiée depuis Excel ou WhatsApp.'
                  : 'Dernier élève lu : nom « ${last.lastName} », '
                        'prénom « ${last.firstName} »',
            ),
            onChanged: (text) => setState(() => _students = parseRoster(text)),
          ),
        ),
        ActionButton(
          label: _students.isEmpty
              ? 'Ajouter'
              : 'Ajouter ${plural(_students.length, 'élève')}',
          onPressed: _students.isEmpty ? null : _save,
        ),
      ],
    );
  }
}
