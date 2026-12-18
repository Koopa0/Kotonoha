// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:math';

import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Light/dark adaptive warm washi-paper backdrop with a subtle komorebi light
/// wash and delicate paper fibers, isolated inside a [RepaintBoundary].
class WashiBackdrop extends StatelessWidget {
  const WashiBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = KotonohaPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glowColor = Color.lerp(
      palette.paper,
      palette.komorebiSoft,
      isDark ? 0.28 : 0.78,
    )!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.paper,
        gradient: RadialGradient(
          center: const Alignment(0.85, -0.88),
          radius: 1.25,
          colors: [glowColor, palette.paper],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _WashiGrainPainter(
                fleckColor: palette.washiFleck.withValues(
                  alpha: isDark ? 0.16 : 0.32,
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
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round;

    final rng = Random(20260704);
    final count = ((size.width * size.height) / 11000).clamp(32, 110).round();
    for (var i = 0; i < count; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final len = 5 + rng.nextDouble() * 13;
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
