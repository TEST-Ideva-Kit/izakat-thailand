#!/usr/bin/env bash
# iOS helpers on top of lib.sh. Source it. Needs Xcode 15+ (xcrun devicectl)
# on macOS; libimobiledevice (idevicesyslog, idevicebackup2) is optional.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

izk_setup_ios_tools() {
  [[ "$(uname -s)" == "Darwin" ]] || izk_die "iOS scripts need macOS with Xcode"
  izk_require xcrun sqlite3
  xcrun devicectl --version >/dev/null 2>&1 ||
    izk_die "xcrun devicectl unavailable (install Xcode 15 or later and run xcode-select)"
  izk_setup_flutter
}

# izk_ios_device <device-id>: checks devicectl knows the device; records it.
izk_ios_device() {
  local id="$1"
  [[ -n "${id}" ]] || izk_die "pass the device identifier from: xcrun devicectl list devices"
  xcrun devicectl list devices >"${IZK_EVIDENCE}/devices.txt" 2>&1 ||
    izk_die "devicectl could not list devices"
  grep -q -- "${id}" "${IZK_EVIDENCE}/devices.txt" || izk_die "device ${id} not connected/paired"
  IZK_IOS_DEVICE="${id}"
  export IZK_IOS_DEVICE
  xcrun devicectl device info details --device "${id}" \
    --json-output "${IZK_EVIDENCE}/device.json" >/dev/null 2>&1 ||
    izk_log "device details unavailable (unlock and trust the device)"
  izk_result MANUAL device "$(grep -- "${id}" "${IZK_EVIDENCE}/devices.txt" | tr -s ' ')"
}

# izk_check_dataset_copy <dir>: stock-sqlite3 and pattern checks over a
# copied dataset directory (same criteria as the Android client check).
izk_check_dataset_copy() {
  local dir="$1" db="$1/ledger.db" file
  [[ -f "${db}" ]] || izk_die "no ledger.db in ${dir}"
  if sqlite3 "${db}" ".tables" >"${IZK_EVIDENCE}/plain_client.txt" 2>&1; then
    izk_result FAIL plainClient "stock sqlite3 opened the database"
  else
    izk_result PASS plainClient "stock sqlite3: $(head -n 1 "${IZK_EVIDENCE}/plain_client.txt")"
  fi
  while IFS= read -r -d '' file; do
    izk_scan_file "${file}" "file:${file#"${dir}"/}"
    if strings "${file}" | grep -q "SQLite format 3"; then
      izk_result FAIL "header:${file#"${dir}"/}" "plaintext SQLite header"
    fi
  done < <(find "${dir}" -type f -print0)
}
