// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/foundation.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/snapshot_file_port.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';
import 'package:kotonoha/domain/models/drill_session.dart';
import 'package:kotonoha/domain/use_cases/progress_backup_service.dart';
import 'package:kotonoha/domain/use_cases/weakness_analyzer.dart';

/// User-facing status after export or restore.
enum BackupFeedbackKind { success, cancelled, failed }

class BackupFeedback {
  const BackupFeedback({required this.kind, required this.message});

  final BackupFeedbackKind kind;
  final String message;
}

/// ViewModel for the Mastery (弱點診斷) tab and backup/restore actions.
class MasteryViewModel extends ChangeNotifier {
  MasteryViewModel({
    required CurriculumRepository curriculum,
    required StudyProgressRepository progress,
    required SettingsRepository settings,
    required SnapshotFilePort files,
    DateTime Function()? clock,
  }) : _curriculumRepo = curriculum,
       _progressRepo = progress,
       _settingsRepo = settings,
       _filePort = files,
       _clock = clock ?? DateTime.now {
    _progressRepo.addListener(_onChanged);
  }

  final CurriculumRepository _curriculumRepo;
  final StudyProgressRepository _progressRepo;
  final SettingsRepository _settingsRepo;
  final SnapshotFilePort _filePort;
  final DateTime Function() _clock;
  bool _disposed = false;

  MasteryDiagnostics get diagnostics => WeaknessAnalyzer.analyze(
    books: _curriculumRepo.books,
    units: _curriculumRepo.units,
    progress: _progressRepo.progress,
    now: _clock(),
  );

  List<DrillItem> get unresolvedMistakeItems {
    final items = <DrillItem>[];
    for (final entry in _progressRepo.progress.unresolvedMistakes) {
      final item = _curriculumRepo.drillById(entry.itemId);
      if (item != null) items.add(item);
    }
    return List<DrillItem>.unmodifiable(items);
  }

  DrillSessionPlan buildMistakeSession() {
    final items = unresolvedMistakeItems.take(15).toList(growable: false);
    return DrillSessionPlan(
      kind: SessionKind.mistakeReview,
      title: '錯題本強化',
      subtitle: '${items.length} 題待清空',
      items: items,
    );
  }

  DrillSessionPlan buildWeakGrammarSession(GrammarPoint point) {
    final quiet = _settingsRepo.settings.quietMode;
    final unit = _curriculumRepo.unitById(point.unitId);
    final items =
        unit?.drills
            .where(
              (d) =>
                  d.grammarPointId == point.id && (!quiet || d is! ListenDrill),
            )
            .toList(growable: false) ??
        const <DrillItem>[];
    return DrillSessionPlan(
      kind: SessionKind.unitPractice,
      title: point.pattern,
      subtitle: '${items.length} 題弱點專練',
      items: items,
    );
  }

  DrillSessionPlan buildPitfallSession(PitfallStat pitfall) {
    final quiet = _settingsRepo.settings.quietMode;
    final matching = <DrillItem>[];
    for (final unit in _curriculumRepo.units) {
      for (final drill in unit.drills) {
        if (drill.pitfallTag != pitfall.tag) continue;
        if (quiet && drill is ListenDrill) continue;
        matching.add(drill);
      }
    }
    if (matching.length < 3 && matching.isNotEmpty) {
      final gpIds = matching.map((d) => d.grammarPointId).toSet();
      final seenIds = matching.map((d) => d.id).toSet();
      for (final unit in _curriculumRepo.units) {
        for (final drill in unit.drills) {
          if (seenIds.contains(drill.id)) continue;
          if (!gpIds.contains(drill.grammarPointId)) continue;
          if (quiet && drill is ListenDrill) continue;
          matching.add(drill);
          seenIds.add(drill.id);
          if (matching.length >= 3) break;
        }
        if (matching.length >= 3) break;
      }
    }
    final picked = matching.take(5).toList(growable: false);
    return DrillSessionPlan(
      kind: SessionKind.unitPractice,
      title: pitfall.labelZh,
      subtitle: '${picked.length} 題常錯診斷專練',
      items: picked,
    );
  }

  /// Marks units before [targetOrder] as completed and sets the unit at
  /// [targetOrder] as the active studying focus for learners with prior Japanese.
  Future<void> jumpStartToUnitOrder(int targetOrder) async {
    final completedIds = _curriculumRepo.units
        .where((u) => u.order < targetOrder)
        .map((u) => u.id)
        .toList(growable: false);
    final focus = _curriculumRepo.units
        .where((u) => u.order == targetOrder)
        .firstOrNull;
    if (focus == null) return;
    await _progressRepo.markUnitsCompletedAndFocus(
      completedUnitIds: completedIds,
      focusUnitId: focus.id,
      now: _clock(),
    );
  }

  Future<BackupFeedback> exportBackup() async {
    final now = _clock();
    final encoded = ProgressBackupCodec.encode(
      progress: _progressRepo.progress,
      settings: _settingsRepo.settings,
      exportedAt: now,
    );
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final outcome = await _filePort.save(
      suggestedName: 'kotonoha-backup-$stamp.json',
      contents: encoded,
    );
    return switch (outcome) {
      SnapshotSaveOutcome.saved => const BackupFeedback(
        kind: BackupFeedbackKind.success,
        message: '已匯出學習進度備份檔',
      ),
      SnapshotSaveOutcome.cancelled => const BackupFeedback(
        kind: BackupFeedbackKind.cancelled,
        message: '已取消匯出',
      ),
      SnapshotSaveOutcome.failed => const BackupFeedback(
        kind: BackupFeedbackKind.failed,
        message: '匯出失敗，請確認儲存空間權限',
      ),
    };
  }

  Future<BackupFeedback> importBackup() async {
    final result = await _filePort.pick();
    if (result.outcome == SnapshotPickOutcome.cancelled) {
      return const BackupFeedback(
        kind: BackupFeedbackKind.cancelled,
        message: '已取消還原',
      );
    }
    if (result.outcome == SnapshotPickOutcome.failed ||
        result.contents == null) {
      return const BackupFeedback(
        kind: BackupFeedbackKind.failed,
        message: '無法讀取選擇的備份檔案',
      );
    }
    final payload = ProgressBackupCodec.tryDecode(
      result.contents!,
      fallbackNow: _clock(),
    );
    if (payload == null) {
      return const BackupFeedback(
        kind: BackupFeedbackKind.failed,
        message: '備份檔格式不符或校驗碼無效，已保留目前進度',
      );
    }
    final progressSaved = await _progressRepo.saveProgress(payload.progress);
    final settingsSaved = await _settingsRepo.update(payload.settings);
    if (!progressSaved || !settingsSaved) {
      return const BackupFeedback(
        kind: BackupFeedbackKind.failed,
        message: '備份內容已載入，但寫入本機儲存未完全成功，請點重試或再匯入一次',
      );
    }
    return const BackupFeedback(
      kind: BackupFeedbackKind.success,
      message: '已成功還原進度與偏好設定',
    );
  }

  Future<void> resetAllProgress() async {
    await _progressRepo.resetAll(_clock());
  }

  void _onChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _progressRepo.removeListener(_onChanged);
    super.dispose();
  }
}
