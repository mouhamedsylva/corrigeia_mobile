import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../assessment/assessment_form.dart';
import '../home/home_screen.dart';
import 'classroom_form.dart';

class ClassesScreen extends ConsumerWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classrooms = ref.watch(classroomsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mes classes')),
      floatingActionButton: classrooms.value?.isNotEmpty ?? false
          ? FloatingActionButton.extended(
              onPressed: () => createClassroom(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Nouvelle classe'),
            )
          : null,
      body: PageWidth(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(classroomsProvider.future),
          child: AsyncView(
            value: classrooms,
            onRetry: () => ref.invalidate(classroomsProvider),
            builder: (items) => items.isEmpty
                ? EmptyState(
                    icon: Icons.groups_outlined,
                    title: 'Aucune classe',
                    message:
                        'Créez votre première classe, puis collez la liste de '
                        'vos élèves.',
                    action: FilledButton(
                      onPressed: () => createClassroom(context, ref),
                      child: const Text('Créer une classe'),
                    ),
                  )
                : ListView.separated(
                    padding: const .fromLTRB(16, 4, 16, 100),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _ClassCard(items[i]),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard(this.item);
  final Classroom item;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: () => context.go('/classes/${item.id}'),
      child: Padding(
        padding: const .all(14),
        child: Row(
          spacing: 14,
          children: [
            Container(
              width: 54,
              height: 54,
              alignment: .center,
              decoration: BoxDecoration(
                color: context.colors.primaryContainer,
                borderRadius: .circular(12),
              ),
              child: Text(
                item.level,
                textScaler: .noScaling,
                style: context.text.titleMedium!.copyWith(
                  fontFamily: 'Bricolage',
                  color: context.colors.onPrimaryContainer,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(item.name, style: context.text.titleMedium),
                  Text(
                    '${plural(item.studentCount, 'élève')} · ${item.schoolYear}',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.colors.onSurfaceVariant),
          ],
        ),
      ),
    ),
  );
}

/// A class: its assessments and its students.
class ClassroomScreen extends ConsumerWidget {
  const ClassroomScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classroom = ref.watch(classroomProvider(id));
    final students = ref.watch(studentsProvider(id));
    final count = students.value?.length;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(classroom.value?.name ?? ''),
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Devoirs'),
              Tab(text: count == null ? 'Élèves' : 'Élèves ($count)'),
            ],
          ),
        ),
        body: PageWidth(
          child: TabBarView(
            children: [
              _Assessments(classroomId: id),
              AsyncView(
                value: students,
                onRetry: () => ref.invalidate(studentsProvider(id)),
                builder: (items) => _Students(classroomId: id, items: items),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Assessments extends ConsumerWidget {
  const _Assessments({required this.classroomId});
  final String classroomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncView(
    value: ref.watch(overviewProvider),
    onRetry: () => ref.invalidate(overviewProvider),
    builder: (all) {
      final items = all.where((a) => a.classroomId == classroomId).toList();
      void create() => createAssessment(context, ref, classroomId: classroomId);
      if (items.isEmpty) {
        return EmptyState(
          icon: Icons.assignment_outlined,
          title: 'Aucun devoir',
          message: 'Créez un devoir pour préparer son barème.',
          action: FilledButton(
            onPressed: create,
            child: const Text('Créer un devoir'),
          ),
        );
      }
      return ListView(
        padding: const .all(16),
        children: [
          for (final item in items) ...[
            AssessmentCard(item: item, showClass: false),
            const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            onPressed: create,
            icon: const Icon(Icons.add),
            label: const Text('Nouveau devoir'),
          ),
        ],
      );
    },
  );
}

class _Students extends ConsumerWidget {
  const _Students({required this.classroomId, required this.items});
  final String classroomId;
  final List<Student> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void add() => addStudents(context, ref, classroomId);
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.person_add_alt,
        title: 'Aucun élève',
        message:
            'Avec la liste de la classe, l’application reconnaît le nom écrit '
            'sur chaque copie.',
        action: FilledButton(
          onPressed: add,
          child: const Text('Ajouter des élèves'),
        ),
      );
    }
    return ListView.builder(
      padding: const .symmetric(vertical: 8),
      itemCount: items.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const .fromLTRB(16, 8, 16, 8),
            child: OutlinedButton.icon(
              onPressed: add,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Ajouter des élèves'),
            ),
          );
        }
        final student = items[i - 1];
        return ListTile(
          leading: SizedBox(
            width: 28,
            child: Text(
              '$i',
              textAlign: .end,
              style: context.text.bodySmall!.copyWith(fontFeatures: tabular),
            ),
          ),
          title: Text(student.fullName),
          trailing: IconButton(
            tooltip: 'Retirer ${student.fullName}',
            icon: const Icon(Icons.close),
            onPressed: () => _remove(context, ref, student),
          ),
        );
      },
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    Student student,
  ) async {
    final ok = await confirm(
      context,
      title: 'Retirer ${student.fullName} ?',
      message: 'L’élève sera retiré de la liste de la classe.',
      action: 'Retirer',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await attempt(
      context,
      () => ref.read(apiProvider).delete('/students/${student.id}'),
    );
    ref.invalidate(studentsProvider(classroomId));
    ref.invalidate(classroomsProvider);
  }
}
