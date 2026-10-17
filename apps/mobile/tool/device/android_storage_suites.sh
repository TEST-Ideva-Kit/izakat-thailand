#!/usr/bin/env bash
# T003 / T004 / T005 / T020 / T021 storage suites on an Android device in
# PROFILE mode (AOT, asserts off; flutter drive cannot attach to release),
# then a logcat scan covering every run. The suites themselves scan the
# app-private files for runtime markers (privacy_storage_test).
# Usage: tool/device/android_storage_suites.sh [serial]
source "$(dirname "$0")/lib.sh"

izk_setup_android_tools
izk_android_device "${1:-}"
izk_evidence_dir android-storage
izk_android_record_device

izk_adb logcat -G 16M >/dev/null 2>&1 || true
izk_adb logcat -c
suites=(
  encrypted_storage_test
  privacy_storage_test
  dataset_deletion_test
  ledger_fault_injection_test
)
for suite in "${suites[@]}"; do
  izk_log "profile run: ${suite}"
  if izk_flutter_drive "${ANDROID_SERIAL}" "integration_test/${suite}.dart" \
    "${IZK_EVIDENCE}/${suite}.log"; then
    izk_result PASS "${suite}" "$(grep -oE '\+[0-9]+: All tests passed' "${IZK_EVIDENCE}/${suite}.log" | tail -n 1)"
  else
    izk_result FAIL "${suite}" "see ${suite}.log"
  fi
done

izk_adb logcat -d >"${IZK_EVIDENCE}/logcat.txt"
for mode_line in "T003 mode=profile" "T004 mode=profile" "T005 mode=profile" "T021 mode=profile"; do
  if grep -q "${mode_line}" "${IZK_EVIDENCE}/logcat.txt"; then
    izk_result PASS "coverage:${mode_line}" "present: the buffer covered the run"
  else
    izk_result FAIL "coverage:${mode_line}" "missing: logcat may not cover the run"
  fi
done
izk_scan_file "${IZK_EVIDENCE}/logcat.txt" logcat
grep -h "scanned=" "${IZK_EVIDENCE}"/privacy_storage_test.log >"${IZK_EVIDENCE}/file_scan_summary.txt" || true
izk_result MANUAL fileScan "$(tr '\n' ' ' <"${IZK_EVIDENCE}/file_scan_summary.txt")"
