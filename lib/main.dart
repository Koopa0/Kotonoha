// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:kotonoha/app.dart';
import 'package:kotonoha/data/repositories/curriculum_repository.dart';
import 'package:kotonoha/data/repositories/settings_repository.dart';
import 'package:kotonoha/data/repositories/study_progress_repository.dart';
import 'package:kotonoha/data/services/asset_curriculum_loader.dart';
import 'package:kotonoha/data/services/external_link_service.dart';
import 'package:kotonoha/data/services/file_picker_snapshot_port.dart';
import 'package:kotonoha/data/services/preferences_service.dart';
import 'package:kotonoha/data/services/snapshot_file_port.dart';
import 'package:kotonoha/data/services/speech_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await bootstrap());
}

/// Composition root shared by [main], widget smoke tests, and integration tests.
Future<Widget> bootstrap({
  PreferencesService? prefs,
  CurriculumLoader? curriculumLoader,
  CurriculumRepository? curriculum,
  StudyProgressRepository? progress,
  SettingsRepository? settings,
  SpeechService? speech,
  SnapshotFilePort? snapshotFiles,
  ExternalLinkService? externalLinks,
  DateTime Function()? clock,
}) async {
  final resolvedPrefs = prefs ?? await PreferencesService.create();
  final resolvedCurriculum =
      curriculum ??
      await LocalCurriculumRepository.load(
        curriculumLoader ?? AssetCurriculumLoader(),
      );
  final resolvedProgress =
      progress ??
      await LocalStudyProgressRepository.load(
        resolvedPrefs,
        now: clock?.call(),
      );
  final resolvedSettings =
      settings ?? await LocalSettingsRepository.load(resolvedPrefs);
  final resolvedSpeech = speech ?? await FlutterTtsSpeechService.create();
  await resolvedSpeech.setRate(resolvedSettings.settings.speechSpeed.ttsRate);
  final resolvedFiles = snapshotFiles ?? FilePickerSnapshotPort();
  final resolvedLinks = externalLinks ?? const UrlLauncherExternalLinkService();

  return MultiProvider(
    providers: [
      Provider<CurriculumRepository>.value(value: resolvedCurriculum),
      ChangeNotifierProvider<StudyProgressRepository>.value(
        value: resolvedProgress,
      ),
      ChangeNotifierProvider<SettingsRepository>.value(value: resolvedSettings),
      Provider<SpeechService>.value(value: resolvedSpeech),
      Provider<SnapshotFilePort>.value(value: resolvedFiles),
      Provider<ExternalLinkService>.value(value: resolvedLinks),
    ],
    child: KotonohaApp(clock: clock),
  );
}
