#!/usr/bin/env bash
# T035 automated device run on one Android target (emulator or phone), in
# airplane mode:
#   1. every integration test in DEBUG (`flutter test -d`);
#   2. every integration test in PROFILE (`flutter drive --profile`);
#   3. the lifecycle journey one phase per process, with an OS force-stop
#      (`am force-stop`) between phases, in debug and in profile.
# Airplane mode is restored to its previous state at the end. Synthetic
# data only; results go to an evidence folder outside the repository.
# `flutter drive` uninstalls the app when it finishes unless told to keep
# it running, which would delete the dataset between phases, so profile
# phases pass --keep-app-running (then the app is force-stopped).
# Usage: tool/device/android_t035_suites.sh [serial] [all|lifecycle]
source "$(dirname "$0")/lib.sh"

izk_setup_android_tools
izk_android_device "${1:-}"
only="${2:-all}"
izk_evidence_dir android-t035
izk_android_record_device

suites=(
  ledger_lifecycle_test
  story_1_setup_test
  story_2_entries_test
  story_3_transfers_test
  story_4_observations_test
  story_5_corrections_test
  encrypted_storage_test
  privacy_storage_test
  dataset_deletion_test
  ledger_fault_injection_test
  ledger_performance_test
)

previous_airplane="$(izk_adb shell settings get global airplane_mode_on | tr -d '\r')"
restore_airplane() {
  if [[ "${previous_airplane}" == "0" ]]; then
    izk_adb shell cmd connectivity airplane-mode disable >/dev/null 2>&1 || true
  fi
}
trap restore_airplane EXIT
izk_adb shell cmd connectivity airplane-mode enable
sleep 3
izk_result PASS airplaneMode \
  "airplane_mode_on=$(izk_adb shell settings get global airplane_mode_on | tr -d '\r')"

passed_line() { grep -oE '\+[0-9]+: All tests passed' "$1" | tail -n 1; }

[[ "${only}" == "lifecycle" ]] && suites=()

for suite in "${suites[@]+"${suites[@]}"}"; do
  log="${IZK_EVIDENCE}/debug_${suite}.log"
  izk_log "debug run: ${suite}"
  if (cd "${IZK_APP_DIR}" &&
    flutter test "integration_test/${suite}.dart" -d "${ANDROID_SERIAL}") \
    >"${log}" 2>&1; then
    izk_result PASS "debug:${suite}" "$(passed_line "${log}")"
  else
    izk_result FAIL "debug:${suite}" "see debug_${suite}.log"
  fi
done

for suite in "${suites[@]+"${suites[@]}"}"; do
  log="${IZK_EVIDENCE}/profile_${suite}.log"
  izk_log "profile run: ${suite}"
  if izk_flutter_drive "${ANDROID_SERIAL}" "integration_test/${suite}.dart" \
    "${log}"; then
    izk_result PASS "profile:${suite}" "$(passed_line "${log}")"
  else
    izk_result FAIL "profile:${suite}" "see profile_${suite}.log"
  fi
done

# Phases 1-5, then 6 (final check and clean-up), each in its own process
# with the app force-stopped in between; the app is not uninstalled.
for mode in debug profile; do
  for phase in 1 2 3 4 5 6; do
    log="${IZK_EVIDENCE}/lifecycle_${mode}_phase${phase}.log"
    izk_log "lifecycle ${mode} phase ${phase}"
    status=0
    if [[ "${mode}" == "debug" ]]; then
      (cd "${IZK_APP_DIR}" &&
        flutter test integration_test/ledger_lifecycle_test.dart \
          -d "${ANDROID_SERIAL}" --no-uninstall \
          --dart-define=IZK_LIFECYCLE_PHASE="${phase}") >"${log}" 2>&1 ||
        status=$?
    else
      izk_flutter_drive "${ANDROID_SERIAL}" \
        integration_test/ledger_lifecycle_test.dart "${log}" \
        --keep-app-running \
        --dart-define=IZK_LIFECYCLE_PHASE="${phase}" || status=$?
    fi
    izk_adb shell am force-stop "${IZK_PACKAGE}"
    if [[ "${status}" == "0" ]]; then
      izk_result PASS "lifecycle:${mode}:phase${phase}" \
        "$(passed_line "${log}"); then am force-stop"
    else
      izk_result FAIL "lifecycle:${mode}:phase${phase}" "see $(basename "${log}")"
      break
    fi
  done
done

izk_log "done: ${IZK_EVIDENCE}/results.tsv"
