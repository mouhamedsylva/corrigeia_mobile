import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';

/// A mark as on a real copy: circled in pencil while it is only a proposal,
/// in red ink once the teacher has validated it.
class ScoreMark extends StatefulWidget {
  const ScoreMark({
    super.key,
    required this.score,
    required this.maxScore,
    required this.validated,
    this.size = 88,
  });

  final double? score;
  final double maxScore;
  final bool validated;

  /// Width of the circle.
  final double size;

  @override
  State<ScoreMark> createState() => _ScoreMarkState();
}

class _ScoreMarkState extends State<ScoreMark> {
  /// Only when the teacher validates, not for a mark already in red.
  bool _draw = false;

  @override
  void didUpdateWidget(ScoreMark old) {
    super.didUpdateWidget(old);
    if (old.validated != widget.validated) _draw = widget.validated;
  }

  @override
  Widget build(BuildContext context) {
    final ScoreMark(:score, :maxScore, :validated, :size) = widget;
    final color = validated ? context.ink.red : context.ink.pencil;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: score == null
          ? 'Pas encore de note'
          : 'Note ${validated ? 'validée' : 'proposée'} : '
                '${formatPoints(score)} sur ${formatPoints(maxScore)}',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size * 0.68,
        child: TweenAnimationBuilder<double>(
          // A new key restarts the stroke: the pen goes round when validating.
          key: ValueKey(validated),
          tween: Tween(begin: _draw && !still ? 0 : 1, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeInOutCubic,
          builder: (context, progress, child) => CustomPaint(
            painter: _HandCircle(
              color: score == null ? context.colors.outlineVariant : color,
              progress: progress,
              inked: validated,
            ),
            child: child,
          ),
          child: Padding(
            padding: .symmetric(horizontal: size * 0.16),
            child: Center(
              child: FittedBox(
                child: Text.rich(
                  TextSpan(
                    text: formatPoints(score),
                    children: [
                      TextSpan(
                        text: '/${formatPoints(maxScore)}',
                        style: TextStyle(fontSize: size * 0.15),
                      ),
                    ],
                  ),
                  textScaler: .noScaling,
                  style: context.text.titleLarge!.copyWith(
                    fontSize: size * 0.29,
                    color: color,
                    fontFeatures: tabular,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An ellipse that does not quite close, like one drawn in a single gesture.
class _HandCircle extends CustomPainter {
  _HandCircle({
    required this.color,
    required this.progress,
    required this.inked,
  });

  final Color color;
  final double progress;
  final bool inked;

  @override
  void paint(Canvas canvas, Size size) {
    const start = -2.3;
    const turn = 2 * math.pi + 0.55;
    const steps = 72;
    final center = size.center(.zero);
    final path = Path();
    for (var i = 0; i <= steps * progress; i++) {
      final t = i / steps;
      final angle = start + turn * t;
      // The radius drifts slightly, so that the ends cross instead of meeting.
      final drift = 0.93 + 0.07 * t + 0.015 * math.sin(angle * 3);
      final point =
          center +
          Offset(
            math.cos(angle) * (size.width / 2 - 2) * drift,
            math.sin(angle) * (size.height / 2 - 2) * drift,
          );
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = .stroke
        ..strokeWidth = inked ? 2.6 : 1.4
        ..strokeCap = .round
        ..strokeJoin = .round,
    );
  }

  @override
  bool shouldRepaint(_HandCircle old) =>
      old.progress != progress || old.color != color || old.inked != inked;
}
