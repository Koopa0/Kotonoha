#!/usr/bin/env bash
# Isolated persistence, corrupt-JSON recovery, and failed-save retry probe.
set -euo pipefail
cd "$(dirname "$0")/.."

probe=test/repositories/study_progress_repository_test.dart
if [[ ! -f $probe ]]; then
  echo "BLOCKED: $probe is missing" >&2
  exit 1
fi
if [[ ${KOTONOHA_RUN_OS_PARTIAL:-} != 1 ]]; then
  echo "BLOCKED: KOTONOHA_RUN_OS_PARTIAL=1 is required; refusing a skipped no-op" >&2
  exit 1
fi

mkdir -p build/ci
report=build/ci/os_partial.jsonl
rm -f "$report"

set +e
flutter test "$probe" \
  --reporter expanded \
  --file-reporter "json:$report"
flutter_status=$?
python3 tool/require_flutter_test_report.py \
  --report "$report" \
  --min-passed 2 \
  --forbid-skip \
  --require-name 'StudyProgressRepository persists, recovers from corrupt JSON, and retries failed saves' \
  --require-name 'SettingsRepository persists theme and speed preferences'
report_status=$?
set -e
if ((flutter_status != 0 || report_status != 0)); then
  exit 1
fi
