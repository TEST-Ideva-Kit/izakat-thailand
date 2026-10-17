#!/usr/bin/env bash
# T038 performance probe (profile build) on any connected device: Android
# serial or iOS device ID from `flutter devices`. Extracts the PERF lines
# (timings and counts only) into perf.jsonl.
# Usage: tool/device/perf_probe_run.sh <flutter-device-id> [label]
source "$(dirname "$0")/lib.sh"

[[ $# -ge 1 ]] || izk_die "usage: perf_probe_run.sh <flutter-device-id> [label]"
device="$1"
label="${2:-perf}"
izk_setup_flutter
izk_evidence_dir "${label}"
(cd "${IZK_APP_DIR}" && flutter devices) >"${IZK_EVIDENCE}/devices.txt" 2>&1 || true
grep -q -- "${device}" "${IZK_EVIDENCE}/devices.txt" || izk_die "device ${device} not listed by flutter devices"
grep -- "${device}" "${IZK_EVIDENCE}/devices.txt" >"${IZK_EVIDENCE}/device.txt"
if command -v adb >/dev/null 2>&1 && adb -s "${device}" get-state >/dev/null 2>&1; then
  ANDROID_SERIAL="${device}"
  export ANDROID_SERIAL
  izk_android_record_device
fi
(cd "${IZK_APP_DIR}" && git rev-parse HEAD 2>/dev/null || true) >"${IZK_EVIDENCE}/commit.txt"
(cd "${IZK_APP_DIR}" && flutter --version) >"${IZK_EVIDENCE}/flutter_version.txt" 2>&1

izk_log "profile run of the performance probe (about 1-3 minutes)"
if izk_flutter_drive "${device}" integration_test/ledger_performance_test.dart \
  "${IZK_EVIDENCE}/perf.log"; then
  izk_result PASS perfProbe "completed"
else
  izk_result FAIL perfProbe "see perf.log"
fi
grep -o 'PERF {.*}' "${IZK_EVIDENCE}/perf.log" | sed 's/^PERF //' >"${IZK_EVIDENCE}/perf.jsonl" || true
izk_log "$(wc -l <"${IZK_EVIDENCE}/perf.jsonl" | tr -d ' ') PERF lines in perf.jsonl"
