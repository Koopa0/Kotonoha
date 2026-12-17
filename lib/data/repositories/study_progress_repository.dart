// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/services/preferences_service.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/study_progress.dart';

/// Single truth owner for learner progress (unit scope, SRS mastery, mistakes,
/// and daily activity). Replaces the five fragmented repositories of old.
abstract class StudyProgressRepository extends ChangeNotifier {
  StudyProgress get progress;

  /// True when the last durable write failed and has not been retried cleanly.
  bool get hasPendingSaveError;

  Future<bool> saveProgress(StudyProgress next);

  Future<bool> setUnitStatus(String unitId, UnitStatus status, DateTime now);

  Future<bool> recordLearnProgress({
    required String unitId,
    required int pageIndex,
    required DateTime now,
    bool markActivity = false,
  });

  Future<bool> markUnitsCompletedAndFocus({
    required List<String> completedUnitIds,
    required String focusUnitId,
    required DateTime now,
  });

  Future<bool> resetAll(DateTime now);

  Future<bool> retrySave();
}

class LocalStudyProgressRepository extends StudyProgressRepository {
  LocalStudyProgressRepository({
    required PreferencesService prefs,
    required StudyProgress initial,
  }) : _storage = prefs,
       _progress = initial;

  static const String storageKey = 'kotonoha.study_progress';

  static Future<LocalStudyProgressRepository> load(
    PreferencesService prefs, {
    DateTime? now,
  }) async {
    final clockNow = now ?? DateTime.now();
    final raw = prefs.readString(storageKey);
    StudyProgress initial;
    if (raw == null || raw.isEmpty) {
      initial = StudyProgress.initial(clockNow);
    } else {
      try {
        final decoded = jsonDecode(raw);
        initial = decoded is Map<String, Object?>
            ? StudyProgress.fromJson(decoded, fallbackNow: clockNow)
            : StudyProgress.initial(clockNow);
      } catch (_) {
        initial = StudyProgress.initial(clockNow);
      }
    }
    return LocalStudyProgressRepository(prefs: prefs, initial: initial);
  }

  final PreferencesService _storage;
  StudyProgress _progress;
  bool _hasPendingSaveError = false;

  @override
  StudyProgress get progress => _progress;

  @override
  bool get hasPendingSaveError => _hasPendingSaveError;

  @override
  Future<bool> saveProgress(StudyProgress next) async {
    _progress = next;
    notifyListeners();
    return _persist();
  }

  @override
  Future<bool> setUnitStatus(
    String unitId,
    UnitStatus status,
    DateTime now,
  ) async {
    final nextStatuses = Map<String, UnitStatus>.of(_progress.unitStatuses);
    nextStatuses[unitId] = status;
    return saveProgress(
      _progress.copyWith(
        unitStatuses: nextStatuses,
        lastActiveUnitId: status == UnitStatus.studying
            ? unitId
            : _progress.lastActiveUnitId,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<bool> recordLearnProgress({
    required String unitId,
    required int pageIndex,
    required DateTime now,
    bool markActivity = false,
  }) async {
    final nextPositions = Map<String, int>.of(_progress.learnCardPositions);
    nextPositions[unitId] = pageIndex;
    Map<String, DailyActivity>? nextActivity;
    if (markActivity) {
      final dateKey = StudyProgress.dateKeyOf(now);
      nextActivity = Map<String, DailyActivity>.of(_progress.dailyActivity);
      final today = nextActivity[dateKey];
      nextActivity[dateKey] = DailyActivity(
        dateKey: dateKey,
        answeredCount: today?.answeredCount ?? 0,
        correctCount: today?.correctCount ?? 0,
        learnedCardsCount: (today?.learnedCardsCount ?? 0) + 1,
      );
    }
    return saveProgress(
      _progress.copyWith(
        lastActiveUnitId: unitId,
        learnCardPositions: nextPositions,
        dailyActivity: nextActivity,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<bool> markUnitsCompletedAndFocus({
    required List<String> completedUnitIds,
    required String focusUnitId,
    required DateTime now,
  }) async {
    final nextStatuses = Map<String, UnitStatus>.of(_progress.unitStatuses);
    for (final id in completedUnitIds) {
      nextStatuses[id] = UnitStatus.completed;
    }
    nextStatuses[focusUnitId] = UnitStatus.studying;
    return saveProgress(
      _progress.copyWith(
        unitStatuses: nextStatuses,
        lastActiveUnitId: focusUnitId,
        updatedAt: now,
      ),
    );
  }

  @override
  Future<bool> resetAll(DateTime now) async {
    return saveProgress(StudyProgress.initial(now));
  }

  @override
  Future<bool> retrySave() => _persist();

  Future<bool> _persist() async {
    try {
      final encoded = jsonEncode(_progress.toJson());
      final ok = await _storage.writeString(storageKey, encoded);
      if (_hasPendingSaveError != !ok) {
        _hasPendingSaveError = !ok;
        notifyListeners();
      }
      return ok;
    } catch (_) {
      if (!_hasPendingSaveError) {
        _hasPendingSaveError = true;
        notifyListeners();
      }
      return false;
    }
  }
}
