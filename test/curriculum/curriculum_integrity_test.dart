// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kotonoha/domain/conjugation/conjugator.dart';
import 'package:kotonoha/domain/conjugation/furigana_parser.dart';
import 'package:kotonoha/domain/models/conjugation.dart';
import 'package:kotonoha/domain/models/curriculum.dart';
import 'package:kotonoha/domain/models/drill_item.dart';

/// Validates the entire bundled J1–J4 29-unit curriculum and conjugation lexicon.
void main() {
  test('all 4 books, 29 units, drills, and lexicon entries are structurally valid', () {
    final booksDoc = jsonDecode(
      File('assets/curriculum/books.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final books = (booksDoc['books']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(Book.fromJson)
        .toList();
    expect(books.length, 4);

    const unitFiles = [
      'assets/curriculum/j1_n5_01_05.json',
      'assets/curriculum/j2_n5_06_10.json',
      'assets/curriculum/j3_n5_11_20.json',
      'assets/curriculum/j4_n5_n4.json',
    ];

    final units = <LessonUnit>[];
    for (final path in unitFiles) {
      final doc =
          jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
      final parsed = (doc['units']! as List<Object?>)
          .cast<Map<String, Object?>>()
          .map(LessonUnit.fromJson);
      units.addAll(parsed);
    }

    expect(units.length, 29, reason: 'Expected all 29 J1–J4 units');

    final unitIds = <String>{};
    final drillIds = <String>{};
    final expectedBookUnitIds = books.expand((b) => b.unitIds).toSet();

    for (final unit in units) {
      expect(
        unitIds.add(unit.id),
        isTrue,
        reason: 'Duplicate unit id: ${unit.id}',
      );
      expect(
        expectedBookUnitIds.contains(unit.id),
        isTrue,
        reason: 'Unit ${unit.id} missing from books.json',
      );
      expect(
        unit.notebookUrl.startsWith('https://notebook.google.com/notebook/'),
        isTrue,
        reason: 'Invalid NotebookLM URL on ${unit.id}',
      );
      expect(
        unit.grammarPoints.length,
        greaterThanOrEqualTo(3),
        reason: '${unit.id} must declare >=3 grammar points',
      );
      expect(
        unit.skeleton.formulas.isNotEmpty,
        isTrue,
        reason: '${unit.id} skeleton needs formulas',
      );
      expect(
        unit.skeleton.pitfalls.isNotEmpty,
        isTrue,
        reason: '${unit.id} skeleton needs pitfalls',
      );
      expect(
        unit.drills.length,
        greaterThanOrEqualTo(10),
        reason: '${unit.id} should have >=10 drills',
      );

      for (final f in unit.skeleton.formulas) {
        expect(
          f.contains('[') || f.contains('{'),
          isFalse,
          reason: '${unit.id} skeleton formula has raw furigana brackets: $f',
        );
      }

      for (final gp in unit.grammarPoints) {
        expect(
          gp.pattern.contains('[') || gp.pattern.contains('{'),
          isFalse,
          reason:
              '${unit.id}/${gp.id} pattern has raw furigana brackets: ${gp.pattern}',
        );
        expect(
          gp.formula.contains('[') || gp.formula.contains('{'),
          isFalse,
          reason:
              '${unit.id}/${gp.id} formula has raw furigana brackets: ${gp.formula}',
        );
        expect(
          gp.meaningZh.contains('[') || gp.meaningZh.contains('{'),
          isFalse,
          reason:
              '${unit.id}/${gp.id} meaningZh has raw furigana brackets: ${gp.meaningZh}',
        );
        expect(
          gp.nuanceZh.trim().isNotEmpty,
          isTrue,
          reason: '${unit.id}/${gp.id} missing nuanceZh teaching explanation',
        );
        expect(
          gp.tipZh.trim().isNotEmpty,
          isTrue,
          reason: '${unit.id}/${gp.id} missing tipZh common-mistake tip',
        );
        expect(
          gp.examples.isNotEmpty,
          isTrue,
          reason: '${unit.id}/${gp.id} must have >=1 teaching example',
        );
        for (final ex in gp.examples) {
          expect(
            FuriganaParser.isValidMarkup(ex.jp),
            isTrue,
            reason: 'Invalid furigana in ${gp.id} example: ${ex.jp}',
          );
        }
      }

      for (final ex in unit.skeleton.examples) {
        expect(
          FuriganaParser.isValidMarkup(ex.jp),
          isTrue,
          reason: 'Invalid furigana in ${unit.id} skeleton example: ${ex.jp}',
        );
      }

      final validGpIds = unit.grammarPoints.map((g) => g.id).toSet();
      final coveredGpIds = <String>{};
      for (final drill in unit.drills) {
        expect(
          drillIds.add(drill.id),
          isTrue,
          reason: 'Duplicate drill id: ${drill.id}',
        );
        expect(
          validGpIds.contains(drill.grammarPointId),
          isTrue,
          reason:
              'Drill ${drill.id} references unknown grammarPointId ${drill.grammarPointId}',
        );
        coveredGpIds.add(drill.grammarPointId);
        expect(
          drill.ttsText.contains('[') || drill.ttsText.contains(']'),
          isFalse,
          reason:
              'Drill ${drill.id} ttsText contains brackets: ${drill.ttsText}',
        );

        switch (drill) {
          case final ParticleDrill d:
            expect(
              d.sentenceTemplate.contains('___'),
              isTrue,
              reason: '${d.id} missing ___ placeholder',
            );
            expect(
              FuriganaParser.isValidMarkup(d.sentenceTemplate),
              isTrue,
              reason: '${d.id} invalid template furigana',
            );
            expect(
              FuriganaParser.isValidMarkup(d.fullSentence),
              isTrue,
              reason: '${d.id} invalid fullSentence furigana',
            );
            expect(d.correctIndex, inInclusiveRange(0, d.options.length - 1));
          case final BuildSentenceDrill d:
            expect(
              FuriganaParser.isValidMarkup(d.fullSentence),
              isTrue,
              reason: '${d.id} invalid fullSentence furigana',
            );
            final bankCopy = List<String>.of(d.tiles);
            for (final token in d.correctOrder) {
              expect(
                bankCopy.remove(token),
                isTrue,
                reason:
                    '${d.id} correctOrder token "$token" missing from tiles',
              );
            }
            for (final alt in d.acceptableOrders) {
              final altBank = List<String>.of(d.tiles);
              for (final token in alt) {
                expect(
                  altBank.remove(token),
                  isTrue,
                  reason:
                      '${d.id} acceptableOrder token "$token" missing from tiles',
                );
              }
            }
          case final ErrorDebugDrill d:
            expect(d.errorIndex, inInclusiveRange(0, d.segments.length - 1));
            expect(
              d.correctCorrectionIndex,
              inInclusiveRange(0, d.corrections.length - 1),
            );
            for (final seg in d.segments) {
              expect(
                FuriganaParser.isValidMarkup(seg),
                isTrue,
                reason: '${d.id} invalid segment furigana: $seg',
              );
            }
            expect(
              FuriganaParser.isValidMarkup(d.correctedSentence),
              isTrue,
              reason: '${d.id} invalid correctedSentence furigana',
            );
          case final ListenDrill d:
            expect(d.correctIndex, inInclusiveRange(0, d.options.length - 1));
            expect(
              FuriganaParser.isValidMarkup(d.transcript),
              isTrue,
              reason: '${d.id} invalid transcript furigana',
            );
          case final ConjugationDrill d:
            expect(d.correctIndex, inInclusiveRange(0, d.options.length - 1));
          case final DualSlotDrill d:
            expect(
              '___'.allMatches(d.sentenceTemplate).length,
              2,
              reason: '${d.id} must have exactly two ___ slots',
            );
            expect(
              FuriganaParser.isValidMarkup(d.sentenceTemplate),
              isTrue,
              reason: '${d.id} invalid template furigana',
            );
            expect(
              FuriganaParser.isValidMarkup(d.fullSentence),
              isTrue,
              reason: '${d.id} invalid fullSentence furigana',
            );
            expect(
              d.slot1CorrectIndex,
              inInclusiveRange(0, d.slot1Options.length - 1),
            );
            expect(
              d.slot2CorrectIndex,
              inInclusiveRange(0, d.slot2Options.length - 1),
            );
        }
      }

      // Every declared grammar point must be reachable by at least one drill
      // so 127/127 mastery is strictly achievable.
      final uncovered = validGpIds.difference(coveredGpIds);
      expect(
        uncovered,
        isEmpty,
        reason: '${unit.id} has unreachable grammar points: $uncovered',
      );
    }

    // Validate canonical pitfall registry and enforce zero drift against drills.
    final pitfallDoc = jsonDecode(
      File('assets/curriculum/pitfalls.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final pitfallRows = (pitfallDoc['pitfalls']! as List<Object?>)
        .cast<Map<String, Object?>>();
    final registeredPitfalls = <String>{};
    final registeredAliases = <String>{};
    final canonicalPattern = RegExp(r'^[a-z][a-z0-9_]*$');
    for (final row in pitfallRows) {
      final id = row['id']! as String;
      final labelZh = row['labelZh']! as String;
      expect(
        canonicalPattern.hasMatch(id),
        isTrue,
        reason: 'Non-canonical pitfall id: $id',
      );
      expect(
        registeredPitfalls.add(id),
        isTrue,
        reason: 'Duplicate pitfall id: $id',
      );
      expect(
        labelZh.trim().isNotEmpty,
        isTrue,
        reason: 'Empty labelZh for pitfall: $id',
      );
      final aliases = row['legacyAliases'];
      if (aliases is List<Object?>) {
        for (final alias in aliases) {
          final aliasStr = alias! as String;
          expect(
            registeredAliases.add(aliasStr),
            isTrue,
            reason: 'Duplicate pitfall legacyAlias: $aliasStr',
          );
        }
      }
    }

    final usedPitfalls = <String>{};
    for (final unit in units) {
      for (final drill in unit.drills) {
        final tag = drill.pitfallTag;
        if (tag == null) continue;
        expect(
          registeredPitfalls.contains(tag),
          isTrue,
          reason: 'Drill ${drill.id} uses unregistered pitfallTag: $tag',
        );
        usedPitfalls.add(tag);
      }
    }
    expect(
      registeredAliases.intersection(registeredPitfalls),
      isEmpty,
      reason: 'legacyAliases must never collide with canonical pitfall IDs',
    );
    expect(
      registeredPitfalls.difference(usedPitfalls),
      isEmpty,
      reason: 'Dead pitfall entries with zero drills',
    );

    // Validate conjugation lexicon and verify every entry conjugates cleanly.
    final lexDoc = jsonDecode(
      File('assets/curriculum/conjugation_lexicon.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final entries = (lexDoc['entries']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(LexiconEntry.fromJson)
        .toList();
    expect(entries.length, greaterThanOrEqualTo(100));

    final lexIds = <String>{};
    for (final entry in entries) {
      expect(lexIds.add(entry.id), isTrue, reason: 'Duplicate lexicon id');
      expect(unitIds.contains(entry.unitId), isTrue);
      for (final form in ConjugationForm.values) {
        if (!form.supportedBy(entry.wordClass)) continue;
        final res = Conjugator.conjugate(entry, form);
        expect(res.fullWritten.isNotEmpty, isTrue);
        expect(res.fullReading.isNotEmpty, isTrue);
      }
    }
  });
}
