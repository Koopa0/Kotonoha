// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/asset_curriculum_loader.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';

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

  test('LocalCurriculumRepository reconstructs generated sprint and daily conjugation drills by ID', () {
    const entry = LexiconEntry(
      id: 'v-iku',
      written: '行く',
      reading: 'いく',
      meaningZh: '去',
      wordClass: WordClass.godan,
      unitId: 'j1-l05',
      unitOrder: 5,
      isIrregularIku: true,
    );
    final repo = LocalCurriculumRepository(
      const CurriculumBundle(books: [], units: [], lexicon: [entry]),
    );

    final sprint = repo.drillById('sprint-v-iku-te-3');
    expect(sprint, isA<ConjugationDrill>());
    expect((sprint! as ConjugationDrill).targetForm, ConjugationForm.te);
    expect(sprint.id, 'sprint-v-iku-te-3');

    final daily = repo.drillById('daily-conj-v-iku-masu');
    expect(daily, isA<ConjugationDrill>());
    expect((daily! as ConjugationDrill).targetForm, ConjugationForm.masu);
    expect(repo.drillById('sprint-unknown-te-0'), isNull);
  });

  test('StudyProgressRepository serializes concurrent writes and quarantines corrupt JSON', () async {
    final prefs = FakePreferencesService();
    prefs.seed(LocalStudyProgressRepository.storageKey, '{corrupt-raw');
    final repo = await LocalStudyProgressRepository.load(prefs, now: now);
    expect(repo.recoveredFromCorruptData, isTrue);
    expect(
      prefs.readString(LocalStudyProgressRepository.corruptBackupKey),
      '{corrupt-raw',
    );
    repo.dismissCorruptDataWarning();
    expect(repo.recoveredFromCorruptData, isFalse);

    // Rapid back-to-back writes must never overlap on disk and must end with
    // the latest revision persisted.
    final gate = PlatformGate();
    prefs.writeGates[LocalStudyProgressRepository.storageKey] = gate;
    final first = repo.setUnitStatus('j1-l02', UnitStatus.studying, now);
    await gate.entered;
    final second = repo.setUnitStatus('j1-l03', UnitStatus.completed, now);
    gate.release();
    prefs.writeGates.remove(LocalStudyProgressRepository.storageKey);

    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(prefs.sawOverlap, isFalse);

    final reloaded = await LocalStudyProgressRepository.load(
      FakePreferencesService.restarted(prefs),
      now: now,
    );
    expect(reloaded.progress.statusOf('j1-l03'), UnitStatus.completed);
    expect(reloaded.recoveredFromCorruptData, isFalse);
  });

  test('SettingsRepository quarantines corrupt JSON, serializes writes, and waits for reload on retry', () async {
    final prefs = FakePreferencesService();
    prefs.seed(LocalSettingsRepository.storageKey, '{bad-settings');
    final repo = await LocalSettingsRepository.load(prefs);
    expect(repo.settings.theme, AppThemePreference.system);
    expect(
      prefs.readString(LocalSettingsRepository.corruptBackupKey),
      '{bad-settings',
    );

    // Concurrent updates serialize without overlap and persist the latest edit.
    final writeGate = PlatformGate();
    prefs.writeGates[LocalSettingsRepository.storageKey] = writeGate;
    final first = repo.update(
      repo.settings.copyWith(theme: AppThemePreference.light),
    );
    await writeGate.entered;
    final second = repo.update(
      repo.settings.copyWith(theme: AppThemePreference.dark),
    );
    writeGate.release();
    prefs.writeGates.remove(LocalSettingsRepository.storageKey);

    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(prefs.sawOverlap, isFalse);
    expect(
      (await LocalSettingsRepository.load(
        FakePreferencesService.restarted(prefs),
      )).settings.theme,
      AppThemePreference.dark,
    );

    // retrySave() called during a failed write's reload() must wait for reload
    // to finish before starting its retry, then persist cleanly.
    final reloadGate = PlatformGate();
    prefs.reloadGate = reloadGate;
    prefs.failWriteOnAttempt[LocalSettingsRepository.storageKey] = {3};
    final failed = repo.update(
      repo.settings.copyWith(speechSpeed: SpeechSpeed.slow),
    );
    await reloadGate.entered;

    final retry = repo.retrySave();
    await Future<void>.delayed(Duration.zero);
    // Retry must not have written over durable storage before reload finishes.
    expect(
      (await LocalSettingsRepository.load(
        FakePreferencesService.restarted(prefs),
      )).settings.speechSpeed,
      SpeechSpeed.normal,
    );

    reloadGate.release();
    prefs.reloadGate = null;

    expect(await failed, isFalse);
    expect(await retry, isTrue);
    expect(repo.hasPendingSaveError, isFalse);
    expect(
      (await LocalSettingsRepository.load(
        FakePreferencesService.restarted(prefs),
      )).settings.speechSpeed,
      SpeechSpeed.slow,
    );
  });
}
