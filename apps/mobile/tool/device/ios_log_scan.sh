#!/usr/bin/env bash
# T004 / ACC-09 iOS log scan. Captures the device log while you run the
# suites or the app, then scans it for the non-financial scan patterns.
# Uses idevicesyslog (libimobiledevice) when installed; otherwise collects a
# log archive with `sudo log collect --device-udid` (prompts for the macOS
# password) and exports the Runner process with `log show`.
# Usage: tool/device/ios_log_scan.sh <udid> <seconds>
source "$(dirname "$0")/lib.sh"

udid="${1:-}"
seconds="${2:-300}"
[[ -n "${udid}" ]] || izk_die "usage: ios_log_scan.sh <udid> <seconds> (udid from xcrun xctrace list devices)"
izk_evidence_dir ios-log
log_file="${IZK_EVIDENCE}/device.log"
if command -v idevicesyslog >/dev/null 2>&1; then
  izk_log "capturing ${seconds}s with idevicesyslog: run the suites/app now"
  idevicesyslog -u "${udid}" >"${log_file}" 2>&1 &
  pid=$!
  sleep "${seconds}"
  kill "${pid}" 2>/dev/null || true
else
  [[ -x /usr/bin/log ]] || izk_die "/usr/bin/log not found"
  izk_log "run the suites/app now; collecting the last ${seconds}s afterwards"
  printf 'Press Enter when the run has finished. '
  read -r _
  sudo /usr/bin/log collect --device-udid "${udid}" --last "${seconds}s" \
    --output "${IZK_EVIDENCE}/device.logarchive" ||
    izk_die "log collect failed (needs a paired, unlocked device and admin rights)"
  /usr/bin/log show --archive "${IZK_EVIDENCE}/device.logarchive" --style compact \
    --predicate 'process == "Runner"' >"${log_file}"
fi
grep -c "mode=" "${log_file}" >"${IZK_EVIDENCE}/mode_lines.txt" || true
izk_result MANUAL coverage "$(cat "${IZK_EVIDENCE}/mode_lines.txt") 'mode=' lines (each suite prints one; 0 means the capture missed the run)"
izk_scan_file "${log_file}" devicelog
