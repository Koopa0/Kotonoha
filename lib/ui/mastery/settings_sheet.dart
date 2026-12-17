// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/ui/mastery/mastery_viewmodel.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Settings & local JSON backup/restore modal sheet.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({required this.masteryVm, super.key});

  final MasteryViewModel masteryVm;

  static Future<void> show(
    BuildContext context, {
    required MasteryViewModel masteryVm,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SettingsSheet(masteryVm: masteryVm),
    );
  }

  Future<void> _handleExport(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await masteryVm.exportBackup();
    messenger.showSnackBar(SnackBar(content: Text(result.message)));
  }

  Future<void> _handleImport(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await masteryVm.importBackup();
    messenger.showSnackBar(SnackBar(content: Text(result.message)));
  }

  Future<void> _confirmJumpStart(
    BuildContext context, {
    required String label,
    required int targetOrder,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('切換起點到 $label？'),
        content: Text(
          '會將 $label 之前的課別標記為「已學完」，並將首頁起點切到 $label（原有的文法熟練度紀錄會完整保留）。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('套用起點'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await masteryVm.jumpStartToUnitOrder(targetOrder);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('已切換首頁起點至 $label')));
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
      await masteryVm.resetAllProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('已重設學習進度')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final settingsRepo = context.watch<SettingsRepository>();
    final s = settingsRepo.settings;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.92,
      minChildSize: 0.5,
      snap: true,
      snapSizes: const [0.62, 0.78, 0.92],
      builder: (context, scrollController) {
        return SafeArea(
          top: false,
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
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
                          settingsRepo.update(s.copyWith(palette: preset)),
                        ),
                      ),
                    ),
                    if (preset != PalettePreset.values.last)
                      const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 18),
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
              const SizedBox(height: 18),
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
              const SizedBox(height: 18),
              const _Label('日語語音速度（TTS）'),
              const SizedBox(height: 8),
              SegmentedButton<SpeechSpeed>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: SpeechSpeed.normal,
                    label: Text('1.0x 常速'),
                  ),
                  ButtonSegment(
                    value: SpeechSpeed.slow,
                    label: Text('0.75x 慢速'),
                  ),
                ],
                selected: {s.speechSpeed},
                onSelectionChanged: (sel) => unawaited(
                  settingsRepo.update(s.copyWith(speechSpeed: sel.first)),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('安靜模式（捷運友善）'),
                subtitle: const Text('關閉語音播放並自動略過聽力題，隨時可於題目右上角切換'),
                value: s.quietMode,
                onChanged: (v) =>
                    unawaited(settingsRepo.update(s.copyWith(quietMode: v))),
              ),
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
              const SizedBox(height: 12),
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
              const Divider(height: 28),
              const _Label('已有日文基礎？快速設定起始課別'),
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
              const Divider(height: 28),
              const _Label('本機進度備份（單檔 JSON + SHA-256 校驗）'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => unawaited(_handleExport(context)),
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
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
              const SizedBox(height: 14),
              TextButton(
                onPressed: () => unawaited(_confirmReset(context)),
                child: Text('重設所有進度', style: TextStyle(color: scheme.error)),
              ),
            ],
          ),
        );
      },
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
