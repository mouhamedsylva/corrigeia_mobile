import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api.dart';
import '../core/theme.dart';

/// The three main places of the app: tabs on a phone, a side rail on a tablet.
class Shell extends ConsumerWidget {
  const Shell(this.shell, {super.key});
  final StatefulNavigationShell shell;

  static const _places = [
    (Icons.edit_note_outlined, Icons.edit_note, 'Corrections'),
    (Icons.groups_outlined, Icons.groups, 'Classes'),
    (Icons.person_outline, Icons.person, 'Compte'),
  ];

  void _open(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(onlineProvider);
    final wide = MediaQuery.sizeOf(context).width >= 840;
    return Scaffold(
      body: Row(
        children: [
          if (wide)
            NavigationRail(
              backgroundColor: context.colors.surface,
              labelType: .all,
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _open,
              destinations: [
                for (final (icon, selected, label) in _places)
                  NavigationRailDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: Text(label),
                  ),
              ],
            ),
          Expanded(child: shell),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: .min,
        children: [
          if (!online) const _Offline(),
          if (!wide)
            NavigationBar(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _open,
              destinations: [
                for (final (icon, selected, label) in _places)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: label,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Offline extends StatelessWidget {
  const _Offline();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      color: context.ink.amberSoft,
      padding: const .symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: .center,
        spacing: 8,
        children: [
          Icon(Icons.cloud_off_outlined, size: 18, color: context.ink.amber),
          Flexible(
            child: Text(
              'Hors ligne : dernières données connues',
              style: context.text.labelMedium!.copyWith(
                color: context.ink.amber,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
