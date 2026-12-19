import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';

/// The marks of the class, what they say, and the files to hand in.
class GradebookScreen extends ConsumerWidget {
  const GradebookScreen({super.key, required this.assessmentId});
  final String assessmentId;

  Future<void> _export(WidgetRef ref, String extension) async {
    final bytes = await ref
        .read(apiProvider)
        .download('/assessments/$assessmentId/export.$extension');
    final title = ref.read(assessmentProvider(assessmentId)).value?.title;
    final name = 'Notes ${title ?? ''}'
        .replaceAll(RegExp(r'[\\/:*?"<>|\s\x00-\x1f]+'), ' ')
        .trim();
    final folder = await getTemporaryDirectory();
    final file = await File(
      p.join(folder.path, '$name.$extension'),
    ).writeAsBytes(bytes);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = ref.watch(assessmentProvider(assessmentId)).value?.title;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(title ?? 'Relevé de notes'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Notes'),
              Tab(text: 'Réussite'),
            ],
          ),
        ),
        bottomNavigationBar: BottomBar(
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: ActionButton(
                  kind: .outlined,
                  icon: Icons.picture_as_pdf_outlined,
                  label: 'PDF',
                  onPressed: () => _export(ref, 'pdf'),
                ),
              ),
              Expanded(
                child: ActionButton(
                  icon: Icons.table_view_outlined,
                  label: 'Excel',
                  onPressed: () => _export(ref, 'xlsx'),
                ),
              ),
            ],
          ),
        ),
        body: PageWidth(
          child: AsyncView(
            value: ref.watch(gradebookProvider(assessmentId)),
            onRetry: () => ref.invalidate(gradebookProvider(assessmentId)),
            builder: (book) =>
                TabBarView(children: [_Marks(book), _Success(book)]),
          ),
        ),
      ),
    );
  }
}

class _Marks extends StatelessWidget {
  const _Marks(this.book);
  final Gradebook book;

  static String _status(String status) => switch (status) {
    'absent' => 'Pas de copie',
    'pending' => 'À corriger',
    'to_review' => 'À valider',
    _ => '',
  };

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const .symmetric(vertical: 8),
    itemCount: book.rows.length,
    separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
    itemBuilder: (context, i) {
      final row = book.rows[i];
      final id = row.submissionId;
      return ListTile(
        title: Text(row.name, style: context.text.bodyLarge),
        trailing: row.status == 'validated'
            ? Text.rich(
                TextSpan(
                  text: formatPoints(row.score),
                  children: [
                    TextSpan(
                      text: ' / ${formatPoints(book.maxScore)}',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
                style: context.text.titleLarge!.copyWith(
                  fontFeatures: tabular,
                  color: context.ink.red,
                ),
              )
            : Text(_status(row.status), style: context.text.bodySmall),
        onTap: id == null ? null : () => context.push('/submissions/$id'),
      );
    },
  );
}

class _Success extends StatelessWidget {
  const _Success(this.book);
  final Gradebook book;

  @override
  Widget build(BuildContext context) {
    if (book.count == 0) {
      return const EmptyState(
        icon: Icons.insights,
        title: 'Pas encore de résultat',
        message: 'Validez des copies pour voir ce que la classe a réussi.',
      );
    }
    return ListView(
      padding: const .all(16),
      children: [
        Card(
          child: Padding(
            padding: const .all(18),
            child: Column(
              crossAxisAlignment: .start,
              spacing: 14,
              children: [
                Row(
                  crossAxisAlignment: .end,
                  spacing: 12,
                  children: [
                    Text(
                      formatPoints(book.mean),
                      style: context.text.displaySmall!.copyWith(
                        fontFeatures: tabular,
                        height: 1,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'de moyenne sur ${formatPoints(book.maxScore)}, '
                        'pour ${plural(book.count, 'copie validée', 'copies validées')}',
                        style: context.text.bodySmall,
                      ),
                    ),
                  ],
                ),
                const Divider(),
                _Fact('Élèves ayant la moyenne', formatPercent(book.passRate)),
                _Fact('Note la plus haute', formatPoints(book.max)),
                _Fact('Note la plus basse', formatPoints(book.min)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('Réussite par question', style: context.text.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Part des points obtenus par la classe. Les barres les plus courtes '
          'montrent ce qu’il faut revoir.',
          style: context.text.bodySmall,
        ),
        const SizedBox(height: 16),
        for (final q in book.questions) _QuestionBar(q),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label)),
      Text(
        value,
        style: context.text.titleMedium!.copyWith(fontFeatures: tabular),
      ),
    ],
  );
}

class _QuestionBar extends StatelessWidget {
  const _QuestionBar(this.question);
  final QuestionStat question;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const .only(bottom: 14),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Question ${question.label}',
                  style: context.text.titleSmall,
                ),
              ),
              Text(
                formatPercent(question.successRate),
                style: context.text.titleSmall!.copyWith(fontFeatures: tabular),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: .circular(5),
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                value: (question.successRate ?? 0).clamp(0, 1),
                minHeight: 10,
                backgroundColor: context.colors.surfaceContainerHighest,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
