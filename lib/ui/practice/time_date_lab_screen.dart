// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/services/speech_playback_scope.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Interactive offline L04/L05 sound-change lab for Japanese clock hours,
/// minutes (`ふん` vs `ぷん`), and irregular calendar days (`ついたち`～`とおか`,
/// `じゅうよっか`, `はつか`, `にじゅうよっか`).
class TimeDateLabScreen extends StatefulWidget {
  const TimeDateLabScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const TimeDateLabScreen());

  @override
  State<TimeDateLabScreen> createState() => _TimeDateLabScreenState();
}

class _TimeDateLabScreenState extends State<TimeDateLabScreen> {
  static const Map<int, (String reading, bool irregular, String? note)> _hours =
      {
        1: ('いちじ', false, null),
        2: ('にじ', false, null),
        3: ('さんじ', false, null),
        4: ('よじ', true, '必考特例！不唸 よんじ，也不是 しじ'),
        5: ('ごじ', false, null),
        6: ('ろくじ', false, null),
        7: ('しちじ', true, '標準唸作 しちじ（口語有時也聽得到 ななじ）'),
        8: ('はちじ', false, null),
        9: ('くじ', true, '必考特例！不唸 きゅうじ'),
        10: ('じゅうじ', false, null),
        11: ('じゅういちじ', false, null),
        12: ('じゅうにじ', false, null),
      };

  static const List<(int min, String reading, bool isPun)> _minutes = [
    (0, 'ちょうど', false),
    (1, 'いっぷん', true),
    (2, 'にふん', false),
    (3, 'さんぷん', true),
    (4, 'よんぷん', true),
    (5, 'ごふん', false),
    (6, 'ろっぷん', true),
    (7, 'ななふん', false),
    (8, 'はっぷん', true),
    (9, 'きゅうふん', false),
    (10, 'じゅっぷん', true),
    (15, 'じゅうごふん', false),
    (30, 'はん（さんじゅっぷん）', true),
  ];

  static const Map<int, (String reading, String? tip)> _irregularDays = {
    1: ('ついたち', '完全不規則：不是 いちにち（いちにち是一整天）'),
    2: ('ふつか', '和語讀法'),
    3: ('みっか', '促音 っか'),
    4: ('よっか', '常和 8日 ようか 混淆！短促音 よっか ＝ 4 號'),
    5: ('いつか', '和語讀法'),
    6: ('むいか', '和語讀法'),
    7: ('なのか', '和語讀法'),
    8: ('ようか', '常和 4日 よっか 混淆！長音 ようか ＝ 8 號'),
    9: ('ここのか', '和語讀法'),
    10: ('とおか', '和語讀法'),
    14: ('じゅうよっか', '14 號沿用 よっか'),
    20: ('はつか', '20 號專用特殊讀法，不唸 にじゅうにち'),
    24: ('にじゅうよっか', '24 號同樣沿用 よっか'),
  };

