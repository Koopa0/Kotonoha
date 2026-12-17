// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/curriculum.dart';

import '../services/fake_preferences_service.dart';

void main() {
  final now = DateTime(2026, 12, 17, 12);

  test('StudyProgressRepository persists, recovers from corrupt JSON, and retries failed saves', () async {
    final prefs = FakePreferencesService();
    final repo = await LocalStudyProgressRepository.load(prefs, now: now);
    expect(repo.progress.statusOf('j1-l01'), UnitStatus.studying);

    final ok = await repo.setUnitStatus('j1-l02', UnitStatus.studying, now);
    expect(ok, isTrue);
    expect(repo.hasPendingSaveError, isFalse);

    final reloaded = await LocalStudyProgressRepository.load(prefs, now: now);
    expect(reloaded.progress.statusOf('j1-l02'), UnitStatus.studying);

    // Corrupt storage falls back honestly to clean initial state.
    await prefs.writeString(LocalStudyProgressRepository.storageKey, '{bad');
    final recovered = await LocalStudyProgressRepository.load(prefs, now: now);
    expect(recovered.progress.statusOf('j1-l01'), UnitStatus.studying);

    // Failed write raises hasPendingSaveError and retry clears it.
    prefs.failWrites.add(LocalStudyProgressRepository.storageKey);
    final failed = await recovered.setUnitStatus(
      'j1-l03',
      UnitStatus.completed,
      now,
    );
    expect(failed, isFalse);
    expect(recovered.hasPendingSaveError, isTrue);

    prefs.failWrites.clear();
    final retried = await recovered.retrySave();
    expect(retried, isTrue);
    expect(recovered.hasPendingSaveError, isFalse);
  });

  test('SettingsRepository persists theme and speed preferences', () async {
    final prefs = FakePreferencesService();
    final repo = await LocalSettingsRepository.load(prefs);
    expect(repo.settings.theme, AppThemePreference.system);

    await repo.update(
      repo.settings.copyWith(
        theme: AppThemePreference.dark,
        speechSpeed: SpeechSpeed.slow,
      ),
    );
    final reloaded = await LocalSettingsRepository.load(prefs);
    expect(reloaded.settings.theme, AppThemePreference.dark);
    expect(reloaded.settings.speechSpeed, SpeechSpeed.slow);
  });
}
