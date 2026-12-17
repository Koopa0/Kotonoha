// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/use_cases/conjugation_sprint_composer.dart';
import 'package:kotonoha/ui/drill/drill_screen.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Bottom sheet to launch a rapid conjugation sprint (auto-scope or custom).
class SprintSetupSheet extends StatefulWidget {
  const SprintSetupSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SprintSetupSheet(),
    );
  }

  @override
  State<SprintSetupSheet> createState() => _SprintSetupSheetState();
}

class _SprintSetupSheetState extends State<SprintSetupSheet> {
  final Set<ConjugationForm> _forms = {};
  final Set<WordClass> _classes = {};
  int _count = 10;

  void _launch() {
    final curriculum = context.read<CurriculumRepository>();
    final progress = context.read<StudyProgressRepository>().progress;
    final plan = ConjugationSprintComposer.compose(
      allUnits: curriculum.units,
      lexicon: curriculum.lexicon,
      progress: progress,
      selectedForms: _forms.isEmpty ? null : _forms,
      selectedClasses: _classes.isEmpty ? null : _classes,
      count: _count,
    );
    final nav = Navigator.of(context);
    nav.pop();
    if (plan.items.isNotEmpty) {
      unawaited(nav.push(DrillScreen.route(plan)));
    }
  }

  int _matchingPairCount(CurriculumRepository curriculum) {
    final targetForms = _forms.isEmpty ? ConjugationForm.values : _forms;
    final targetClasses = _classes.isEmpty ? WordClass.values : _classes;
    var pairs = 0;
    for (final entry in curriculum.lexicon) {
      if (!targetClasses.contains(entry.wordClass)) continue;
      for (final form in targetForms) {
        if (form.supportedBy(entry.wordClass)) pairs++;
      }
    }
    return pairs;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final curriculum = context.read<CurriculumRepository>();
    final matchingPairs = _matchingPairCount(curriculum);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      snap: true,
      snapSizes: const [0.6, 0.72, 0.9],
      builder: (context, scrollController) {
        final palette = KotonohaPalette.of(context);
        return Column(
          children: [
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 20),
                children: [
                  Text(
                    '活用衝刺設定',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '不勾選時，會依你目前的已學課別自動出題；也可以手動鎖定想強化的形態。',
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '題數',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 10, label: Text('10 題（3 分鐘）')),
                      ButtonSegment(value: 20, label: Text('20 題（6 分鐘）')),
                    ],
                    selected: {_count},
                    onSelectionChanged: (v) => setState(() => _count = v.first),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '目標形態（可複選）',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final form in ConjugationForm.values)
                        FilterChip(
                          label: Text(form.shortLabelZh),
                          selected: _forms.contains(form),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _forms.add(form);
                              } else {
                                _forms.remove(form);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '詞類篩選（可複選）',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final wc in WordClass.values)
                        FilterChip(
                          label: Text(wc.shortLabelZh),
                          selected: _classes.contains(wc),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _classes.add(wc);
                              } else {
                                _classes.remove(wc);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                border: Border(top: BorderSide(color: palette.hairline)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (matchingPairs == 0) ...[
                      Text(
                        '目前勾選的詞類與形態沒有對應組合（例如形容詞無受身／使役），請調整篩選。',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.warningTone,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    FilledButton(
                      onPressed: matchingPairs > 0 ? _launch : null,
                      child: Text('開始 $_count 題活用衝刺'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
