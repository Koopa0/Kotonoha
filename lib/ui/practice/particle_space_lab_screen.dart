// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/services/speech_playback_scope.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/conjugation/furigana_parser.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/furigana_text.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _ParticleScene {
  const _ParticleScene({
    required this.id,
    required this.particle,
    required this.roleZh,
    required this.sceneTitleZh,
    required this.sentenceMarkup,
    required this.translationZh,
    required this.whyZh,
    required this.contrastWrong,
    required this.contrastNoteZh,
    required this.quizPromptZh,
  });

  final String id;
  final String particle;
  final String roleZh;
  final String sceneTitleZh;
  final String sentenceMarkup;
  final String translationZh;
  final String whyZh;
  final String contrastWrong;
  final String contrastNoteZh;
  final String quizPromptZh;
}

/// Interactive offline spatial particle studio comparing に・で・へ・と through
/// visual scenes, direct contrast notes, audio, and a blind recall mini-quiz.
class ParticleSpaceLabScreen extends StatefulWidget {
  const ParticleSpaceLabScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const ParticleSpaceLabScreen());

  @override
  State<ParticleSpaceLabScreen> createState() => _ParticleSpaceLabScreenState();
}

class _ParticleSpaceLabScreenState extends State<ParticleSpaceLabScreen> {
  static const List<_ParticleScene> _scenes = [
    _ParticleScene(
      id: 'action_de',
      particle: 'で',
      roleZh: '動作發生的舞台',
      sceneTitleZh: '在咖啡廳喝咖啡',
      sentenceMarkup: 'カフェで コーヒーを 飲[の]みます。',
      translationZh: '在咖啡廳喝咖啡。',
      whyZh: '「喝（飲みます）」是有動作的動詞，動作在哪裡進行，場所後面就用「で」。',
      contrastWrong: 'カフェに コーヒーを 飲みます。',
      contrastNoteZh: '常因中文都是「在」而誤用「に」；記住：有動作＝舞台「で」。',
      quizPromptZh: '在咖啡廳「喝」咖啡（動作場所）',
    ),
    _ParticleScene(
      id: 'exist_ni',
      particle: 'に',
      roleZh: '靜態存在的位置',
      sceneTitleZh: '貓咪在椅子上',
      sentenceMarkup: 'いすの 上[うえ]に ねこが います。',
      translationZh: '椅子上面有一隻貓。',
      whyZh: '「います／あります」只描述人或物體待在某處，沒有動作發生，存在位置固定用「に」。',
      contrastWrong: 'いすの 上で ねこが います。',
      contrastNoteZh: '「いる・ある・住む」這類靜態停留動詞都搭配「に」，不用「で」。',
      quizPromptZh: '貓咪待在椅子上（靜態存在）',
    ),
    _ParticleScene(
      id: 'move_he',
      particle: 'へ',
      roleZh: '移動的方向箭頭',
      sceneTitleZh: '往車站走去',
      sentenceMarkup: '駅[えき]へ 行[い]きます。',
      translationZh: '往車站去（去車站）。',
      whyZh: '「へ（唸作 e）」強調朝向某個方向移動；若想強調抵達的終點也常用「に」。',
      contrastWrong: '駅で 行きます。',
      contrastNoteZh: '「で」是動作場所或交通工具，不能標示「行く・来る・帰る」的方向或目的地。',
      quizPromptZh: '朝著車站的方向走去（移動方向）',
    ),
    _ParticleScene(
      id: 'tool_de',
      particle: 'で',
      roleZh: '工具與交通手段',
      sceneTitleZh: '用筷子吃拉麵',
      sentenceMarkup: 'はしで ラーメンを 食[た]べます。',
      translationZh: '用筷子吃拉麵。',
      whyZh: '「用什麼工具、搭什麼交通工具、用什麼語言」都屬於手段，一律用「で」。',
      contrastWrong: 'はしを ラーメンを 食べます。',
      contrastNoteZh: '「電車で 行きます」「日本語で 話します」同樣是手段「で」。',
      quizPromptZh: '「用」筷子吃拉麵（工具手段）',
    ),
    _ParticleScene(
      id: 'companion_to',
      particle: 'と',
      roleZh: '一起行動的夥伴',
      sceneTitleZh: '和朋友一起去',
      sentenceMarkup: '友達[ともだち]と デパートへ 行[い]きます。',
      translationZh: '和朋友一起去百貨公司。',
      whyZh: '表示「跟誰一起做某事」的同行對象使用「と」；一個人時說「一人で」不用「と」。',
      contrastWrong: '友達に デパートへ 行きます。',
      contrastNoteZh: '記住口訣：對象一起做＝「と」，單向朝向某人（如會う・あげる）才是「に」。',
      quizPromptZh: '「和」朋友一起去百貨公司（同行對象）',
    ),
  ];

