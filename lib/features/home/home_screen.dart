import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../assessment/assessment_form.dart';
import '../capture/outbox_notice.dart';
import '../classes/classroom_form.dart';

/// Where the grading stands, for all classes.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(overviewProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mes corrections')),
      floatingActionButton: overview.value?.isNotEmpty ?? false
          ? FloatingActionButton.extended(
              onPressed: () => createAssessment(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Nouveau devoir'),
            )
          : null,
      body: PageWidth(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(overviewProvider.future),
          child: AsyncView(
            value: overview,
            onRetry: () => ref.invalidate(overviewProvider),
            builder: (items) =>
                items.isEmpty ? const _FirstSteps() : _Overview(items: items),
          ),
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.items});
  final List<AssessmentSummary> items;

  @override
  Widget build(BuildContext context) {
    final waiting = items.where((a) => a.toReview > 0).toList();
    final toReview = waiting.fold(0, (sum, a) => sum + a.toReview);
    return ListView(
      padding: const .fromLTRB(16, 4, 16, 100),
      children: [
        const OutboxNotice(),
        if (toReview > 0) ...[
          _ToReview(count: toReview, first: waiting.first),
          const SizedBox(height: 24),
        ],
        Text('Devoirs', style: context.text.titleLarge),
        const SizedBox(height: 12),
        for (final item in items) ...[
          AssessmentCard(item: item),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// The one thing to do now.
class _ToReview extends StatelessWidget {
  const _ToReview({required this.count, required this.first});
  final int count;
  final AssessmentSummary first;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.primary,
      borderRadius: .circular(18),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: () => context.push('/assessments/${first.id}'),
        child: Padding(
          padding: const .fromLTRB(20, 18, 16, 18),
          child: Row(
            spacing: 16,
            children: [
              Text(
                '$count',
                style: context.text.displaySmall!.copyWith(
                  color: colors.onPrimary,
                  fontSize: 46,
                  height: 1,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      count > 1 ? 'copies à valider' : 'copie à valider',
                      style: context.text.titleMedium!.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                    Text(
                      'Commencer par ${first.title}, ${first.classroomName}',
                      maxLines: 2,
                      overflow: .ellipsis,
                      style: context.text.bodySmall!.copyWith(
                        color: colors.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward, color: colors.onPrimary),
            ],
          ),
        ),
      ),
    );
  }
}

class AssessmentCard extends StatelessWidget {
  const AssessmentCard({super.key, required this.item, this.showClass = true});
  final AssessmentSummary item;
  final bool showClass;

  @override
  Widget build(BuildContext context) {
    final done = item.students > 0 && item.validated >= item.students;
    return Card(
      child: InkWell(
        onTap: () => context.push('/assessments/${item.id}'),
        child: Padding(
          padding: const .all(16),
          child: Column(
            crossAxisAlignment: .start,
            spacing: 4,
            children: [
              Row(
                crossAxisAlignment: .start,
                spacing: 12,
                children: [
                  Expanded(
                    child: Text(item.title, style: context.text.titleMedium),
                  ),
                  if (item.isDraft)
                    const Pill('Barème à faire', icon: Icons.edit_outlined)
                  else if (done)
                    const Pill('Terminé', icon: Icons.check, tone: .success)
                  else if (item.toReview > 0)
                    Pill('${item.toReview} à valider', tone: .info),
                ],
              ),
              Text(
                [if (showClass) item.classroomName, item.subject].join(' · '),
                style: context.text.bodySmall,
              ),
              if (!item.isDraft) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: .circular(4),
                  child: LinearProgressIndicator(
                    value: item.students == 0
                        ? 0
                        : (item.validated / item.students).clamp(0, 1),
                    minHeight: 7,
                    color: context.ink.green,
                    backgroundColor: context.colors.surfaceContainerHighest,
                    semanticsLabel: 'Copies validées',
                  ),
                ),
                Text(
                  '${item.validated} sur ${item.students} validées, '
                  '${plural(item.copies, 'copie reçue', 'copies reçues')}',
                  style: context.text.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A teacher who just signed up: what to do, in order.
class _FirstSteps extends ConsumerWidget {
  const _FirstSteps();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasClass = ref.watch(classroomsProvider).value?.isNotEmpty ?? false;
    return ListView(
      padding: const .fromLTRB(16, 8, 16, 32),
      children: [
        Card(
          child: Padding(
            padding: const .all(22),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 18,
              children: [
                Text(
                  'Votre première correction',
                  style: context.text.headlineSmall,
                ),
                _Step(1, 'Créez une classe et sa liste d’élèves', hasClass),
                const _Step(2, 'Préparez le barème du devoir', false),
                const _Step(3, 'Photographiez les copies, puis validez', false),
                FilledButton(
                  onPressed: () => hasClass
                      ? createAssessment(context, ref)
                      : createClassroom(context, ref),
                  child: Text(hasClass ? 'Créer un devoir' : 'Créer ma classe'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.label, this.done);
  final int number;
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .start,
    spacing: 12,
    children: [
      SizedBox(
        width: 22,
        child: done
            ? Icon(Icons.check, color: context.ink.green, semanticLabel: 'Fait')
            : Text('$number.', style: context.text.titleMedium),
      ),
      Expanded(
        child: Text(
          label,
          style: context.text.bodyLarge!.copyWith(
            color: done ? context.colors.onSurfaceVariant : null,
          ),
        ),
      ),
    ],
  );
}
