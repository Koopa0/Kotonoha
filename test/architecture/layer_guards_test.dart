// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Executable architectural guards enforcing Kotonoha's strict one-way layers.
void main() {
  test(
    'pure domain layer imports no Flutter/Material/Cupertino or dart:ui',
    () {
      final offenders = _scan(
        dirs: ['lib/domain'],
        forbidden: RegExp(
          '''^\\s*import\\s+['"](package:(?:flutter|material_ui|cupertino_ui)/|dart:ui)''',
        ),
      );
      expect(offenders, isEmpty, reason: 'Found:\n${offenders.join('\n')}');
    },
  );

  test('domain layer never imports data or UI layers', () {
    final offenders = _scan(
      dirs: ['lib/domain'],
      forbidden: RegExp(
        '''^\\s*(?:import|export)\\s+['"]package:kotonoha/(?:data|ui)/''',
      ),
    );
    expect(offenders, isEmpty, reason: 'Found:\n${offenders.join('\n')}');
  });

  test('data layer never imports use_cases or UI layers', () {
    final offenders = _scan(
      dirs: ['lib/data'],
      forbidden: RegExp(
        '''^\\s*(?:import|export)\\s+['"]package:kotonoha/(?:domain/use_cases|ui)/''',
      ),
    );
    expect(offenders, isEmpty, reason: 'Found:\n${offenders.join('\n')}');
  });

  test('services never import repositories', () {
    final offenders = _scan(
      dirs: ['lib/data/services'],
      forbidden: RegExp('''^\\s*(?:import|export)\\s+['"].*repositories/'''),
    );
    expect(offenders, isEmpty, reason: 'Found:\n${offenders.join('\n')}');
  });

  test('repositories never import sibling repositories', () {
    final offenders = _scan(
      dirs: ['lib/data/repositories'],
      forbidden: RegExp('''^\\s*(?:import|export)\\s+['"].*repositories/'''),
    );
    expect(offenders, isEmpty, reason: 'Found:\n${offenders.join('\n')}');
  });

  test('UI layer never imports platform packages directly', () {
    final offenders = _scan(
      dirs: ['lib/ui'],
      forbidden: RegExp(
        '''^\\s*import\\s+['"]package:(?:shared_preferences|flutter_tts|file_picker|url_launcher)/''',
      ),
    );
    expect(offenders, isEmpty, reason: 'Found:\n${offenders.join('\n')}');
  });

  test('ViewModels never import Flutter widgets or Navigator', () {
    final offenders = _scan(
      dirs: ['lib/ui'],
      fileSuffix: '_viewmodel.dart',
      forbidden: RegExp(
        '''^\\s*import\\s+['"]package:(?:flutter/(?:material|widgets|cupertino)|material_ui/material_ui|cupertino_ui/cupertino_ui)\\.dart''',
      ),
    );
    expect(offenders, isEmpty, reason: 'Found:\n${offenders.join('\n')}');
  });
}

List<String> _scan({
  required List<String> dirs,
  required RegExp forbidden,
  String fileSuffix = '.dart',
}) {
  final offenders = <String>[];
  for (final dirPath in dirs) {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) continue;
    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith(fileSuffix)) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (forbidden.hasMatch(lines[i])) {
          offenders.add('${entity.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
  }
  return offenders;
}
