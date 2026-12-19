// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:convert';

import 'package:kotonoha/data/services/preferences_service.dart';

/// Serializes JSON writes to one [PreferencesService] key using a coalescing
/// revision loop so rapid updates never overlap or regress durable state.
class SerialJsonStore {
  SerialJsonStore({
    required PreferencesService prefs,
    required this.storageKey,
    required this.corruptBackupKey,
    this.onErrorStateChanged,
  }) : _storage = prefs;

  final PreferencesService _storage;
  final String storageKey;
  final String corruptBackupKey;
  final void Function()? onErrorStateChanged;

  bool _hasPendingSaveError = false;
  int _revision = 0;
  int _persistedRevision = 0;
  Future<bool>? _inFlightFlush;

  bool get hasPendingSaveError => _hasPendingSaveError;

  /// Preserves the first corrupt raw string under [corruptBackupKey] without
  /// overwriting [storageKey] or blocking app startup.
  static Future<void> quarantineCorruptRaw(
    PreferencesService prefs, {
    required String backupKey,
    required String raw,
  }) async {
    try {
      final existing = prefs.readString(backupKey);
      if (existing == null || existing.isEmpty) {
        await prefs.writeString(backupKey, raw);
      }
    } catch (_) {
      // Best-effort quarantine; never block app startup.
    }
  }

  /// Schedules a serialized write returning the latest snapshot from [encode].
  Future<bool> enqueue(Map<String, Object?> Function() encode) {
    _revision++;
    return _scheduleFlush(encode, forceRetry: false);
  }

  /// Forces a fresh flush attempt after a previous failure, waiting for any
  /// in-flight write (including its failure `reload()`) to settle first.
  Future<bool> retry(Map<String, Object?> Function() encode) =>
      _scheduleFlush(encode, forceRetry: true);

  Future<bool> _scheduleFlush(
    Map<String, Object?> Function() encode, {
    required bool forceRetry,
  }) async {
    while (_inFlightFlush != null) {
      await _inFlightFlush;
      if (_persistedRevision >= _revision) {
        return !_hasPendingSaveError;
      }
      if (!forceRetry && _hasPendingSaveError) {
        return false;
      }
    }
    if (_persistedRevision >= _revision && !_hasPendingSaveError) {
      return true;
    }
    final flush = _flush(encode);
    _inFlightFlush = flush;
    try {
      return await flush;
    } finally {
      if (identical(_inFlightFlush, flush)) {
        _inFlightFlush = null;
      }
    }
  }

  Future<bool> _flush(Map<String, Object?> Function() encode) async {
    while (_persistedRevision < _revision) {
      final targetRevision = _revision;
      bool ok;
      try {
        final encoded = jsonEncode(encode());
        ok = await _storage.writeString(storageKey, encoded);
      } catch (_) {
        ok = false;
      }
      if (!ok) {
        try {
          await _storage.reload();
        } catch (_) {}
        if (!_hasPendingSaveError) {
          _hasPendingSaveError = true;
          onErrorStateChanged?.call();
        }
        return false;
      }
      _persistedRevision = targetRevision;
    }
    if (_hasPendingSaveError) {
      _hasPendingSaveError = false;
      onErrorStateChanged?.call();
    }
    return true;
  }
}
