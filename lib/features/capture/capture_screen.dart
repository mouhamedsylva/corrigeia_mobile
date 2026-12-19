import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/outbox.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import 'scanner.dart';

/// Photographs a pile of copies, one after the other. Works without network.
class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key, required this.assessmentId});
  final String assessmentId;

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  /// Pages of the copy in hand.
  List<String> _pages = const [];
  Student? _student;
  int _saved = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  Future<void> _scan() async {
    await attempt(context, () async {
      final pages = await scanPages();
      if (mounted && pages.isNotEmpty) setState(() => _pages = pages);
    });
  }

  Future<void> _save() async {
    // Kept alive by this screen: needed to name the copy while it waits.
    final assessment = await ref.read(
      assessmentProvider(widget.assessmentId).future,
    );
    await ref
        .read(outboxProvider.notifier)
        .add(
          assessmentId: widget.assessmentId,
          assessmentTitle: assessment.title,
          photos: _pages,
          studentId: _student?.id,
        );
    setState(() {
      _pages = const [];
      _student = null;
      _saved++;
    });
  }

  Future<void> _chooseStudent(String classroomId) async {
    final student = await pickStudent(context, classroomId);
    if (student != null) setState(() => _student = student);
  }

  @override
  Widget build(BuildContext context) {
    final assessment = ref.watch(assessmentProvider(widget.assessmentId)).value;
    return PopScope(
      canPop: _pages.isEmpty,
      onPopInvokedWithResult: (popped, _) async {
        if (popped) return;
        final leave = await confirm(
          context,
          title: 'Abandonner cette copie ?',
          message: 'Les photos que vous venez de prendre seront perdues.',
          action: 'Abandonner',
          danger: true,
        );
        if (leave && context.mounted) {
          setState(() => _pages = const []);
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _saved == 0
                ? 'Photographier'
                : plural(_saved, 'copie enregistrée', 'copies enregistrées'),
          ),
        ),
        body: SafeArea(
          child: PageWidth(
            child: _pages.isEmpty ? _ready() : _check(assessment),
          ),
        ),
      ),
    );
  }

  Widget _ready() => EmptyState(
    icon: Icons.document_scanner_outlined,
    title: _saved == 0 ? 'Prêt pour la première copie' : 'Copie enregistrée',
    message: _saved == 0
        ? 'Posez la copie à plat, sans ombre. Photographiez toutes ses pages '
              'dans l’ordre.'
        : 'Passez à la copie suivante, ou revenez au devoir.',
    action: Column(
      spacing: 4,
      children: [
        FilledButton.icon(
          onPressed: _scan,
          icon: const Icon(Icons.document_scanner_outlined),
          label: Text(_saved == 0 ? 'Photographier' : 'Copie suivante'),
        ),
        if (_saved > 0)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Terminer'),
          ),
      ],
    ),
  );

  Widget _check(Assessment? assessment) => Column(
    crossAxisAlignment: .stretch,
    children: [
      Expanded(
        child: ListView(
          padding: const .all(16),
          children: [
            Text(
              '${plural(_pages.length, 'page')} pour cette copie',
              style: context.text.titleLarge,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 300,
              child: ListView.separated(
                scrollDirection: .horizontal,
                itemCount: _pages.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) => Semantics(
                  label: 'Page ${i + 1}',
                  image: true,
                  child: DecoratedBox(
                    position: .foreground,
                    decoration: BoxDecoration(
                      border: .all(color: context.colors.outline),
                      borderRadius: .circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: .circular(10),
                      child: Image.file(
                        File(_pages[i]),
                        height: 300,
                        // Decoded small: an entry-level phone has little memory.
                        cacheHeight: 900,
                        fit: .fitHeight,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(_student?.fullName ?? 'Élève reconnu par son nom'),
                subtitle: _student == null
                    ? const Text('Choisissez-le si son nom est peu lisible')
                    : null,
                trailing: _student == null
                    ? const Icon(Icons.chevron_right)
                    : IconButton(
                        tooltip: 'Retirer ce choix',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _student = null),
                      ),
                onTap: assessment == null
                    ? null
                    : () => _chooseStudent(assessment.classroomId),
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const .fromLTRB(16, 8, 16, 16),
        child: Row(
          spacing: 12,
          children: [
            OutlinedButton(onPressed: _scan, child: const Text('Reprendre')),
            Expanded(
              child: ActionButton(
                label: 'Enregistrer',
                icon: Icons.check,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Chooses a student of the class, with a search by name.
Future<Student?> pickStudent(BuildContext context, String classroomId) =>
    showModalBottomSheet<Student>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.88,
        child: _StudentPicker(classroomId),
      ),
    );

class _StudentPicker extends ConsumerStatefulWidget {
  const _StudentPicker(this.classroomId);
  final String classroomId;

  @override
  ConsumerState<_StudentPicker> createState() => _StudentPickerState();
}

class _StudentPickerState extends ConsumerState<_StudentPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const .fromLTRB(20, 0, 20, 12),
        child: TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Chercher un élève',
          ),
          onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
        ),
      ),
      Expanded(
        child: AsyncView(
          value: ref.watch(studentsProvider(widget.classroomId)),
          onRetry: () => ref.invalidate(studentsProvider(widget.classroomId)),
          builder: (all) {
            final found = all
                .where((s) => s.fullName.toLowerCase().contains(_query))
                .toList();
            return ListView.builder(
              padding: .only(bottom: MediaQuery.viewInsetsOf(context).bottom),
              itemCount: found.length,
              itemBuilder: (context, i) => ListTile(
                contentPadding: const .symmetric(horizontal: 24),
                title: Text(found[i].fullName),
                onTap: () => Navigator.pop(context, found[i]),
              ),
            );
          },
        ),
      ),
    ],
  );
}