  static const List<String> _quizChoices = ['で', 'に', 'へ', 'と'];

  late final SpeechPlaybackScope _speechScope;
  int _sceneIndex = 0;
  bool _quizMode = false;
  String? _selectedAnswer;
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

  Future<void> _speak(String markup) async {
    final speed = context.read<SettingsRepository>().settings.speechSpeed;
    await _speechScope.play(
      FuriganaParser.stripToWritten(markup),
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

  void _selectScene(int i) {
    HapticFeedback.selectionClick();
    setState(() {
      _sceneIndex = i;
      _selectedAnswer = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final speed = context.watch<SettingsRepository>().settings.speechSpeed;
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final scene = _scenes[_sceneIndex];
    final answered = _selectedAnswer != null;
    final correct = _selectedAnswer == scene.particle;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Focus(
        autofocus: true,
        child: WashiBackdrop(
          child: Scaffold(
            appBar: AppBar(
              title: const Text('に・で・へ・と 空間情境圖解'),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text(_quizMode ? '切換回圖解' : '遮住助詞測驗'),
                    selected: _quizMode,
                    onSelected: (v) => setState(() {
                      _quizMode = v;
                      _selectedAnswer = null;
                    }),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: EditorialColumn(
                maxWidth: isWide ? 820 : 600,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 32),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < _scenes.length; i++)
                          ChoiceChip(
                            label: Text(
                              _quizMode
                                  ? '情境 ${i + 1}'
                                  : '${_scenes[i].particle} · ${_scenes[i].sceneTitleZh}',
                            ),
                            selected: i == _sceneIndex,
                            onSelected: (_) => _selectScene(i),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      height: 196,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.hairline, width: 0.9),
                      ),
                      child: CustomPaint(
                        painter: _ParticleScenePainter(
                          sceneId: scene.id,
                          particleLabel: _quizMode && !answered
                              ? '？'
                              : scene.particle,
                          primary: scheme.primary,
                          onPrimary: scheme.onPrimary,
                          accent: palette.komorebi,
                          ink: scheme.onSurface,
                          muted: scheme.onSurfaceVariant,
                          hairline: palette.hairline,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_quizMode) ...[
                      Text(
                        scene.quizPromptZh,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          for (final choice in _quizChoices) ...[
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: FilledButton.tonal(
                                  onPressed: answered
                                      ? null
                                      : () {
                                          HapticFeedback.selectionClick();
                                          setState(
                                            () => _selectedAnswer = choice,
                                          );
                                        },
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 52),
                                    disabledBackgroundColor: answered
                                        ? (choice == scene.particle
                                              ? palette.successSoft
                                              : (choice == _selectedAnswer
                                                    ? palette.errorSoft
                                                    : null))
                                        : null,
                                    disabledForegroundColor: answered
                                        ? (choice == scene.particle
                                              ? palette.successTone
                                              : (choice == _selectedAnswer
                                                    ? palette.errorTone
                                                    : null))
                                        : null,
                                  ),
                                  child: Text(
                                    choice,
                                    style: KotonohaTheme.jpTextStyle(
                                      context,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (answered) ...[
                        const SizedBox(height: 16),
                        Text(
                          correct
                              ? '答對了！這個場景用「${scene.particle}」（${scene.roleZh}）。'
                              : '這裡應該用「${scene.particle}」（${scene.roleZh}）。',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: correct
                                ? palette.successTone
                                : palette.errorTone,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: () => _selectScene(
                              (_sceneIndex + 1) % _scenes.length,
                            ),
                            child: const Text('下一個情境 →'),
                          ),
                        ),
                      ],
                    ],
                    if (!_quizMode || answered) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${scene.particle} · ${scene.roleZh}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SpeakPillButton(
                            onPlay: () =>
                                unawaited(_speak(scene.sentenceMarkup)),
                            speed: speed,
                            onToggleSpeed: () => unawaited(_toggleSpeed()),
                            isPlaying: _isSpeaking,
                            label: '聽例句',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SelectionArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FuriganaText(
                              scene.sentenceMarkup,
                              fontSize: isWide ? 28 : 24,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              scene.translationZh,
                              style: TextStyle(
                                fontSize: 14.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        scene.whyZh,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.65,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.warningSoft.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '常見誤用對照',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: palette.warningTone,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '✕ ${scene.contrastWrong}',
                              style: TextStyle(
                                fontSize: 14,
                                color: palette.errorTone,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              scene.contrastNoteZh,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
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
}

class _ParticleScenePainter extends CustomPainter {
  const _ParticleScenePainter({
    required this.sceneId,
    required this.particleLabel,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.ink,
    required this.muted,
    required this.hairline,
  });

  final String sceneId;
  final String particleLabel;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color ink;
  final Color muted;
  final Color hairline;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final stroke = Paint()
      ..color = ink.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accentFill = Paint()..color = primary.withValues(alpha: 0.14);
    final accentStroke = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    switch (sceneId) {
      case 'action_de':
        // Stage boundary box + active pulse rings around a coffee cup
        final stage = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: 210, height: 118),
          const Radius.circular(18),
        );
        canvas.drawRRect(stage, accentFill);
        canvas.drawRRect(stage, accentStroke);
        // Cup body
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx - 24, cy + 8),
              width: 34,
              height: 30,
            ),
            const Radius.circular(6),
          ),
          stroke,
        );
        // Steam waves
        for (final dx in [-30.0, -18.0]) {
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(cx + dx, cy - 18),
              width: 10,
              height: 14,
            ),
            -math.pi / 2,
            math.pi,
            false,
            accentStroke,
          );
        }
      case 'exist_ni':
        // Ground / chair surface + calm resting pin dot
        canvas.drawLine(
          Offset(cx - 88, cy + 28),
          Offset(cx + 88, cy + 28),
          stroke,
        );
        canvas.drawCircle(Offset(cx - 26, cy + 4), 22, accentFill);
        canvas.drawCircle(
          Offset(cx - 26, cy + 4),
          12,
          Paint()..color = primary,
        );
      case 'move_he':
        // Starting point -> curved arrow pointing right toward destination gate
        canvas.drawCircle(Offset(cx - 84, cy), 10, stroke);
        canvas.drawLine(Offset(cx - 64, cy), Offset(cx + 42, cy), accentStroke);
        canvas.drawLine(
          Offset(cx + 30, cy - 11),
          Offset(cx + 44, cy),
          accentStroke,
        );
        canvas.drawLine(
          Offset(cx + 30, cy + 11),
          Offset(cx + 44, cy),
          accentStroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx + 76, cy), width: 42, height: 48),
            const Radius.circular(8),
          ),
          stroke,
        );
      case 'tool_de':
        // Two angled chopsticks touching a bowl
        canvas.drawLine(
          Offset(cx - 72, cy - 34),
          Offset(cx + 2, cy + 4),
          accentStroke,
        );
        canvas.drawLine(
          Offset(cx - 66, cy - 44),
          Offset(cx + 8, cy - 4),
          accentStroke,
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx - 10, cy + 16),
            width: 72,
            height: 48,
          ),
          0,
          math.pi,
          true,
          stroke,
        );
      case 'companion_to':
        // Two paired figures connected by a gentle arc
        for (final dx in [-54.0, 2.0]) {
          canvas.drawCircle(Offset(cx + dx, cy - 18), 11, stroke);
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(cx + dx, cy + 20),
              width: 34,
              height: 34,
            ),
            math.pi,
            math.pi,
            false,
            stroke,
          );
        }
        canvas.drawLine(
          Offset(cx - 38, cy + 2),
          Offset(cx - 14, cy + 2),
          accentStroke,
        );
    }

    // Floating particle medallion on the right side of the canvas
    final badgeCenter = Offset(cx + 76, cy - 42);
    canvas.drawCircle(badgeCenter, 22, Paint()..color = primary);
    final tp = TextPainter(
      text: TextSpan(
        text: particleLabel,
        style: TextStyle(
          color: onPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(badgeCenter.dx - tp.width / 2, badgeCenter.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(_ParticleScenePainter old) =>
      old.sceneId != sceneId ||
      old.particleLabel != particleLabel ||
      old.primary != primary ||
      old.onPrimary != onPrimary ||
      old.accent != accent ||
      old.ink != ink ||
      old.muted != muted ||
      old.hairline != hairline;
}
