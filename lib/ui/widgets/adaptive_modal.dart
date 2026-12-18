// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Viewport width threshold where Kotonoha switches from compact mobile sheets
/// and bottom navigation to desktop/web multi-column studio layouts and dialogs.
const double kDesktopBreakpoint = 840;

/// Returns true when the current viewport has desktop/web studio width.
bool isDesktopLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kDesktopBreakpoint;

/// Presents a centered, mouse-friendly editorial [Dialog] on desktop/web widths
/// and a native draggable modal bottom sheet on compact mobile screens.
Future<T?> showAdaptiveModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double maxWidth = 560,
  double maxHeight = 720,
}) {
  if (!isDesktopLayout(context)) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: builder,
    );
  }

  return showDialog<T>(
    context: context,
    builder: (dialogCtx) {
      final palette = KotonohaPalette.of(dialogCtx);
      final screenHeight = MediaQuery.sizeOf(dialogCtx).height;
      final clampedHeight = (screenHeight - 64).clamp(360.0, maxHeight);
      return Dialog(
        backgroundColor: palette.paper,
        elevation: 6,
        insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: palette.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: clampedHeight,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 6, 8, 0),
                  child: IconButton(
                    tooltip: '關閉',
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ),
              ),
              Flexible(child: Builder(builder: builder)),
            ],
          ),
        ),
      );
    },
  );
}

/// Wraps modal content in [DraggableScrollableSheet] on compact mobile sheets,
/// or passes through directly on desktop/web dialogs so trackpad & scroll-wheel
/// scrolling feels native.
class AdaptiveSheetContainer extends StatelessWidget {
  const AdaptiveSheetContainer({
    required this.builder,
    super.key,
    this.initialChildSize = 0.78,
    this.minChildSize = 0.5,
    this.maxChildSize = 0.92,
    this.snapSizes,
  });

  final Widget Function(BuildContext context, ScrollController? controller)
  builder;
  final double initialChildSize;
  final double minChildSize;
  final double maxChildSize;
  final List<double>? snapSizes;

  @override
  Widget build(BuildContext context) {
    if (isDesktopLayout(context)) {
      return builder(context, null);
    }
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: initialChildSize,
      minChildSize: minChildSize,
      maxChildSize: maxChildSize,
      snap: snapSizes != null,
      snapSizes: snapSizes,
      builder: builder,
    );
  }
}
