// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:math';

import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Restrained horizontal shake feedback when an answer is missed.
/// Respects [MediaQuery.disableAnimationsOf] for reduced-motion accessibility.
class ShakeOnTrigger extends StatefulWidget {
  const ShakeOnTrigger({required this.trigger, required this.child, super.key});

  /// Incrementing or toggling to true fires a gentle horizontal shake once.
  final bool trigger;
  final Widget child;

  @override
  State<ShakeOnTrigger> createState() => _ShakeOnTriggerState();
}

class _ShakeOnTriggerState extends State<ShakeOnTrigger>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void didUpdateWidget(ShakeOnTrigger oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.trigger && widget.trigger) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final dx = sin(t * pi * 3) * (1 - t) * 7.0;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}

/// Subtle 3-bar Japanese TTS audio waveform indicator inside a RepaintBoundary.
class SoundWaveIndicator extends StatefulWidget {
  const SoundWaveIndicator({
    required this.active,
    required this.color,
    super.key,
  });

  final bool active;
  final Color color;

  @override
  State<SoundWaveIndicator> createState() => _SoundWaveIndicatorState();
}

class _SoundWaveIndicatorState extends State<SoundWaveIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.active && !disableMotion && !_controller.isAnimating) {
      _controller.repeat();
    } else if ((!widget.active || disableMotion) && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void didUpdateWidget(SoundWaveIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        _controller.repeat();
      }
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) {
      return Icon(Icons.volume_up_rounded, size: 18, color: widget.color);
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final phase = _controller.value * 2 * pi;
          return SizedBox(
            width: 18,
            height: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    width: 3.5,
                    height: 6 + (sin(phase + i * 1.4).abs() * 9),
                    decoration: BoxDecoration(
                      color: widget.color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Calm 7-day study rhythm dots (zero streak-loss guilt, just gentle feedback).
class WeeklyRhythmStrip extends StatelessWidget {
  const WeeklyRhythmStrip({required this.activeDays, super.key});

  /// 7 booleans ordered oldest -> today.
  final List<bool> activeDays;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final activeCount = activeDays.where((d) => d).length;

    return Semantics(
      label: '過去 7 天有 $activeCount 天打開練習',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < activeDays.length; i++)
            Padding(
              padding: EdgeInsets.only(
                right: i == activeDays.length - 1 ? 0 : 5,
              ),
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                width: i == activeDays.length - 1 ? 7.5 : 5.5,
                height: i == activeDays.length - 1 ? 7.5 : 5.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: activeDays[i]
                      ? (i == activeDays.length - 1
                            ? palette.komorebi
                            : scheme.primary)
                      : Colors.transparent,
                  border: Border.all(
                    color: activeDays[i] ? Colors.transparent : scheme.outline,
                    width: 1.2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact animated arc displaying today's gentle daily goal (e.g. 5–10 items).
class DailyGoalRing extends StatelessWidget {
  const DailyGoalRing({
    required this.done,
    required this.goal,
    super.key,
    this.size = 48,
  });

  final int done;
  final int goal;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final fraction = goal == 0 ? 0.0 : (done / goal).clamp(0.0, 1.0);
    final reached = done >= goal && goal > 0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: '今日進度 $done / $goal 題',
      excludeSemantics: true,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: fraction),
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: _ArcRingPainter(
                  value: value,
                  trackColor: scheme.outline,
                  fillColor: reached ? palette.komorebi : scheme.primary,
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$done',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: reached ? palette.komorebi : scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ArcRingPainter extends CustomPainter {
  const _ArcRingPainter({
    required this.value,
    required this.trackColor,
    required this.fillColor,
  });

  final double value;
  final Color trackColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (min(size.width, size.height) - 6) / 2;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2;
    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * value,
        false,
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcRingPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.fillColor != fillColor;
}
