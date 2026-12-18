// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/external_link_service.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/ui/course/course_viewmodel.dart';
import 'package:kotonoha/ui/course/unit_detail_sheet.dart';
import 'package:kotonoha/ui/learn/lesson_learn_screen.dart';
import 'package:kotonoha/ui/mastery/settings_sheet.dart';
import 'package:kotonoha/ui/search/command_palette_dialog.dart';
import 'package:kotonoha/ui/theme/kotonoha_palette.dart';
import 'package:kotonoha/ui/theme/kotonoha_theme.dart';
import 'package:kotonoha/ui/widgets/adaptive_modal.dart';
import 'package:kotonoha/ui/widgets/washi_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Course tab displaying the pure J1–J4 roadmap with live Master-Detail
/// inspector on desktop/web, URL-synced unit selection, read-only list status
/// indicators (zero accidental progress edits), and unified search selection.
class CourseScreen extends StatefulWidget {
  const CourseScreen({
    super.key,
    this.selectedUnitCode,
    this.onSelectUnitCode,
    this.onOpenSearch,
  });

  /// Viewport width where the embedded Master-Detail inspector pane activates.
  static const double splitBreakpoint = 960;

  final String? selectedUnitCode;
  final ValueChanged<String?>? onSelectUnitCode;
  final VoidCallback? onOpenSearch;

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  static const List<String> _quickQueries = [
    'て形',
    '食べなかった',
    '待たされました',
    'ない形',
    'は',
    'あげます',
    '食べる',
    '敬語',
  ];

  late final CourseViewModel _vm;
  late final SearchController _searchController;
  String? _selectedUnitId;
  String? _presentedCompactUnitCode;
  bool _initialCompactSyncScheduled = false;

