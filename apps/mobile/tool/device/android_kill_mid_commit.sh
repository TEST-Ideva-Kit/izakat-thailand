#!/usr/bin/env bash
# T021 / ACC-08 real process death mid-commit on an Android device.
# For each scenario:point, a profile build of
# tool/device/probes/kill_mid_commit_probe_test.dart seeds a probe dataset
# (platform secure storage, app-private files), submits the command and
# parks at the fault point printing IZK-AT:<point>; this script then kills
# the app process with `am force-stop` (the system kills the process with
# SIGKILL; no Dart or SQLite code runs). A second profile run reopens the
# dataset with the production opener and checks integrity, old-or-new state
# and receipt-first retry (IZK-VERIFY PASS), then deletes the probe dataset.
# Usage: tool/device/android_kill_mid_commit.sh [serial] [scenario:point ...]
#   default: insert|edit|void x beforeWrite|betweenLegs|beforeReceipt|
#            afterReceiptBeforeCommit|afterCommitBeforeAck (15 cases)
source "$(dirname "$0")/lib.sh"

serial=""
cases=()
for arg in "$@"; do
  case "${arg}" in
    *:*) cases+=("${arg}") ;;
    *) serial="${arg}" ;;
  esac
done
if [[ "${#cases[@]}" == "0" ]]; then
  for scenario in insert edit void; do
    for point in beforeWrite betweenLegs beforeReceipt afterReceiptBeforeCommit afterCommitBeforeAck; do
      cases+=("${scenario}:${point}")
    done
  done
fi

izk_setup_android_tools
izk_android_device "${serial}"
izk_evidence_dir android-kill-mid-commit
izk_android_record_device

probe="tool/device/probes/kill_mid_commit_probe_test.dart"

# wait_for_marker <file> <pattern> <seconds>
wait_for_marker() {
  local file="$1" pattern="$2" seconds="$3" waited=0
  while ((waited < seconds)); do
    if izk_adb logcat -d 2>/dev/null | grep -q -F -- "${pattern}"; then
      return 0
    fi
    if grep -q -F -- "${pattern}" "${file}" 2>/dev/null; then
      return 0
    fi
    sleep 2
    waited=$((waited + 2))
  done
  return 1
}

for item in "${cases[@]}"; do
  scenario="${item%%:*}"
  point="${item##*:}"
  label="${scenario}-${point}"
  izk_log "arming ${label}"
  izk_adb logcat -c
  izk_flutter_drive "${ANDROID_SERIAL}" "${probe}" "${IZK_EVIDENCE}/${label}-arm.log" \
    --dart-define=IZK_PHASE=arm --dart-define="IZK_SCENARIO=${scenario}" \
    --dart-define="IZK_POINT=${point}" &
  drive_pid=$!
  if wait_for_marker "${IZK_EVIDENCE}/${label}-arm.log" "IZK-AT:${point}" 900; then
    izk_adb shell am force-stop "${IZK_PACKAGE}"
    izk_log "killed at ${point}"
  else
    izk_result FAIL "${label}" "fault point never reached (see ${label}-arm.log)"
    kill "${drive_pid}" 2>/dev/null || true
    wait "${drive_pid}" 2>/dev/null || true
    continue
  fi
  sleep 3
  kill "${drive_pid}" 2>/dev/null || true
  wait "${drive_pid}" 2>/dev/null || true
  izk_adb logcat -d >"${IZK_EVIDENCE}/${label}-arm-logcat.txt"

  izk_log "verifying ${label}"
  izk_flutter_drive "${ANDROID_SERIAL}" "${probe}" "${IZK_EVIDENCE}/${label}-verify.log" \
    --dart-define=IZK_PHASE=verify --dart-define="IZK_SCENARIO=${scenario}" \
    --dart-define="IZK_POINT=${point}" || true
  if grep -q "IZK-VERIFY PASS" "${IZK_EVIDENCE}/${label}-verify.log"; then
    izk_result PASS "${label}" "$(grep -o 'IZK-VERIFY PASS.*' "${IZK_EVIDENCE}/${label}-verify.log" | head -n 1)"
  else
    izk_result FAIL "${label}" "verification failed (see ${label}-verify.log)"
  fi
done

izk_adb logcat -d >"${IZK_EVIDENCE}/logcat_final.txt"
izk_scan_file "${IZK_EVIDENCE}/logcat_final.txt" logcat
