#!/usr/bin/env bash
# T021 / ACC-08 real process death mid-commit on an iOS device. Same probe
# and checks as android_kill_mid_commit.sh: a profile build parks at the
# fault point (IZK-AT:<point> in the flutter drive output), this script
# sends SIGKILL to the Runner process with devicectl, then a verify run
# checks integrity, old-or-new state and receipt-first retry.
# Needs a development-signed build (flutter drive installs it).
# Usage: tool/device/ios_kill_mid_commit.sh <device-id> [scenario:point ...]
source "$(dirname "$0")/ios_lib.sh"

device="${1:-}"
shift || true
cases=("$@")
if [[ "${#cases[@]}" == "0" ]]; then
  for scenario in insert edit void; do
    for point in beforeWrite betweenLegs beforeReceipt afterReceiptBeforeCommit afterCommitBeforeAck; do
      cases+=("${scenario}:${point}")
    done
  done
fi

izk_setup_ios_tools
izk_evidence_dir ios-kill-mid-commit
izk_ios_device "${device}"
probe="tool/device/probes/kill_mid_commit_probe_test.dart"

runner_pid() {
  xcrun devicectl device info processes --device "${IZK_IOS_DEVICE}" 2>/dev/null |
    awk '/Runner\.app\/Runner/ { print $1; exit }'
}

for item in "${cases[@]}"; do
  scenario="${item%%:*}"
  point="${item##*:}"
  label="${scenario}-${point}"
  izk_log "arming ${label}"
  izk_flutter_drive "${IZK_IOS_DEVICE}" "${probe}" "${IZK_EVIDENCE}/${label}-arm.log" \
    --dart-define=IZK_PHASE=arm --dart-define="IZK_SCENARIO=${scenario}" \
    --dart-define="IZK_POINT=${point}" &
  drive_pid=$!
  waited=0
  until grep -q -F "IZK-AT:${point}" "${IZK_EVIDENCE}/${label}-arm.log" 2>/dev/null; do
    sleep 2
    waited=$((waited + 2))
    if ((waited > 900)); then break; fi
  done
  pid="$(runner_pid)"
  if [[ -z "${pid}" ]] || ! grep -q -F "IZK-AT:${point}" "${IZK_EVIDENCE}/${label}-arm.log"; then
    izk_result FAIL "${label}" "fault point not reached or Runner pid not found"
    kill "${drive_pid}" 2>/dev/null || true
    wait "${drive_pid}" 2>/dev/null || true
    continue
  fi
  xcrun devicectl device process signal --device "${IZK_IOS_DEVICE}" \
    --pid "${pid}" --signal SIGKILL >"${IZK_EVIDENCE}/${label}-kill.txt" 2>&1 ||
    izk_result FAIL "${label}-kill" "signal failed (see ${label}-kill.txt)"
  sleep 3
  kill "${drive_pid}" 2>/dev/null || true
  wait "${drive_pid}" 2>/dev/null || true

  izk_log "verifying ${label}"
  izk_flutter_drive "${IZK_IOS_DEVICE}" "${probe}" "${IZK_EVIDENCE}/${label}-verify.log" \
    --dart-define=IZK_PHASE=verify --dart-define="IZK_SCENARIO=${scenario}" \
    --dart-define="IZK_POINT=${point}" || true
  if grep -q "IZK-VERIFY PASS" "${IZK_EVIDENCE}/${label}-verify.log"; then
    izk_result PASS "${label}" "$(grep -o 'IZK-VERIFY PASS.*' "${IZK_EVIDENCE}/${label}-verify.log" | head -n 1)"
  else
    izk_result FAIL "${label}" "verification failed (see ${label}-verify.log)"
  fi
done