  @override
  void initState() {
    super.initState();
    _vm = CourseViewModel(
      curriculum: context.read<CurriculumRepository>(),
      progress: context.read<StudyProgressRepository>(),
      settings: context.read<SettingsRepository>(),
    );
    _searchController = SearchController();
    _syncFromUnitCode(widget.selectedUnitCode);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialCompactSyncScheduled) {
      _initialCompactSyncScheduled = true;
      _maybePresentCompactUnitForRoute(widget.selectedUnitCode);
    }
  }

  @override
  void didUpdateWidget(covariant CourseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedUnitCode != oldWidget.selectedUnitCode) {
      _syncFromUnitCode(widget.selectedUnitCode);
      _maybePresentCompactUnitForRoute(widget.selectedUnitCode);
    }
  }

  LessonUnit? _resolveUnitByCode(String? unitCode) {
    if (unitCode == null || unitCode.isEmpty) return null;
    final upper = unitCode.toUpperCase();
    return context
        .read<CurriculumRepository>()
        .units
        .where((u) => u.code.toUpperCase() == upper)
        .firstOrNull;
  }

  void _syncFromUnitCode(String? unitCode) {
    final target = _resolveUnitByCode(unitCode);
    if (target == null) return;
    _vm.selectBook(target.bookId);
    _selectedUnitId = target.id;
  }

  void _maybePresentCompactUnitForRoute(String? unitCode) {
    if (unitCode == null || unitCode.isEmpty) {
      _presentedCompactUnitCode = null;
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    if (width >= CourseScreen.splitBreakpoint) return;
    final target = _resolveUnitByCode(unitCode);
    if (target == null || _presentedCompactUnitCode == target.code) return;
    _presentedCompactUnitCode = target.code;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.sizeOf(context).width >= CourseScreen.splitBreakpoint) {
        _presentedCompactUnitCode = null;
        return;
      }
      unawaited(
        UnitDetailSheet.show(context, unit: target).whenComplete(() {
          if (!mounted) return;
          if (_presentedCompactUnitCode == target.code) {
            _presentedCompactUnitCode = null;
            if (widget.selectedUnitCode?.toUpperCase() ==
                target.code.toUpperCase()) {
              widget.onSelectUnitCode?.call(null);
            }
          }
        }),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _selectUnitUnified(LessonUnit unit, {required bool isSplitStudio}) {
    HapticFeedback.selectionClick();
    _vm.selectBook(unit.bookId);
    setState(() => _selectedUnitId = unit.id);
    if (widget.onSelectUnitCode != null) {
      widget.onSelectUnitCode!(unit.code);
      if (!isSplitStudio &&
          widget.selectedUnitCode?.toUpperCase() == unit.code.toUpperCase()) {
        // Re-tapping the already-routed unit opens its modal cleanly.
        _presentedCompactUnitCode = null;
        _maybePresentCompactUnitForRoute(unit.code);
      }
      return;
    }
    if (!isSplitStudio) {
      unawaited(UnitDetailSheet.show(context, unit: unit));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = KotonohaPalette.of(context);
    final links = context.read<ExternalLinkService>();
    final isSplitStudio =
        MediaQuery.sizeOf(context).width >= CourseScreen.splitBreakpoint;
    final isDesktop = isDesktopLayout(context);

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final book = _vm.selectedBook;
        final units = _vm.unitsInSelectedBook;

        final searchBar = SearchAnchor.bar(
          searchController: _searchController,
          barHintText: '搜尋課別、文法或動詞變形',
          barElevation: const WidgetStatePropertyAll<double>(0),
          barBackgroundColor: WidgetStatePropertyAll<Color>(
            scheme.surfaceContainer,
          ),
          barSide: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: palette.hairline, width: 0.9),
          ),
          barShape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          viewHintText: '輸入文法、原形、變形（如 待たされました）或羅馬拼音',
          viewElevation: 0,
          viewBackgroundColor: palette.paper,
          suggestionsBuilder: (viewContext, controller) {
            final query = controller.text.trim();
            if (query.isEmpty) {
              return [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text(
                    '常用查詢與變形反查',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final q in _quickQueries)
                        ActionChip(
                          label: Text(q),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            controller.text = q;
                          },
                        ),
                    ],
                  ),
                ),
              ];
            }

            final hits = _vm.search(query);
            if (hits.isEmpty) {
              return [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    '找不到與「$query」相符的課別、文法或動詞。',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ),
              ];
            }

            return [
              for (final hit in hits)
                _buildSearchTile(
                  hit: hit,
                  controller: controller,
                  scheme: scheme,
                  palette: palette,
                  isSplitStudio: isSplitStudio,
                ),
            ];
          },
        );

        final segmented = SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            for (final b in _vm.books)
              ButtonSegment<String>(value: b.id, label: Text(b.order)),
          ],
          selected: {_vm.selectedBookId},
          onSelectionChanged: (sel) {
            HapticFeedback.selectionClick();
            final pick = sel.first;
            _vm.selectBook(pick);
            final nextUnits = _vm.unitsInSelectedBook;
            final nextFirst = nextUnits.isNotEmpty ? nextUnits.first : null;
            setState(() => _selectedUnitId = nextFirst?.id);
            if (isSplitStudio) {
              widget.onSelectUnitCode?.call(nextFirst?.code);
            } else {
              widget.onSelectUnitCode?.call(null);
            }
          },
        );

        final subtitleText = book != null
            ? '${book.title} · ${book.subtitle}'
            : '';

        if (isSplitStudio) {
          final inspectedUnit = units.isEmpty
              ? null
              : units.firstWhere(
                  (u) => u.id == _selectedUnitId,
                  orElse: () => units.first,
                );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 22, 32, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          '課程路線',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 340),
                              child: searchBar,
                            ),
                          ),
                        ),
                        if (book != null) ...[
                          const SizedBox(width: 10),
                          TextButton.icon(
                            onPressed: () =>
                                unawaited(links.openExternal(book.notebookUrl)),
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 16,
                            ),
                            label: const Text('NotebookLM'),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        segmented,
                        const SizedBox(width: 18),
                        Expanded(
                          child: Text(
                            subtitleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(color: palette.hairline, height: 1),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(22, 10, 16, 32),
                        itemCount: units.length,
                        separatorBuilder: (_, _) =>
                            Divider(color: palette.hairline, height: 1),
                        itemBuilder: (context, i) {
                          final unit = units[i];
                          return _EditorialUnitRow(
                            unit: unit,
                            status: _vm.statusOf(unit.id),
                            mastery: _vm.masteryRatioOf(unit),
                            palette: palette,
                            selected: unit.id == inspectedUnit?.id,
                            onTap: () =>
                                _selectUnitUnified(unit, isSplitStudio: true),
                          );
                        },
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 0.8,
                      color: palette.hairline,
                    ),
                    Expanded(
                      flex: 6,
                      child: inspectedUnit == null
                          ? const SizedBox.shrink()
                          : ColoredBox(
                              color: scheme.surfaceContainerLow,
                              child: UnitDetailContent(
                                key: ValueKey(inspectedUnit.id),
                                unit: inspectedUnit,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        return EditorialColumn(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            '課程路線',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: scheme.onSurface,
                            ),
                          ),
                          const Spacer(),
                          if (book != null)
                            TextButton.icon(
                              onPressed: () => unawaited(
                                links.openExternal(book.notebookUrl),
                              ),
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 16,
                              ),
                              label: const Text('講義'),
                            ),
                          if (!isDesktop)
                            IconButton(
                              tooltip: '偏好設定與備份',
                              onPressed: () =>
                                  unawaited(SettingsSheet.show(context)),
                              icon: const Icon(
                                Icons.settings_outlined,
                                size: 21,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      searchBar,
                      const SizedBox(height: 12),
                      segmented,
                      const SizedBox(height: 10),
                      if (subtitleText.isNotEmpty)
                        Text(
                          subtitleText,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                sliver: SliverList.separated(
                  itemCount: units.length,
                  separatorBuilder: (_, _) => Divider(color: palette.hairline),
                  itemBuilder: (context, i) {
                    final unit = units[i];
                    return _EditorialUnitRow(
                      unit: unit,
                      status: _vm.statusOf(unit.id),
                      mastery: _vm.masteryRatioOf(unit),
                      palette: palette,
                      onTap: () =>
                          _selectUnitUnified(unit, isSplitStudio: false),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchTile({
    required CourseSearchHit hit,
    required SearchController controller,
    required ColorScheme scheme,
    required KotonohaPalette palette,
    required bool isSplitStudio,
  }) {
    switch (hit) {
      case UnitSearchHit(:final unit):
        return ListTile(
          leading: Text(
            unit.code,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: scheme.primary,
            ),
          ),
          title: Text(
            unit.titleJp,
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(unit.titleZh),
          trailing: const Icon(Icons.chevron_right_rounded, size: 18),
          onTap: () {
            controller.closeView('');
            FocusManager.instance.primaryFocus?.unfocus();
            _selectUnitUnified(unit, isSplitStudio: isSplitStudio);
          },
        );
      case GrammarSearchHit(:final unit, :final point):
        return ListTile(
          leading: Icon(
            Icons.menu_book_rounded,
            size: 18,
            color: scheme.primary,
          ),
          title: Text(
            point.pattern,
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text('${unit.code} · ${point.meaningZh}'),
          trailing: const Icon(Icons.chevron_right_rounded, size: 18),
          onTap: () {
            controller.closeView('');
            FocusManager.instance.primaryFocus?.unfocus();
            unawaited(
              Navigator.of(context).push(
                LessonLearnScreen.route(unit, initialGrammarPointId: point.id),
              ),
            );
          },
        );
      case LexiconSearchHit(:final entry):
        return ListTile(
          leading: Icon(
            Icons.bolt_rounded,
            size: 18,
            color: palette.inflectionAccent,
          ),
          title: Text(
            '${entry.written}（${entry.reading}）',
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text('${entry.meaningZh} · ${entry.wordClass.labelZh}'),
          trailing: const Text('活用表', style: TextStyle(fontSize: 12)),
          onTap: () {
            controller.closeView('');
            FocusManager.instance.primaryFocus?.unfocus();
            unawaited(QuickConjugationDialog.show(context, entry: entry));
          },
        );
      case ReverseLexiconSearchHit(:final match):
        return ListTile(
          leading: Icon(
            Icons.history_edu_rounded,
            size: 18,
            color: scheme.primary,
          ),
          title: Text(
            '${match.matchedSurface}  ←  ${match.entry.written}',
            style: KotonohaTheme.jpTextStyle(
              context,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            '${match.entry.meaningZh} · ${match.entry.wordClass.labelZh} · ${match.form.labelZh}',
          ),
          trailing: const Text('反查', style: TextStyle(fontSize: 12)),
          onTap: () {
            controller.closeView('');
            FocusManager.instance.primaryFocus?.unfocus();
            unawaited(
              QuickConjugationDialog.show(
                context,
                entry: match.entry,
                initialForm: match.form,
              ),
            );
          },
        );
    }
  }
}

class _EditorialUnitRow extends StatelessWidget {
  const _EditorialUnitRow({
    required this.unit,
    required this.status,
    required this.mastery,
    required this.palette,
    required this.onTap,
    this.selected = false,
  });

  final LessonUnit unit;
  final UnitStatus status;
  final double mastery;
  final KotonohaPalette palette;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (statusLabel, statusColor) = switch (status) {
      UnitStatus.unstudied => ('還沒學', scheme.onSurfaceVariant),
      UnitStatus.studying => ('學習中', scheme.primary),
      UnitStatus.completed => ('學過了', palette.successTone),
    };

    return Material(
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.36)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: 14,
            horizontal: selected ? 12 : 6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 52,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        unit.code,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: status == UnitStatus.studying
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          unit.titleJp,
                          style: KotonohaTheme.jpTextStyle(
                            context,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          unit.titleZh,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Read-only status display — editing happens explicitly
                  // inside UnitDetailContent with Undo so scrolling/tapping
                  // never mutates progress accidentally.
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(left: 52),
                child: Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: mastery,
                          minHeight: 2.5,
                          backgroundColor: palette.hairline,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${unit.drills.length} 題 · ${(mastery * 100).round()}%',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
