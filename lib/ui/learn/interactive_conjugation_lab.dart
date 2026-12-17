// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:flutter/services.dart';
import 'package:kotonoha/domain/conjugation/conjugator.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/widgets/inflection_highlight_text.dart';
import 'package:kotonoha/ui/widgets/speak_pill_button.dart';
import 'package:material_ui/material_ui.dart';

/// Live interactive verb/adjective conjugation explorer embedded inside
/// [LessonLearnScreen] for conjugation-focused units.
///
/// Tap any curated word from the lesson and switch target forms to watch the
/// stem stay anchored while the inflected suffix highlights and speaks aloud.
class InteractiveConjugationLab extends StatefulWidget {
  const InteractiveConjugationLab({
    required this.entries,
    required this.forms,
    required this.speed,
    required this.isSpeaking,
    required this.onSpeak,
    required this.onToggleSpeed,
    super.key,
  });

  final List<LexiconEntry> entries;
  final List<ConjugationForm> forms;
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final result = Conjugator.conjugate(_entry, _form);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final forms = _supportedForms;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: palette.inflectionSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '互動活用實驗台',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: palette.inflectionAccent,
                    ),
                  ),
                ),
                const Spacer(),
                SpeakPillButton(
                  onPlay: () => widget.onSpeak(result.fullReading),
                  speed: widget.speed,
                  onToggleSpeed: widget.onToggleSpeed,
                  isPlaying: widget.isSpeaking,
                  label: '唸出來',
                ),
              ],
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onSpeak(result.fullReading);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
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
                          scale: Tween<double>(
                            begin: 0.94,
                            end: 1.0,
                          ).animate(anim),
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
        ),
      ),
    );
  }
}
