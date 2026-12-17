// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:kotonoha/domain/models/app_settings.dart';
import 'package:kotonoha/domain/models/study_progress.dart';

/// Decoded backup payload verified via SHA-256 digest.
class BackupPayload {
  const BackupPayload({
    required this.progress,
    required this.settings,
    required this.exportedAt,
  });

  final StudyProgress progress;
  final AppSettings settings;
  final DateTime exportedAt;
}

/// Pure codec for single-file Kotonoha progress backup & restore with checksum.
abstract final class ProgressBackupCodec {
  static const String schemaId = 'kotonoha-study-backup';

  static String encode({
    required StudyProgress progress,
    required AppSettings settings,
    required DateTime exportedAt,
  }) {
    final data = <String, Object?>{
      'progress': progress.toJson(),
      'settings': settings.toJson(),
      'exportedAt': exportedAt.toIso8601String(),
    };
    final canonical = jsonEncode(data);
    final digest = sha256.convert(utf8.encode(canonical)).toString();
    final envelope = <String, Object?>{
      'schema': schemaId,
      'sha256': digest,
      'data': data,
    };
    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  /// Returns `null` if [raw] is not valid JSON, wrong schema, or checksum fails.
  static BackupPayload? tryDecode(String raw, {required DateTime fallbackNow}) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) return null;
      if (decoded['schema'] != schemaId) return null;
      final expectedDigest = decoded['sha256'];
      final data = decoded['data'];
      if (expectedDigest is! String || data is! Map<String, Object?>) {
        return null;
      }
      final actualDigest = sha256
          .convert(utf8.encode(jsonEncode(data)))
          .toString();
      if (actualDigest != expectedDigest) return null;

      final rawProgress = data['progress'];
      final rawSettings = data['settings'];
      if (rawProgress is! Map<String, Object?>) return null;
      final progress = StudyProgress.fromJson(
        rawProgress,
        fallbackNow: fallbackNow,
      );
      final settings = rawSettings is Map<String, Object?>
          ? AppSettings.fromJson(rawSettings)
          : const AppSettings();
      final exportedAtRaw = data['exportedAt'];
      final exportedAt = exportedAtRaw is String
          ? (DateTime.tryParse(exportedAtRaw) ?? fallbackNow)
          : fallbackNow;

      return BackupPayload(
        progress: progress,
        settings: settings,
        exportedAt: exportedAt,
      );
    } catch (_) {
      return null;
    }
  }
}
