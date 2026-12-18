// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/services/android_saf_snapshot_port.dart';
import 'package:kotonoha/data/services/snapshot_file_port.dart';

Future<List<PlatformFile>> defaultSnapshotPickerPick() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['json'],
  );
  if (file == null) return [];
  return [file];
}

Future<Uri?> defaultSnapshotPickerSave({
  required String fileName,
  required Uint8List bytes,
}) {
  return FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    mimeType: 'application/json',
  );
}

/// System save-as. Darwin / desktop / web keep [FilePicker.saveFile] (those
/// hosts already confirm the write). Android uses [AndroidSafSnapshotPort]
/// directly (SAF, no extra storage permission) to guarantee write completion
/// rather than trusting a picker URI alone.
class FilePickerSnapshotPort implements SnapshotFilePort {
  FilePickerSnapshotPort({
    SnapshotFilePort? android,
    Future<Uri?> Function({required String fileName, required Uint8List bytes})?
    saveWithPicker,
    Future<List<PlatformFile>> Function()? pickWithPicker,
    this._preferAndroidSaf,
    this._isWeb,
  }) : _android = android ?? AndroidSafSnapshotPort(),
       _saveWithPicker = saveWithPicker ?? defaultSnapshotPickerSave,
       _pickWithPicker = pickWithPicker ?? defaultSnapshotPickerPick;

  final SnapshotFilePort _android;
  final Future<Uri?> Function({
    required String fileName,
    required Uint8List bytes,
  })
  _saveWithPicker;
  final Future<List<PlatformFile>> Function() _pickWithPicker;
  final bool? _preferAndroidSaf;
  final bool? _isWeb;

  bool get _runningOnWeb => _isWeb ?? kIsWeb;

  bool get _useAndroidSaf =>
      _preferAndroidSaf ??
      (!_runningOnWeb && defaultTargetPlatform == TargetPlatform.android);

  @override
  Future<SnapshotSaveOutcome> save({
    required String suggestedName,
    required String contents,
  }) async {
    if (_useAndroidSaf) {
      return _android.save(suggestedName: suggestedName, contents: contents);
    }
    try {
      final uri = await _saveWithPicker(
        fileName: suggestedName,
        bytes: Uint8List.fromList(utf8.encode(contents)),
      );
      // On Web, FilePicker.saveFile triggers a browser download and returns
      // null by design (no file path is exposed to JS).
      if (uri == null && !_runningOnWeb) return SnapshotSaveOutcome.cancelled;
      return SnapshotSaveOutcome.saved;
    } catch (_) {
      return SnapshotSaveOutcome.failed;
    }
  }

  @override
  Future<SnapshotPickResult> pick() async {
    try {
      final files = await _pickWithPicker();
      if (files.isEmpty) {
        return const SnapshotPickResult(SnapshotPickOutcome.cancelled);
      }
      final bytes = await files.first.readAsBytes();
      return SnapshotPickResult(
        SnapshotPickOutcome.picked,
        contents: utf8.decode(bytes),
      );
    } catch (_) {
      return const SnapshotPickResult(SnapshotPickOutcome.failed);
    }
  }
}
