// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/services.dart';
import 'package:kotonoha/domain/conjugation/conjugator.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/inflection_highlight_text.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:material_ui/material_ui.dart';

/// Live interactive verb/adjective conjugation explorer with both single-word
/// focus mode and a side-by-side sound-change comparison matrix (with recall mask).
class InteractiveConjugationLab extends StatefulWidget {
  const InteractiveConjugationLab({
    required this.entries,
    required this.forms,
    required this.speed,
    required this.isSpeaking,
    required this.onSpeak,
    required this.onToggleSpeed,
    super.key,
    this.initialForm,
  });

  final List<LexiconEntry> entries;
  final List<ConjugationForm> forms;
  final ConjugationForm? initialForm;
  final SpeechSpeed speed;
  final bool isSpeaking;
  final ValueChanged<String> onSpeak;
  final VoidCallback onToggleSpeed;

  @override
  State<InteractiveConjugationLab> createState() =>
      _InteractiveConjugationLabState();
}

class _InteractiveConjugationLabState extends State<InteractiveConjugationLab> {
  int _entryIndex = 0;
  ConjugationForm? _selectedForm;
  bool _matrixMode = false;
  bool _maskCells = false;
  final Set<String> _revealedCells = {};

  @override
  void initState() {
    super.initState();
    _selectedForm = widget.initialForm;
  }

  LexiconEntry get _entry => widget.entries[_entryIndex];

  List<ConjugationForm> get _supportedForms {
    final supported = widget.forms
        .where((f) => f.supportedBy(_entry.wordClass))
        .toList(growable: false);
    if (supported.isNotEmpty) return supported;
    return [ConjugationForm.masu];
  }

  ConjugationForm get _form {
    final list = _supportedForms;
    if (_selectedForm != null && list.contains(_selectedForm)) {
      return _selectedForm!;
    }
    return list.first;
  }

  /// Forms displayed as columns in the side-by-side sound-change matrix.
  List<ConjugationForm> get _matrixForms {
    final out = <ConjugationForm>[];
    final seen = <ConjugationForm>{};
    void addIfSupported(ConjugationForm f) {
      if (seen.add(f) &&
          widget.entries.any((e) => f.supportedBy(e.wordClass))) {
        out.add(f);
      }
    }

    for (final f in widget.forms) {
      addIfSupported(f);
    }
    for (final core in const [
      ConjugationForm.masu,
      ConjugationForm.te,
      ConjugationForm.nai,
      ConjugationForm.ta,
    ]) {
      if (out.length >= 4) break;
      addIfSupported(core);
    }
    return out.take(4).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final result = Conjugator.conjugate(_entry, _form);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final forms = _supportedForms;
    final canShowMatrix = widget.entries.length > 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.inflectionSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _matrixMode ? '音變對照矩陣' : '互動活用實驗台',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.inflectionAccent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (!_matrixMode)
                  SpeakPillButton(
                    onPlay: () => widget.onSpeak(result.fullReading),
                    speed: widget.speed,
                    onToggleSpeed: widget.onToggleSpeed,
                    isPlaying: widget.isSpeaking,
                    label: '唸出來',
                  ),
              ],
            ),
            if (canShowMatrix) ...[
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.bolt_rounded, size: 16),
                    label: Text('單詞實驗'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.grid_on_rounded, size: 16),
                    label: Text('音變對照表'),
                  ),
                ],
                selected: {_matrixMode},
                onSelectionChanged: (sel) {
                  HapticFeedback.selectionClick();
                  setState(() => _matrixMode = sel.first);
                },
              ),
            ],
            const SizedBox(height: 14),
            if (_matrixMode)
              _buildMatrixView(context, scheme, palette)
            else
              _buildSingleView(
                context,
                scheme,
                palette,
                result,
                forms,
                reduceMotion,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatrixView(
    BuildContext context,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    final cols = _matrixForms;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '橫向對比同組詞尾音變，點任一格可聽讀音',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: 8),
            FilterChip(
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              avatar: Icon(
                _maskCells
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_outlined,
                size: 15,
              ),
              label: Text(_maskCells ? '遮答中' : '遮住回想'),
              selected: _maskCells,
              onSelected: (v) {
                HapticFeedback.selectionClick();
                setState(() {
                  _maskCells = v;
                  _revealedCells.clear();
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.symmetric(
              inside: BorderSide(color: palette.hairline),
            ),
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                children: [
                  const _MatrixHeaderCell('原形'),
                  for (final col in cols) _MatrixHeaderCell(col.shortLabelZh),
                ],
              ),
              for (final entry in widget.entries)
                TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.written,
                            style: KotonohaTheme.jpTextStyle(
                              context,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                          Text(
                            entry.meaningZh,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final col in cols)
                      _buildMatrixCell(entry, col, scheme, palette),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMatrixCell(
    LexiconEntry entry,
    ConjugationForm form,
    ColorScheme scheme,
    KotonohaPalette palette,
  ) {
    if (!form.supportedBy(entry.wordClass)) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Text(
          '—',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      );
    }
    final cellKey = '${entry.id}|${form.name}';
    final hidden = _maskCells && !_revealedCells.contains(cellKey);
    final res = Conjugator.conjugate(entry, form);

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        if (hidden) {
          setState(() => _revealedCells.add(cellKey));
        }
        widget.onSpeak(res.fullReading);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: hidden
            ? Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '點看',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.primary,
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      style: KotonohaTheme.jpTextStyle(
                        context,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                      children: [
                        TextSpan(text: res.stemWritten),
                        TextSpan(
                          text: res.inflectionWritten,
                          style: TextStyle(
                            color: palette.inflectionAccent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (res.fullReading != res.fullWritten)
                    Text(
                      res.fullReading,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _buildSingleView(
    BuildContext context,
    ColorScheme scheme,
    KotonohaPalette palette,
    ConjugationResult result,
    List<ConjugationForm> forms,
    bool reduceMotion,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onSpeak(result.fullReading);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: palette.hairline),
            ),
            child: Column(
              children: [
                Text(
                  '${_entry.wordClass.labelZh}  ·  ${_entry.written}（${_entry.reading}）',
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Icon(
                  Icons.arrow_downward_rounded,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.94, end: 1.0).animate(anim),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey('${_entry.id}-${_form.name}'),
                    child: InflectionHighlightText(
                      stem: result.stemWritten,
                      inflection: result.inflectionWritten,
                      reading: result.fullReading,
                      fontSize: 32,
                      centered: true,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  result.ruleExplanationZh,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: scheme.onSurface,
                  ),
                ),
                if (_entry.ruleNoteZh.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    _entry.ruleNoteZh,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: palette.warningTone,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '點上方結果區可重聽，點下方標籤切換詞彙與形態',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        if (widget.entries.length > 1) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < widget.entries.length; i++)
                ChoiceChip(
                  label: Text(
                    '${widget.entries[i].written}（${widget.entries[i].meaningZh}）',
                  ),
                  selected: _entryIndex == i,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _entryIndex = i;
                    });
                  },
                ),
            ],
          ),
        ],
        if (forms.length > 1) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < forms.length; i++)
                FilterChip(
                  showCheckmark: false,
                  label: Text(forms[i].shortLabelZh),
                  selected: _form == forms[i],
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedForm = forms[i]);
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MatrixHeaderCell extends StatelessWidget {
  const _MatrixHeaderCell(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
