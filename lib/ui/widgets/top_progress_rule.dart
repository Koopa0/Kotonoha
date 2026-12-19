// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:material_ui/material_ui.dart';

/// Razor-thin animated progress rule shared by Drill and Lesson Learn headers.
class const TopProgressRule({
  required final double progress,
  super.key,
  final Duration duration = const Duration(milliseconds: 260),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : duration,
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => LinearProgressIndicator(
          value: value,
          minHeight: 2.5,
          backgroundColor: scheme.outlineVariant,
        ),
      ),
    );
  }
}
