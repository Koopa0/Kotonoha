// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:material_ui/material_ui.dart';

/// Returns `true` when focus currently sits inside a text input so global
/// single-key shortcuts (`R`, `1–4`, `Space`, arrow keys) never hijack typing.
bool isTextFieldFocused() {
  final focusContext = FocusManager.instance.primaryFocus?.context;
  if (focusContext == null) return false;
  return focusContext.widget is EditableText ||
      focusContext.findAncestorStateOfType<EditableTextState>() != null;
}
