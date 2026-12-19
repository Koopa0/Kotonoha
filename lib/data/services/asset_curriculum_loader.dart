// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';

/// Loaded curriculum bundle returned by [CurriculumLoader].
class CurriculumBundle {
  const CurriculumBundle({
    required this.books,
    required this.units,
    required this.lexicon,
    this.pitfallLabels = const {},
    this.pitfallAliases = const {},
  });

  final List<Book> books;
  final List<LessonUnit> units;
  final List<LexiconEntry> lexicon;
  final Map<String, String> pitfallLabels;
  final Map<String, String> pitfallAliases;
}

/// Abstract loader seam so tests can supply curriculum data without Flutter
/// asset bindings when needed.
abstract class CurriculumLoader {
  Future<CurriculumBundle> load();
}

/// Loads the bundled J1–J4 JSON curriculum, pitfall registry, and conjugation
/// lexicon from assets.
class AssetCurriculumLoader implements CurriculumLoader {
  AssetCurriculumLoader({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String booksAsset = 'assets/curriculum/books.json';
  static const List<String> unitAssets = [
    'assets/curriculum/j1_n5_01_05.json',
    'assets/curriculum/j2_n5_06_10.json',
    'assets/curriculum/j3_n5_11_20.json',
    'assets/curriculum/j4_n5_n4.json',
  ];
  static const String lexiconAsset =
      'assets/curriculum/conjugation_lexicon.json';
  static const String pitfallsAsset = 'assets/curriculum/pitfalls.json';

  final AssetBundle _bundle;

  @override
  Future<CurriculumBundle> load() async {
    final booksJson = jsonDecode(
      await _bundle.loadString(booksAsset),
    ) as Map<String, Object?>;
    final books = (booksJson['books']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(Book.fromJson)
        .toList(growable: false);

    final units = <LessonUnit>[];
    for (final path in unitAssets) {
      final unitDoc =
          jsonDecode(await _bundle.loadString(path)) as Map<String, Object?>;
      final list = (unitDoc['units']! as List<Object?>)
          .cast<Map<String, Object?>>()
          .map(LessonUnit.fromJson);
      units.addAll(list);
    }
    units.sort((a, b) => a.order.compareTo(b.order));

    final lexJson = jsonDecode(
      await _bundle.loadString(lexiconAsset),
    ) as Map<String, Object?>;
    final lexicon = (lexJson['entries']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(LexiconEntry.fromJson)
        .toList(growable: false);

    final pitfallDoc = jsonDecode(
      await _bundle.loadString(pitfallsAsset),
    ) as Map<String, Object?>;
    final pitfallLabels = <String, String>{};
    final pitfallAliases = <String, String>{};
    final rawPitfalls = (pitfallDoc['pitfalls']! as List<Object?>)
        .cast<Map<String, Object?>>();
    for (final row in rawPitfalls) {
      final id = row['id']! as String;
      final labelZh = row['labelZh']! as String;
      pitfallLabels[id] = labelZh;
      final aliases = row['legacyAliases'];
      if (aliases is List<Object?>) {
        for (final alias in aliases) {
          if (alias is String && alias.isNotEmpty) {
            pitfallAliases[alias] = id;
          }
        }
      }
    }

    return CurriculumBundle(
      books: List<Book>.unmodifiable(books),
      units: List<LessonUnit>.unmodifiable(units),
      lexicon: List<LexiconEntry>.unmodifiable(lexicon),
      pitfallLabels: Map<String, String>.unmodifiable(pitfallLabels),
      pitfallAliases: Map<String, String>.unmodifiable(pitfallAliases),
    );
  }
}
