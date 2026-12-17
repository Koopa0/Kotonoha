// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/services/preferences_service.dart';
import 'package:kotonoha/domain/models/app_settings.dart';

/// Persisted user preferences (theme mode, furigana default, TTS speed, typing).
abstract class SettingsRepository extends ChangeNotifier {
  AppSettings get settings;

  Future<bool> update(AppSettings next);
}

class LocalSettingsRepository extends SettingsRepository {
  LocalSettingsRepository({
    required PreferencesService prefs,
    required AppSettings initial,
  }) : _storage = prefs,
       _settings = initial;

  static const String storageKey = 'kotonoha.app_settings';

  static Future<LocalSettingsRepository> load(PreferencesService prefs) async {
    final raw = prefs.readString(storageKey);
    var initial = const AppSettings();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, Object?>) {
          initial = AppSettings.fromJson(decoded);
        }
      } catch (_) {
        // Keep defaults on corrupt JSON.
      }
    }
    return LocalSettingsRepository(prefs: prefs, initial: initial);
  }

  final PreferencesService _storage;
  AppSettings _settings;

  @override
  AppSettings get settings => _settings;

  @override
  Future<bool> update(AppSettings next) async {
    _settings = next;
    notifyListeners();
    try {
      return await _storage.writeString(storageKey, jsonEncode(next.toJson()));
    } catch (_) {
      return false;
    }
  }
}
