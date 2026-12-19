import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api.dart';
import '../core/theme.dart';

/// Keeps the content readable on tablets.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child, this.max = 720});
  final Widget child;
  final double max;

  @override
  Widget build(BuildContext context) => Align(
    alignment: .topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: max),
      child: child,
    ),
  );
}

/// Padding of the bar fixed at the bottom of a page.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    shape: Border(top: BorderSide(color: context.colors.outlineVariant)),
    child: SafeArea(
      top: false,
      child: Align(
        alignment: .topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const .symmetric(horizontal: 16, vertical: 12),
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// The ruled paper of school notebooks: fine lines and a red margin.
class RuledPaper extends StatelessWidget {
  const RuledPaper({super.key, this.child, this.margin = true});
  final Widget? child;
  final bool margin;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Rules(
      line: context.ink.rule,
      margin: margin ? context.ink.red.withValues(alpha: 0.45) : null,
    ),
    child: child,
  );
}

class _Rules extends CustomPainter {
  _Rules({required this.line, required this.margin});
  final Color line;
  final Color? margin;

  @override
  void paint(Canvas canvas, Size size) {
    // One strong line, then three faint ones. Counted from the bottom, so
    // that a title can stand on them whatever the status bar.
    const gap = 9.0;
    final strong = Paint()..color = line;
    final faint = Paint()..color = line.withValues(alpha: line.a * 0.4);
    for (var (i, y) = (0, size.height - gap); y > 0; i++, y -= gap) {
      canvas.drawRect(
        .fromLTWH(0, y, size.width, 1),
        i % 4 == 3 ? strong : faint,
      );
    }
    if (margin case final color?) {
      canvas.drawRect(
        .fromLTWH(28, 0, 1.5, size.height),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_Rules old) => old.line != line || old.margin != margin;
}

/// Shows the last known data while refreshing, and explains errors.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => switch (value) {
    AsyncValue(hasValue: true, :final value) => builder(value as T),
    AsyncValue(:final error?) => EmptyState(
      icon: error is ApiException && error.isOffline
          ? Icons.cloud_off_outlined
          : Icons.error_outline,
      title: 'Impossible d’afficher cette page',
      message: messageOf(error),
      action: OutlinedButton(
        onPressed: onRetry,
        child: const Text('Réessayer'),
      ),
    ),
    _ => const Center(
      child: Padding(
        padding: .all(40),
        child: CircularProgressIndicator(semanticsLabel: 'Chargement'),
      ),
    ),
  };
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const .all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: .min,
          spacing: 10,
          children: [
            Icon(icon, size: 40, color: context.colors.primary),
            Text(title, style: context.text.titleLarge, textAlign: .center),
            Text(
              message,
              style: context.text.bodyMedium!.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
              textAlign: .center,
            ),
            if (action != null)
              Padding(padding: const .only(top: 12), child: action),
          ],
        ),
      ),
    ),
  );
}

/// Meaning of a pill or a notice. Always shown with an icon and words too.
enum Tone {
  neutral,
  info,
  success,
  warning,
  danger;

  ({Color back, Color front}) of(BuildContext context) => switch (this) {
    neutral => (
      back: context.colors.surfaceContainerHigh,
      front: context.colors.onSurfaceVariant,
    ),
    info => (
      back: context.colors.primaryContainer,
      front: context.colors.onPrimaryContainer,
    ),
    success => (back: context.ink.greenSoft, front: context.ink.green),
    warning => (back: context.ink.amberSoft, front: context.ink.amber),
    danger => (back: context.ink.redSoft, front: context.ink.red),
  };
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.icon, this.tone = .neutral});
  final String label;
  final IconData? icon;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final (:back, :front) = tone.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: back, borderRadius: .circular(8)),
      child: Padding(
        padding: const .symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: .min,
          spacing: 5,
          children: [
            if (icon != null) Icon(icon, size: 15, color: front),
            Flexible(
              child: Text(
                label,
                style: context.text.labelSmall!.copyWith(color: front),
                overflow: .ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A message inside a page, with an optional action.
class Notice extends StatelessWidget {
  const Notice({
    super.key,
    required this.icon,
    required this.text,
    this.tone = .info,
    this.busy = false,
    this.action,
  });

  final IconData icon;
  final String text;
  final Tone tone;
  final bool busy;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (:back, :front) = tone.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: back, borderRadius: .circular(14)),
      child: Padding(
        padding: const .fromLTRB(14, 12, 12, 12),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              crossAxisAlignment: .start,
              spacing: 12,
              children: [
                if (busy)
                  SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: front,
                    ),
                  )
                else
                  Icon(icon, size: 20, color: front),
                Expanded(
                  child: Text(
                    text,
                    style: context.text.bodyMedium!.copyWith(color: front),
                  ),
                ),
              ],
            ),
            if (action != null) Align(alignment: .centerRight, child: action),
          ],
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Runs an action; on failure, shows why and returns false.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (error) {
    if (context.mounted) showMessage(context, messageOf(error));
    return false;
  }
}

enum ButtonKind { filled, outlined, text }

/// A button that waits for its action: no double tap, and errors are shown.
class ActionButton extends StatefulWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = .filled,
  });

  final String label;
  final IconData? icon;
  final ButtonKind kind;
  final Future<void> Function()? onPressed;

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    await attempt(context, widget.onPressed!);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = _busy || widget.onPressed == null ? null : _run;
    final child = Row(
      mainAxisSize: .min,
      spacing: 10,
      children: [
        if (_busy)
          const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          )
        else if (widget.icon != null)
          Icon(widget.icon, size: 20),
        Flexible(child: Text(widget.label, textAlign: .center)),
      ],
    );
    return switch (widget.kind) {
      .filled => FilledButton(onPressed: onPressed, child: child),
      .outlined => OutlinedButton(onPressed: onPressed, child: child),
      .text => TextButton(onPressed: onPressed, child: child),
    };
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool danger = false,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        TextButton(
          style: danger
              ? TextButton.styleFrom(foregroundColor: context.colors.error)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return answer ?? false;
}

/// A form from the bottom of the screen, above the keyboard.
Future<T?> showFormSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => Padding(
    padding: .only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: const .fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Text(title, style: context.text.headlineSmall),
          const SizedBox(height: 20),
          builder(context),
        ],
      ),
    ),
  ),
);

/// A field with its label always visible above it.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .only(bottom: 18),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        Text(label, style: context.text.titleSmall),
        child,
      ],
    ),
  );
}

String? filledIn(String? value) =>
    value == null || value.trim().isEmpty ? 'À remplir' : null;
