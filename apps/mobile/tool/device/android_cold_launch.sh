#!/usr/bin/env bash
# ACC-14 / T038 dashboard cold launches of an installed RELEASE build on
# Android: force-stop, then `am start -W` (TotalTime = launch to first
# frame), N times, with a screen recording of each launch for manual
# "interactive with balances, filters and review state" timing.
# The first-frame time is a lower bound: the protocol counts launch to
# interactive dashboard, read from the recordings (frame-accurate).
# Usage: tool/device/android_cold_launch.sh [serial] [runs=10] [--no-record]
source "$(dirname "$0")/lib.sh"

serial=""
runs=10
record=1
for arg in "$@"; do
  case "${arg}" in
    --no-record) record=0 ;;
    '' | *[!0-9]*) serial="${arg}" ;;
    *) runs="${arg}" ;;
  esac
done

izk_setup_android_tools
izk_android_device "${serial}"
izk_evidence_dir android-cold-launch
izk_android_record_device
izk_adb shell pm list packages "${IZK_PACKAGE}" | grep -q "${IZK_PACKAGE}" ||
  izk_die "install the release build with a dataset first (see device-runbook.md, T038)"
izk_adb shell dumpsys package "${IZK_PACKAGE}" | grep -q "DEBUGGABLE" &&
  izk_result MANUAL buildType "installed build is DEBUGGABLE: use a release build for acceptance"

printf 'run\tTotalTime_ms\tWaitTime_ms\n' >"${IZK_EVIDENCE}/launches.tsv"
for ((run = 1; run <= runs; run++)); do
  izk_adb shell am force-stop "${IZK_PACKAGE}"
  sleep 3
  if [[ "${record}" == "1" ]]; then
    izk_adb shell screenrecord --time-limit 8 "/sdcard/izk_launch_${run}.mp4" &
    rec_pid=$!
    sleep 1
  fi
  izk_adb shell am start -W -n "${IZK_ACTIVITY}" | tr -d '\r' >"${IZK_EVIDENCE}/launch_${run}.txt"
  total="$(awk -F': ' '/TotalTime/ { print $2 }' "${IZK_EVIDENCE}/launch_${run}.txt")"
  wait_ms="$(awk -F': ' '/WaitTime/ { print $2 }' "${IZK_EVIDENCE}/launch_${run}.txt")"
  printf '%s\t%s\t%s\n' "${run}" "${total:-?}" "${wait_ms:-?}" >>"${IZK_EVIDENCE}/launches.tsv"
  if [[ "${record}" == "1" ]]; then
    wait "${rec_pid}" 2>/dev/null || true
    izk_adb pull "/sdcard/izk_launch_${run}.mp4" "${IZK_EVIDENCE}/launch_${run}.mp4" >/dev/null 2>&1 || true
    izk_adb shell rm -f "/sdcard/izk_launch_${run}.mp4"
  fi
  sleep 2
done
izk_adb shell am force-stop "${IZK_PACKAGE}"
max="$(awk 'NR > 1 && $2 ~ /^[0-9]+$/ { if ($2 > m) m = $2 } END { print m + 0 }' "${IZK_EVIDENCE}/launches.tsv")"
if ((max <= 2000)); then
  izk_result MANUAL coldLaunch "first frame max ${max} ms (<= 2000); confirm interactive time from the recordings"
else
  izk_result FAIL coldLaunch "first frame max ${max} ms > 2000"
fi
