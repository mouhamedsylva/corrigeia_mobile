import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/outbox.dart';
import '../../widgets/common.dart';

/// Tells the teacher that copies are still on the phone. Hidden when none is.
class OutboxNotice extends ConsumerWidget {
  const OutboxNotice({super.key, this.assessmentId});

  /// Only the copies of this assessment.
  final String? assessmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sending = ref.watch(outboxProvider);
    final captures = [
      for (final c
          in ref.watch(pendingCapturesProvider).value ??
              const <PendingCapture>[])
        if (assessmentId == null || c.assessmentId == assessmentId) c,
    ];
    if (captures.isEmpty) return const SizedBox.shrink();
    final refused = captures.where((c) => c.state == .refused).length;
    final waiting = captures.length - refused;

    return Padding(
      padding: const .only(bottom: 16),
      child: refused > 0
          ? Notice(
              icon: Icons.warning_amber_rounded,
              tone: .warning,
              text:
                  '${plural(refused, 'copie n’a pas été acceptée', 'copies n’ont pas été acceptées')}.',
              action: TextButton(
                onPressed: () => _showRefused(context),
                child: const Text('Voir'),
              ),
            )
          : Notice(
              icon: Icons.cloud_off_outlined,
              busy: sending,
              text: sending
                  ? 'Envoi en cours, ${plural(waiting, 'copie restante', 'copies restantes')}.'
                  : '${plural(waiting, 'copie gardée', 'copies gardées')} sur le '
                        'téléphone. L’envoi reprendra avec le réseau.',
              action: sending
                  ? null
                  : TextButton(
                      onPressed: ref.read(outboxProvider.notifier).send,
                      child: const Text('Envoyer maintenant'),
                    ),
            ),
    );
  }

  void _showRefused(BuildContext context) => showFormSheet<void>(
    context,
    title: 'Copies non acceptées',
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final captures = (ref.watch(pendingCapturesProvider).value ?? const [])
            .where((c) => c.state == .refused);
        final outbox = ref.read(outboxProvider.notifier);
        return Column(
          crossAxisAlignment: .stretch,
          children: [
            if (captures.isEmpty) const Text('Tout est réglé.'),
            for (final c in captures) ...[
              Text(c.assessmentTitle, style: context.text.titleMedium),
              Text(c.error ?? '', style: context.text.bodySmall),
              Row(
                mainAxisAlignment: .end,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.error,
                    ),
                    onPressed: () async {
                      if (await confirm(
                        context,
                        title: 'Supprimer cette copie ?',
                        message:
                            'Ses photos seront effacées du téléphone. Il '
                            'faudra la photographier à nouveau.',
                        action: 'Supprimer',
                        danger: true,
                      )) {
                        await outbox.discard(c);
                      }
                    },
                    child: const Text('Supprimer'),
                  ),
                  TextButton(
                    onPressed: () => outbox.retry(c),
                    child: const Text('Renvoyer'),
                  ),
                ],
              ),
              const Divider(height: 20),
            ],
          ],
        );
      },
    ),
  );
}