  late final SpeechPlaybackScope _speechScope;
  bool _showCalendar = false;
  int _selectedHour = 4;
  int _selectedMinute = 10;
  int _selectedDay = 4;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _speechScope = SpeechPlaybackScope(context.read<SpeechService>());
  }

  @override
  void dispose() {
    unawaited(_speechScope.dispose());
    super.dispose();
  }

  String _dayReading(int day) {
    final special = _irregularDays[day];
    if (special != null) return special.$1;
    return switch (day) {
      11 => 'じゅういちにち',
      12 => 'じゅうににち',
      13 => 'じゅうさんにち',
      15 => 'じゅうごにち',
      16 => 'じゅうろくにち',
      17 => 'じゅうしちにち',
      18 => 'じゅうはちにち',
      19 => 'じゅうくにち',
      21 => 'にじゅういちにち',
      22 => 'にじゅうににち',
      23 => 'にじゅうさんにち',
      25 => 'にじゅうごにち',
      26 => 'にじゅうろくにち',
      27 => 'にじゅうしちにち',
      28 => 'にじゅうはちにち',
      29 => 'にじゅうくにち',
      30 => 'さんじゅうにち',
      31 => 'さんじゅういちにち',
      _ => '$day にち',
    };
  }

  Future<void> _speak(String text) async {
    final speed = context.read<SettingsRepository>().settings.speechSpeed;
    await _speechScope.play(
      text,
      rate: speed.ttsRate,
      onStateChanged: (speaking, _) {
        if (mounted) setState(() => _isSpeaking = speaking);
      },
    );
  }

  Future<void> _toggleSpeed() async {
    final repo = context.read<SettingsRepository>();
    final next = repo.settings.speechSpeed == SpeechSpeed.normal
        ? SpeechSpeed.slow
        : SpeechSpeed.normal;
    await repo.update(repo.settings.copyWith(speechSpeed: next));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final speed = context.watch<SettingsRepository>().settings.speechSpeed;
    final isWide = MediaQuery.sizeOf(context).width >= 840;

    final hourInfo = _hours[_selectedHour]!;
    final minTuple = _minutes.firstWhere((m) => m.$1 == _selectedMinute);
    final timeWritten = _selectedMinute == 0
        ? '$_selectedHour時'
        : '$_selectedHour時$_selectedMinute分';
    final timeReading = _selectedMinute == 0
        ? hourInfo.$1
        : '${hourInfo.$1} ${minTuple.$2}';
    final timeTts = _selectedMinute == 0
        ? hourInfo.$1
        : _selectedMinute == 30
        ? '${hourInfo.$1}はん'
        : '${hourInfo.$1}${minTuple.$2}';

    final daySpecial = _irregularDays[_selectedDay];
    final dayReading = _dayReading(_selectedDay);

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Focus(
        autofocus: true,
        child: WashiBackdrop(
          child: Scaffold(
            appBar: AppBar(title: const Text('時鐘與月曆音變互動盤')),
            body: SafeArea(
              child: EditorialColumn(
                maxWidth: isWide ? 820 : 600,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 32),
                  children: [
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('L04 · 時鐘與分鐘音變'),
                        ),
                        ButtonSegment(value: true, label: Text('L05 · 月曆特殊日期')),
                      ],
                      selected: {_showCalendar},
                      onSelectionChanged: (s) {
                        HapticFeedback.selectionClick();
                        setState(() => _showCalendar = s.first);
                      },
                    ),
                    const SizedBox(height: 18),
                    if (!_showCalendar) ...[
                      // Clock readout card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: palette.hairline,
                            width: 0.9,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: SelectionArea(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          timeWritten,
                                          style: KotonohaTheme.jpTextStyle(
                                            context,
                                            fontSize: 30,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          timeReading,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: hourInfo.$2 || minTuple.$3
                                                ? palette.inflectionAccent
                                                : scheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SpeakPillButton(
                                  onPlay: () => unawaited(_speak(timeTts)),
                                  speed: speed,
                                  onToggleSpeed: () =>
                                      unawaited(_toggleSpeed()),
                                  isPlaying: _isSpeaking,
                                  label: '聽讀音',
                                ),
                              ],
                            ),
                            if (hourInfo.$3 != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                '⚠ ${hourInfo.$3}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.warningTone,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Interactive clock dial
                      Center(
                        child: SizedBox(
                          width: 248,
                          height: 248,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: const Size(248, 248),
                                painter: _ClockDialPainter(
                                  hour: _selectedHour,
                                  minute: _selectedMinute,
                                  primary: scheme.primary,
                                  accent: palette.komorebi,
                                  hairline: palette.hairline,
                                  surface: scheme.surfaceContainerLow,
                                ),
                              ),
                              for (var h = 1; h <= 12; h++)
                                _buildHourButton(
                                  h,
                                  scheme: scheme,
                                  palette: palette,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '點選分鐘（暖色標記為「ぷん」促音變化：1・3・4・6・8・10）',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final m in _minutes)
                            ChoiceChip(
                              label: Text(
                                m.$1 == 0
                                    ? '整點'
                                    : '${m.$1}分 · ${m.$2.split('（').first}',
                              ),
                              selected: _selectedMinute == m.$1,
                              side: m.$3
                                  ? BorderSide(
                                      color: palette.komorebi.withValues(
                                        alpha: 0.7,
                                      ),
                                    )
                                  : null,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedMinute = m.$1);
                                final spoken = m.$1 == 0
                                    ? hourInfo.$1
                                    : m.$1 == 30
                                    ? '${hourInfo.$1}はん'
                                    : '${hourInfo.$1}${m.$2}';
                                unawaited(_speak(spoken));
                              },
                            ),
                        ],
                      ),
                    ] else ...[
                      // Calendar readout card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: palette.hairline,
                            width: 0.9,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: SelectionArea(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$_selectedDay日',
                                          style: KotonohaTheme.jpTextStyle(
                                            context,
                                            fontSize: 30,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          dayReading,
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w600,
                                            color: daySpecial != null
                                                ? palette.inflectionAccent
                                                : scheme.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SpeakPillButton(
                                  onPlay: () => unawaited(_speak(dayReading)),
                                  speed: speed,
                                  onToggleSpeed: () =>
                                      unawaited(_toggleSpeed()),
                                  isPlaying: _isSpeaking,
                                  label: '聽讀音',
                                ),
                              ],
                            ),
                            if (daySpecial?.$2 case final tip?) ...[
                              const SizedBox(height: 10),
                              Text(
                                '⚠ $tip',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.warningTone,
                                ),
                              ),
                            ] else ...[
                              const SizedBox(height: 8),
                              Text(
                                '規則讀法：數字＋にち',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '點選日期聽讀音（框線高亮為 13 個不規則特殊讀法）',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isWide ? 7 : 6,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          mainAxisExtent: 54,
                        ),
                        itemCount: 31,
                        itemBuilder: (context, index) {
                          final day = index + 1;
                          final special = _irregularDays.containsKey(day);
                          final selected = day == _selectedDay;
                          return Material(
                            color: selected
                                ? scheme.primaryContainer
                                : (special
                                      ? palette.warningSoft.withValues(
                                          alpha: 0.55,
                                        )
                                      : scheme.surfaceContainer),
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedDay = day);
                                unawaited(_speak(_dayReading(day)));
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? scheme.primary
                                        : (special
                                              ? palette.komorebi
                                              : palette.hairline),
                                    width: selected ? 1.6 : 0.9,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '$day',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? scheme.onPrimaryContainer
                                            : scheme.onSurface,
                                      ),
                                    ),
                                    if (special)
                                      Text(
                                        '特',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: palette.warningTone,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHourButton(
    int hour, {
    required ColorScheme scheme,
    required KotonohaPalette palette,
  }) {
    final angle = (hour * 30 - 90) * math.pi / 180;
    const radius = 94.0;
    final dx = math.cos(angle) * radius;
    final dy = math.sin(angle) * radius;
    final irregular = _hours[hour]!.$2;
    final selected = hour == _selectedHour;

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Material(
        color: selected
            ? scheme.primary
            : (irregular
                  ? palette.warningSoft
                  : scheme.surfaceContainerHighest),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _selectedHour = hour);
            unawaited(_speak(_hours[hour]!.$1));
          },
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(
              child: Text(
                '$hour',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? scheme.onPrimary
                      : (irregular ? palette.warningTone : scheme.onSurface),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClockDialPainter extends CustomPainter {
  const _ClockDialPainter({
    required this.hour,
    required this.minute,
    required this.primary,
    required this.accent,
    required this.hairline,
    required this.surface,
  });

  final int hour;
  final int minute;
  final Color primary;
  final Color accent;
  final Color hairline;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;
    canvas.drawCircle(center, r, Paint()..color = surface);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = hairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final hourAngle = ((hour % 12) * 30 + minute * 0.5 - 90) * math.pi / 180;
    final minAngle = (minute * 6 - 90) * math.pi / 180;

    canvas.drawLine(
      center,
      center + Offset(math.cos(hourAngle) * 52, math.sin(hourAngle) * 52),
      Paint()
        ..color = primary
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      center,
      center + Offset(math.cos(minAngle) * 70, math.sin(minAngle) * 70),
      Paint()
        ..color = accent
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 5, Paint()..color = primary);
  }

  @override
  bool shouldRepaint(_ClockDialPainter old) =>
      old.hour != hour ||
      old.minute != minute ||
      old.primary != primary ||
      old.accent != accent ||
      old.hairline != hairline ||
      old.surface != surface;
}
