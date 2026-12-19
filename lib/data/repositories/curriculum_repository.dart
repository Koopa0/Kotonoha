// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/data/services/asset_curriculum_loader.dart';
import 'package:kotonoha/domain/conjugation/conjugator.dart';
import 'package:kotonoha/domain/conjugation/distractor_generator.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';

/// Read-only repository exposing the loaded NotebookLM J1–J4 curriculum.
abstract class CurriculumRepository {
  List<Book> get books;
  List<LessonUnit> get units;
  List<LexiconEntry> get lexicon;
  Map<String, String> get pitfallLabels;
  Map<String, String> get pitfallAliases;

  Book? bookById(String id);
  LessonUnit? unitById(String id);
  List<LessonUnit> unitsForBook(String bookId);
  DrillItem? drillById(String id);
  GrammarPoint? grammarPointById(String id);

  /// Reverse-deconjugates an inflected Japanese or Romaji query back to its
  /// matching lexicon entries and forms (e.g. `食べなかった`, `待たされました`,
  /// `書いてください`).
  List<ReverseConjugationMatch> reverseLookup(String query);
}

class LocalCurriculumRepository implements CurriculumRepository {
  LocalCurriculumRepository(CurriculumBundle bundle)
    : books = bundle.books,
      units = bundle.units,
      lexicon = bundle.lexicon,
      pitfallLabels = bundle.pitfallLabels,
      pitfallAliases = bundle.pitfallAliases,
      _booksById = {for (final b in bundle.books) b.id: b},
      _unitsById = {for (final u in bundle.units) u.id: u},
      _drillsById = {
        for (final u in bundle.units)
          for (final d in u.drills) d.id: d,
      },
      _lexiconById = {for (final e in bundle.lexicon) e.id: e},
      _grammarById = {
        for (final u in bundle.units)
          for (final g in u.grammarPoints) g.id: g,
      };

  static Future<LocalCurriculumRepository> load(CurriculumLoader loader) async {
    final bundle = await loader.load();
    return LocalCurriculumRepository(bundle);
  }

  @override
  final List<Book> books;

  @override
  final List<LessonUnit> units;

  @override
  final List<LexiconEntry> lexicon;

  @override
  final Map<String, String> pitfallLabels;

  @override
  final Map<String, String> pitfallAliases;

  final Map<String, Book> _booksById;
  final Map<String, LessonUnit> _unitsById;
  final Map<String, DrillItem> _drillsById;
  final Map<String, LexiconEntry> _lexiconById;
  final Map<String, GrammarPoint> _grammarById;
  Map<String, List<ReverseConjugationMatch>>? _reverseIndex;

  @override
  Book? bookById(String id) => _booksById[id];

  @override
  LessonUnit? unitById(String id) => _unitsById[id];

  @override
  List<LessonUnit> unitsForBook(String bookId) =>
      units.where((u) => u.bookId == bookId).toList(growable: false);

  @override
  DrillItem? drillById(String id) =>
      _drillsById[id] ??
      DistractorGenerator.tryReconstructById(id, _lexiconById);

  @override
  GrammarPoint? grammarPointById(String id) => _grammarById[id];

  @override
  List<ReverseConjugationMatch> reverseLookup(String query) {
    final index = _reverseIndex ??= Conjugator.buildReverseIndex(lexicon);
    return Conjugator.lookupReverse(index, query);
  }
}
