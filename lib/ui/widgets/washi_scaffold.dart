// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:math';

import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Light/dark adaptive washi-paper backdrop isolated inside a [RepaintBoundary]
/// so foreground animations never trigger background grain repaints.
class WashiBackdrop extends StatelessWidget {
  const WashiBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = KotonohaPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(color: palette.paper),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _WashiGrainPainter(
                fleckColor: palette.washiFleck.withValues(
                  alpha: isDark ? 0.14 : 0.45,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Constrains page content to a calm readable column on tablets and landscape.
class EditorialColumn extends StatelessWidget {
  const EditorialColumn({required this.child, super.key, this.maxWidth = 600});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

class _WashiGrainPainter extends CustomPainter {
  const _WashiGrainPainter({required this.fleckColor});

  final Color fleckColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = fleckColor
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    final rng = Random(20260704);
    final count = ((size.width * size.height) / 14000).clamp(24, 90).round();
    for (var i = 0; i < count; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final len = 6 + rng.nextDouble() * 14;
      final angle = rng.nextDouble() * pi;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + cos(angle) * len, y + sin(angle) * len),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WashiGrainPainter oldDelegate) =>
      oldDelegate.fleckColor != fleckColor;
}
