// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/snapshot_file_port.dart';
import 'package:kotonoha/data/services/speech_playback_scope.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/ui/mastery/mastery_viewmodel.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/adaptive_modal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Global Settings & local JSON backup/restore sheet (decoupled from Progress).
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, this.masteryVm});

  final MasteryViewModel? masteryVm;

  static Future<void> show(
    BuildContext context, {
    MasteryViewModel? masteryVm,
  }) {
    return showAdaptiveModal<void>(
      context: context,
      maxWidth: 580,
      maxHeight: 760,
      builder: (_) => SettingsSheet(masteryVm: masteryVm),
    );
  }

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  MasteryViewModel? _ownedVm;
  late final SpeechPlaybackScope _speechScope;
  bool _testingSpeech = false;

  @override
  void initState() {
    super.initState();
    _speechScope = SpeechPlaybackScope(context.read<SpeechService>());
  }

  MasteryViewModel get _vm {
    if (widget.masteryVm != null) return widget.masteryVm!;
    return _ownedVm ??= MasteryViewModel(
      curriculum: context.read<CurriculumRepository>(),
      progress: context.read<StudyProgressRepository>(),
      settings: context.read<SettingsRepository>(),
      files: context.read<SnapshotFilePort>(),
    );
  }

  @override
  void dispose() {
    unawaited(_speechScope.dispose());
    _ownedVm?.dispose();
    super.dispose();
  }

  Future<void> _handleExport(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await _vm.exportBackup();
    messenger.showSnackBar(SnackBar(content: Text(result.message)));
  }

  Future<void> _handleImport(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await _vm.importBackup();
    messenger.showSnackBar(SnackBar(content: Text(result.message)));
  }

  Future<void> _testSpeech(BuildContext context) async {
    final speed = context.read<SettingsRepository>().settings.speechSpeed;
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await _speechScope.play(
      'ちょっと待ってください。',
      rate: speed.ttsRate,
      onStateChanged: (speaking, _) {
        if (mounted) {
          setState(() => _testingSpeech = speaking);
        }
      },
    );
    if (!mounted || outcome == null) return;
    if (outcome != SpeechPlaybackResult.played) {
      messenger.showSnackBar(
        const SnackBar(content: Text('目前裝置暫時無法播放日語語音，可開啟安靜模式專心文字練習')),
      );
    }
  }

  Future<void> _focusUnitOnly(
    BuildContext context, {
    required String label,
    required int targetOrder,
  }) async {
    final curriculum = context.read<CurriculumRepository>();
    final progressRepo = context.read<StudyProgressRepository>();
    final target = curriculum.units
        .where((u) => u.order == targetOrder)
        .firstOrNull;
    if (target == null) return;
    await progressRepo.setUnitStatus(
      target.id,
      UnitStatus.studying,
      DateTime.now(),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已將首頁起點切到 $label（其他課別狀態維持不變）')));
    }
  }

  Future<void> _confirmJumpStart(
    BuildContext context, {
    required String label,
    required int targetOrder,
  }) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('切換起點到 $label'),
        content: Text(
          '你希望只把首頁目前焦點切到 $label，還是同時將 $label 之前的課別批次標記為「已學完」？（既有文法熟練度都會保留）',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop('focus_only'),
            child: const Text('僅設為目前課別'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop('mark_prior'),
            child: const Text('前面皆標為已學完'),
          ),
        ],
      ),
    );
    if (!context.mounted || choice == null) return;
    if (choice == 'focus_only') {
      await _focusUnitOnly(context, label: label, targetOrder: targetOrder);
    } else if (choice == 'mark_prior') {
      await _vm.jumpStartToUnitOrder(targetOrder);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已將 $label 之前標為已學完，並從 $label 開始')),
        );
      }
    }
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('重設所有學習進度？'),
        content: const Text('這會清除文法熟練度、錯題本與已學標記並回到 L01 起點。建議先匯出備份檔。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('確認重設'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _vm.resetAllProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('已重設學習進度')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final settingsRepo = context.watch<SettingsRepository>();
    final s = settingsRepo.settings;

    return AdaptiveSheetContainer(
      snapSizes: const [0.65, 0.82, 0.92],
      builder: (context, scrollController) {
        return ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Builder(
              builder: (sheetCtx) => SafeArea(
                top: false,
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 28),
                  children: [
                    Text(
                      '偏好設定與備份',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 1. 學習偏好
                    const _SectionGroupHeader('學習偏好'),
                    const SizedBox(height: 10),
                    const _Label('每日輕量目標'),
                    const SizedBox(height: 8),
                    SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 3, label: Text('3 題')),
                        ButtonSegment(value: 5, label: Text('5 題')),
                        ButtonSegment(value: 10, label: Text('10 題')),
                      ],
                      selected: {s.dailyGoal},
                      onSelectionChanged: (sel) => unawaited(
                        settingsRepo.update(s.copyWith(dailyGoal: sel.first)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const _Label('練習時振假名'),
                    const SizedBox(height: 8),
                    SegmentedButton<FuriganaPreference>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: FuriganaPreference.always,
                          label: Text('全程顯示'),
                        ),
                        ButtonSegment(
                          value: FuriganaPreference.hiddenInDrill,
                          label: Text('點漢字才看'),
                        ),
                        ButtonSegment(
                          value: FuriganaPreference.off,
                          label: Text('關閉'),
                        ),
                      ],
                      selected: {s.furigana},
                      onSelectionChanged: (sel) => unawaited(
                        settingsRepo.update(s.copyWith(furigana: sel.first)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('活用題預設使用日文鍵盤手打'),
                      subtitle: const Text('支援日文輸入法與羅馬拼音轉換（作答中仍可隨時切換）'),
                      value: s.preferTypingForConjugation,
                      onChanged: (v) => unawaited(
                        settingsRepo.update(
                          s.copyWith(preferTypingForConjugation: v),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _Label('已有日文基礎？快速切換起始課別'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          label: const Text('從 J2 (L06) 開始'),
                          onPressed: () => unawaited(
                            _confirmJumpStart(
                              context,
                              label: 'J2 (L06)',
                              targetOrder: 6,
                            ),
                          ),
                        ),
                        ActionChip(
                          label: const Text('從 J3 (L11) 開始'),
                          onPressed: () => unawaited(
                            _confirmJumpStart(
                              context,
                              label: 'J3 (L11)',
                              targetOrder: 11,
                            ),
                          ),
                        ),
                        ActionChip(
                          label: const Text('從 J4 (L21) 開始'),
                          onPressed: () => unawaited(
                            _confirmJumpStart(
                              context,
                              label: 'J4 (L21)',
                              targetOrder: 21,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Divider(height: 30),

                    // 2. 聲音與朗讀
                    const _SectionGroupHeader('聲音與朗讀'),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('安靜模式（捷運友善）'),
                      subtitle: const Text('關閉語音播放並自動略過聽力題，隨時可於頁首切換'),
                      value: s.quietMode,
                      onChanged: (v) => unawaited(
                        settingsRepo.update(s.copyWith(quietMode: v)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Expanded(child: _Label('日語語音速度（TTS）')),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: _testingSpeech
                              ? null
                              : () => unawaited(_testSpeech(sheetCtx)),
                          icon: Icon(
                            _testingSpeech
                                ? Icons.graphic_eq_rounded
                                : Icons.volume_up_rounded,
                            size: 16,
                          ),
                          label: Text(_testingSpeech ? '試聽中…' : '試聽一句'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<SpeechSpeed>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: SpeechSpeed.normal,
                          label: Text('1.0x 常速'),
                        ),
                        ButtonSegment(
                          value: SpeechSpeed.slow,
                          label: Text('慢速'),
                        ),
                      ],
                      selected: {s.speechSpeed},
                      onSelectionChanged: (sel) => unawaited(
                        settingsRepo.update(s.copyWith(speechSpeed: sel.first)),
                      ),
                    ),

                    const Divider(height: 30),

                    // 3. 外觀與色盤
                    const _SectionGroupHeader('外觀與色盤'),
                    const SizedBox(height: 10),
                    const _Label('明暗模式'),
                    const SizedBox(height: 8),
                    SegmentedButton<AppThemePreference>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: AppThemePreference.system,
                          label: Text('跟隨系統'),
                        ),
                        ButtonSegment(
                          value: AppThemePreference.light,
                          label: Text('淺色'),
                        ),
                        ButtonSegment(
                          value: AppThemePreference.dark,
                          label: Text('深色'),
                        ),
                      ],
                      selected: {s.theme},
                      onSelectionChanged: (sel) => unawaited(
                        settingsRepo.update(s.copyWith(theme: sel.first)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const _Label('色盤主題'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final preset in PalettePreset.values) ...[
                          Expanded(
                            child: _PaletteTile(
                              preset: preset,
                              selected: s.palette == preset,
                              onTap: () => unawaited(
                                settingsRepo.update(
                                  s.copyWith(palette: preset),
                                ),
                              ),
                            ),
                          ),
                          if (preset != PalettePreset.values.last)
                            const SizedBox(width: 8),
                        ],
                      ],
                    ),

                    const Divider(height: 30),

                    // 4. 本機資料與備份
                    const _SectionGroupHeader('資料管理與備份'),
                    const SizedBox(height: 6),
                    Text(
                      kIsWeb
                          ? '學習進度與偏好設定儲存在目前瀏覽器本機（不經雲端）。跨裝置同步或清除瀏覽器資料前，請先匯出 JSON 備份。'
                          : '100% 離線儲存於本機裝置，無帳號與雲端追蹤。支援單檔 JSON 匯出與 SHA-256 校驗還原。',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => unawaited(_handleExport(context)),
                            icon: const Icon(
                              Icons.upload_file_rounded,
                              size: 18,
                            ),
                            label: const Text('匯出備份'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => unawaited(_handleImport(context)),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text('還原備份'),
                          ),
                        ),
                      ],
                    ),

                    const Divider(height: 30),

                    // 5. 快捷鍵參考與危險操作
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.hairline, width: 0.8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '桌面鍵盤快捷鍵',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '⌘K / Ctrl+K 全域搜尋與反查  ·  ⌘, / Ctrl+, 設定\n'
                            'macOS 分頁切換：⌘1–⌘4\n'
                            '學習卡：← → 翻頁 · Space 朗讀 · Esc 返回\n'
                            '操練：1–4 選答 · Enter / Space 繼續 · R 重聽 · Esc 離開',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => unawaited(_confirmReset(sheetCtx)),
                        child: Text(
                          '重設所有進度',
                          style: TextStyle(color: scheme.error),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionGroupHeader extends StatelessWidget {
  const _SectionGroupHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.0,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

class _PaletteTile extends StatelessWidget {
  const _PaletteTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final PalettePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final preview = KotonohaPalette.forPreset(preset, brightness: brightness);

    return Material(
      color: selected ? scheme.primaryContainer : scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? scheme.primary : preview.hairline,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: preview.swatchPreview,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: preview.paper,
                      shape: BoxShape.circle,
                      border: Border.all(color: preview.hairline),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                preset.labelZh,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
