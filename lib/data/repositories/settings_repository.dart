// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/services/preferences_service.dart';
import 'package:kotonoha/data/services/serial_json_store.dart';
import 'package:kotonoha/domain/models/app_settings.dart';

/// Persisted user preferences (theme mode, furigana default, TTS speed, typing).
abstract class SettingsRepository extends ChangeNotifier {
  AppSettings get settings;

  /// True when the last durable write failed and has not been retried cleanly.
  bool get hasPendingSaveError => false;

  Future<bool> update(AppSettings next);

  Future<bool> retrySave() async => true;
}

class LocalSettingsRepository extends SettingsRepository {
  LocalSettingsRepository({
    required PreferencesService prefs,
    required AppSettings initial,
  }) : _settings = initial {
    _store = SerialJsonStore(
      prefs: prefs,
      storageKey: storageKey,
      corruptBackupKey: corruptBackupKey,
      onErrorStateChanged: notifyListeners,
    );
  }

  static const String storageKey = 'kotonoha.app_settings';
  static const String corruptBackupKey = 'kotonoha.app_settings.corrupt_backup';

  static Future<LocalSettingsRepository> load(PreferencesService prefs) async {
    final raw = prefs.readString(storageKey);
    var initial = const AppSettings();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, Object?>) {
          initial = AppSettings.fromJson(decoded);
        } else {
          await SerialJsonStore.quarantineCorruptRaw(
            prefs,
            backupKey: corruptBackupKey,
            raw: raw,
          );
        }
      } catch (_) {
        await SerialJsonStore.quarantineCorruptRaw(
          prefs,
          backupKey: corruptBackupKey,
          raw: raw,
        );
      }
    }
    return LocalSettingsRepository(prefs: prefs, initial: initial);
  }

  late final SerialJsonStore _store;
  AppSettings _settings;

  @override
  AppSettings get settings => _settings;

  @override
  bool get hasPendingSaveError => _store.hasPendingSaveError;

  @override
  Future<bool> update(AppSettings next) {
    _settings = next;
    notifyListeners();
    return _store.enqueue(() => _settings.toJson());
  }

  @override
  Future<bool> retrySave() => _store.retry(() => _settings.toJson());
}
