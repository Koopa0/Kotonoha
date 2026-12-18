// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/speech_playback_scope.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/ui/course/course_viewmodel.dart';
import 'package:kotonoha/ui/learn/interactive_conjugation_lab.dart';
import 'package:kotonoha/ui/learn/lesson_learn_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/adaptive_modal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Global offline `⌘K` / `Ctrl+K` Command Palette searching all 29 units,
/// 127 grammar points, 149 lexicon entries, and reverse-deconjugated forms.
class CommandPaletteDialog extends StatefulWidget {
  const CommandPaletteDialog({
    required this.onSelectUnit,
    this.hostContext,
    super.key,
  });

  final ValueChanged<LessonUnit> onSelectUnit;
  final BuildContext? hostContext;

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<LessonUnit> onSelectUnit,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '關閉搜尋',
      barrierColor: Colors.black45,
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 190),
      pageBuilder: (_, _, _) => CommandPaletteDialog(
        onSelectUnit: onSelectUnit,
        hostContext: context,
      ),
      transitionBuilder: (_, animation, _, child) {
        if (reduceMotion) return child;
        final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: curved.drive(
              Tween<Offset>(begin: const Offset(0, -0.03), end: Offset.zero),
            ),
            child: ScaleTransition(
              scale: curved.drive(Tween<double>(begin: 0.985, end: 1)),
              child: child,
            ),
          ),
        );
      },
    );
  }

  @override
  State<CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<CommandPaletteDialog> {
  static const List<String> _quickQueries = [
    '急いで',
    '食べなかった',
    '待たされました',
    'て形',
    'ない形',
    'L14',
    'は',
    '敬語',
  ];

  late final CourseViewModel _searchVm;
  final TextEditingController _controller = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final List<GlobalKey> _itemKeys = List<GlobalKey>.generate(
    CourseViewModel.maxSearchResults,
    (_) => GlobalKey(),
    growable: false,
  );
  String _lastText = '';
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _searchVm = CourseViewModel(
      curriculum: context.read<CurriculumRepository>(),
      progress: context.read<StudyProgressRepository>(),
      settings: context.read<SettingsRepository>(),
    );
    _controller.addListener(_onQueryChanged);
  }

  void _onQueryChanged() {
    final nextText = _controller.text;
    if (nextText == _lastText) return;
    _lastText = nextText;
    setState(() => _selectedIndex = 0);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onQueryChanged);
    _controller.dispose();
    _inputFocus.dispose();
    _scrollController.dispose();
    _searchVm.dispose();
    super.dispose();
  }

  void _openHit(CourseSearchHit hit) {
    final nav = Navigator.of(context);
    final host = widget.hostContext;
    switch (hit) {
      case UnitSearchHit(:final unit):
        nav.pop();
        widget.onSelectUnit(unit);
      case GrammarSearchHit(:final unit, :final point):
        nav.pop();
        unawaited(
          nav.push(
            LessonLearnScreen.route(unit, initialGrammarPointId: point.id),
          ),
        );
      case LexiconSearchHit(:final entry):
        nav.pop();
        final target = (host != null && host.mounted) ? host : nav.context;
        if (target.mounted) {
          unawaited(QuickConjugationDialog.show(target, entry: entry));
        }
      case ReverseLexiconSearchHit(:final match):
        nav.pop();
        final target = (host != null && host.mounted) ? host : nav.context;
        if (target.mounted) {
          unawaited(
            QuickConjugationDialog.show(
              target,
              entry: match.entry,
              initialForm: match.form,
            ),
          );
        }
    }
  }

  void _ensureSelectedVisible(int index, {required bool movingUp}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || index < 0 || index >= _itemKeys.length) return;
      final ctx = _itemKeys[index].currentContext;
      if (ctx != null) {
        final reduceMotion = MediaQuery.disableAnimationsOf(ctx);
        unawaited(
          Scrollable.ensureVisible(
            ctx,
            alignmentPolicy: movingUp
                ? ScrollPositionAlignmentPolicy.keepVisibleAtStart
                : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 120),
          ),
        );
      }
    });
  }

  KeyEventResult _handleKey(KeyEvent event, List<CourseSearchHit> hits) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    if (hits.isEmpty) return KeyEventResult.ignored;
    // Never intercept Enter/arrows while a Japanese IME composition is active.
    if (_controller.value.isComposingRangeValid) {
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      final next = (_selectedIndex + 1) % hits.length;
      setState(() => _selectedIndex = next);
      _ensureSelectedVisible(next, movingUp: false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      final next = (_selectedIndex - 1 + hits.length) % hits.length;
      setState(() => _selectedIndex = next);
      _ensureSelectedVisible(next, movingUp: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _openHit(hits[_selectedIndex.clamp(0, hits.length - 1)]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final query = _controller.text.trim();
    final hits = query.isEmpty
        ? const <CourseSearchHit>[]
        : _searchVm.search(query);

    return Dialog(
      backgroundColor: palette.paper,
      elevation: 8,
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.fromLTRB(24, 68, 24, 32),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: palette.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 540),
        child: Focus(
          onKeyEvent: (_, event) => _handleKey(event, hits),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Semantics(
                        label: '搜尋課別、文法、動詞原形或變形',
                        child: TextField(
                          controller: _controller,
                          focusNode: _inputFocus,
                          autofocus: true,
                          decoration: InputDecoration(
                            hintText: '搜尋課別、文法、動詞原形或變形（如 急いで、待たされました）',
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                    ),
                    if (query.isNotEmpty)
                      IconButton(
                        tooltip: '清除',
                        onPressed: _controller.clear,
                        icon: const Icon(Icons.clear_rounded, size: 18),
                      ),
                    IconButton(
                      tooltip: '關閉（Esc）',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
              Divider(color: palette.hairline, height: 1),
              Flexible(
                child: query.isEmpty
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '快速查詢與動詞變形反查',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final q in _quickQueries)
                                  ActionChip(
                                    label: Text(q),
                                    onPressed: () {
                                      _controller.text = q;
                                      _controller.selection =
                                          TextSelection.collapsed(
                                            offset: q.length,
                                          );
                                      _inputFocus.requestFocus();
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : hits.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Semantics(
                          container: true,
                          liveRegion: true,
                          child: Text(
                            '找不到與「$query」相符的課別、文法或動詞。',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              container: true,
                              liveRegion: true,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  6,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '共找到 ${hits.length} 筆結果',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            for (var i = 0; i < hits.length; i++)
                              _CommandHitTile(
                                key: i < _itemKeys.length ? _itemKeys[i] : null,
                                hit: hits[i],
                                selected: i == _selectedIndex,
                                onTap: () => _openHit(hits[i]),
                              ),
                          ],
                        ),
                      ),
              ),
              Divider(color: palette.hairline, height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  '↑ ↓ 選擇  ·  Enter 開啟  ·  Esc 關閉',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommandHitTile extends StatelessWidget {
  const _CommandHitTile({
    required this.hit,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final CourseSearchHit hit;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final bg = selected
        ? scheme.primaryContainer.withValues(alpha: 0.45)
        : Colors.transparent;

    final (
      Widget leading,
      Widget title,
      String subtitle,
      String badge,
    ) = switch (hit) {
      ReverseLexiconSearchHit(:final match) => (
        Icon(Icons.history_edu_rounded, size: 18, color: scheme.primary),
        Text(
          '${match.matchedSurface}  ←  ${match.entry.written}',
          style: KotonohaTheme.jpTextStyle(
            context,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        '${match.entry.meaningZh} · ${match.entry.wordClass.labelZh} · ${match.form.labelZh}',
        '變形反查',
      ),
      LexiconSearchHit(:final entry) => (
        Icon(Icons.bolt_rounded, size: 18, color: palette.inflectionAccent),
        Text(
          '${entry.written}（${entry.reading}）',
          style: KotonohaTheme.jpTextStyle(
            context,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        '${entry.meaningZh} · ${entry.wordClass.labelZh}',
        '活用表',
      ),
      UnitSearchHit(:final unit) => (
        Text(
          unit.code,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: scheme.primary,
          ),
        ),
        Text(
          unit.titleJp,
          style: KotonohaTheme.jpTextStyle(
            context,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        unit.titleZh,
        '課程',
      ),
      GrammarSearchHit(:final unit, :final point) => (
        Icon(Icons.menu_book_rounded, size: 18, color: scheme.onSurfaceVariant),
        Text(
          point.pattern,
          style: KotonohaTheme.jpTextStyle(
            context,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        '${unit.code} · ${point.meaningZh}',
        '文法卡',
      ),
    };

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: bg,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                SizedBox(width: 34, child: Center(child: leading)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Adaptive dialog / bottom sheet showing a lexicon entry's full interactive
/// conjugation lab and sound-change matrix from any search hit.
class QuickConjugationDialog extends StatefulWidget {
  const QuickConjugationDialog({
    required this.entry,
    super.key,
    this.initialForm,
  });

  final LexiconEntry entry;
  final ConjugationForm? initialForm;

  static Future<void> show(
    BuildContext context, {
    required LexiconEntry entry,
    ConjugationForm? initialForm,
  }) {
    return showAdaptiveModal<void>(
      context: context,
      maxWidth: 660,
      maxHeight: 760,
      builder: (_) =>
          QuickConjugationDialog(entry: entry, initialForm: initialForm),
    );
  }

  @override
  State<QuickConjugationDialog> createState() => _QuickConjugationDialogState();
}

class _QuickConjugationDialogState extends State<QuickConjugationDialog> {
  late final SpeechPlaybackScope _speechScope;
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

  Future<void> _speak(String reading) async {
    final speed = context.read<SettingsRepository>().settings.speechSpeed;
    await _speechScope.play(
      reading,
      rate: speed.ttsRate,
      onStateChanged: (speaking, _) {
        if (mounted) {
          setState(() => _isSpeaking = speaking);
        }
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
    final speed = context.watch<SettingsRepository>().settings.speechSpeed;
    final supportedForms = ConjugationForm.values
        .where((f) => f.supportedBy(widget.entry.wordClass))
        .toList(growable: false);

    return AdaptiveSheetContainer(
      initialChildSize: 0.72,
      maxChildSize: 0.9,
      snapSizes: const [0.6, 0.72, 0.9],
      builder: (context, scrollController) {
        return SafeArea(
          top: false,
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              InteractiveConjugationLab(
                entries: [widget.entry],
                forms: supportedForms,
                initialForm: widget.initialForm,
                speed: speed,
                isSpeaking: _isSpeaking,
                onSpeak: (text) => unawaited(_speak(text)),
                onToggleSpeed: () => unawaited(_toggleSpeed()),
              ),
            ],
          ),
        );
      },
    );
  }
}
