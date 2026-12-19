import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/outbox.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
  ) async {
    final changed = await showFormSheet<bool>(
      context,
      title: 'Votre nom',
      builder: (_) => _NameForm(profile.fullName ?? ''),
    );
    if (changed ?? false) ref.invalidate(profileProvider);
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final waiting = ref.read(pendingCapturesProvider).value?.length ?? 0;
    final ok = await confirm(
      context,
      title: 'Se déconnecter ?',
      message: waiting == 0
          ? 'Vos classes et vos notes restent sur votre compte.'
          : '${plural(waiting, 'copie n’est pas encore envoyée', 'copies ne sont pas encore envoyées')} : '
                'ces photos seront perdues.',
      action: 'Se déconnecter',
      danger: waiting > 0,
    );
    if (!ok) return;
    final session = ref.read(sessionProvider.notifier);
    final outbox = ref.read(outboxProvider.notifier);
    final refresh = ref.read(sessionProvider)?.refresh;
    try {
      await ref.read(apiProvider).post('/auth/logout', {
        'refreshToken': refresh,
      });
    } on ApiException {
      // Without network the server closes the session when it expires.
    }
    await outbox.clear();
    await DefaultCacheManager().emptyCache();
    await session.save(null);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(usageProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Compte')),
      body: PageWidth(
        child: AsyncView(
          value: ref.watch(profileProvider),
          onRetry: () => ref.invalidate(profileProvider),
          builder: (profile) => ListView(
            padding: const .fromLTRB(16, 4, 16, 32),
            children: [
              Card(
                child: ListTile(
                  contentPadding: const .fromLTRB(16, 8, 8, 8),
                  title: Text(profile.fullName ?? 'Ajoutez votre nom'),
                  subtitle: Text(profile.phone ?? profile.email ?? ''),
                  trailing: IconButton(
                    tooltip: 'Modifier mon nom',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _rename(context, ref, profile),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _Plan(profile: profile, usage: usage),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.article_outlined),
                      title: const Text('Licences'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'CorrigeIA',
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(Icons.logout, color: context.colors.error),
                      title: Text(
                        'Se déconnecter',
                        style: TextStyle(color: context.colors.error),
                      ),
                      onTap: () => _signOut(context, ref),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan({required this.profile, required this.usage});
  final Profile profile;
  final Usage? usage;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const .all(16),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 10,
        children: [
          Text('Formule ${profile.planName}', style: context.text.titleMedium),
          if (usage case (:final used, :final limit)) ...[
            ClipRRect(
              borderRadius: .circular(5),
              child: LinearProgressIndicator(
                value: limit == 0 ? 1 : (used / limit).clamp(0, 1),
                minHeight: 10,
                color: used >= limit ? context.ink.amber : null,
                backgroundColor: context.colors.surfaceContainerHighest,
                semanticsLabel: 'Copies corrigées ce mois-ci',
              ),
            ),
            Text(
              '${plural(used, 'copie corrigée', 'copies corrigées')} par l’IA '
              'ce mois-ci, sur $limit',
              style: context.text.bodySmall,
            ),
          ],
        ],
      ),
    ),
  );
}

class _NameForm extends ConsumerStatefulWidget {
  const _NameForm(this.name);
  final String name;

  @override
  ConsumerState<_NameForm> createState() => _NameFormState();
}

class _NameFormState extends ConsumerState<_NameForm> {
  late final _name = TextEditingController(text: widget.name);
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await ref.read(apiProvider).patch('/me', {'fullName': _name.text.trim()});
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        TextFormField(
          controller: _name,
          autofocus: true,
          textCapitalization: .words,
          autofillHints: const [AutofillHints.name],
          decoration: const InputDecoration(hintText: 'Prénom et nom'),
          validator: filledIn,
        ),
        ActionButton(label: 'Enregistrer', onPressed: _save),
      ],
    ),
  );
}
