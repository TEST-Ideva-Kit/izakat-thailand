#!/usr/bin/env bash
# T004 plaintext-client check on Android. Creates a real encrypted dataset
# in the production location with a DEBUG build (run-as needs a debuggable
# app; the cipher, file format and storage code are the same in every build
# mode), pulls the dataset directory and the secure-storage preferences,
# then checks them on the host with the stock (non-cipher) sqlite3 client:
#   - the database is not readable ("file is not a database");
#   - no plaintext SQLite header, table name or scan pattern in any file;
#   - no 64-hex run (plaintext key) in the secure-storage preferences.
# Finally clears the app's data on the device (pm clear).
# Usage: tool/device/android_plaintext_client_check.sh [serial] [--keep]
source "$(dirname "$0")/lib.sh"

serial=""
keep=0
for arg in "$@"; do
  case "${arg}" in
    --keep) keep=1 ;;
    *) serial="${arg}" ;;
  esac
done

izk_setup_android_tools
izk_require sqlite3 tar
izk_android_device "${serial}"
izk_evidence_dir android-plaintext-client
izk_android_record_device

izk_log "creating a kept synthetic dataset (debug build)"
(cd "${IZK_APP_DIR}" && flutter test integration_test/privacy_storage_test.dart \
  -d "${ANDROID_SERIAL}" --dart-define=T004_KEEP_DATASET=true) \
  >"${IZK_EVIDENCE}/privacy_storage_debug.log" 2>&1 ||
  izk_die "privacy_storage_test failed (see privacy_storage_debug.log)"

pulled="${IZK_EVIDENCE}/pulled"
mkdir -p "${pulled}"
izk_adb exec-out run-as "${IZK_PACKAGE}" tar -cf - files/izakat_dataset shared_prefs \
  >"${IZK_EVIDENCE}/app_files.tar" 2>"${IZK_EVIDENCE}/pull.err" ||
  izk_die "pull failed: is the installed app a debuggable build? (see pull.err)"
tar -xf "${IZK_EVIDENCE}/app_files.tar" -C "${pulled}"
find "${pulled}" -type f -exec ls -l {} \; >"${IZK_EVIDENCE}/pulled_files.txt"

db="${pulled}/files/izakat_dataset/ledger.db"
[[ -f "${db}" ]] || izk_die "no ledger.db was pulled"
if sqlite3 "${db}" ".tables" >"${IZK_EVIDENCE}/plain_client.txt" 2>&1; then
  izk_result FAIL plainClient "stock sqlite3 opened the database: $(head -c 200 "${IZK_EVIDENCE}/plain_client.txt")"
else
  izk_result PASS plainClient "stock sqlite3: $(head -n 1 "${IZK_EVIDENCE}/plain_client.txt")"
fi
if head -c 16 "${db}" | grep -q "SQLite format 3"; then
  izk_result FAIL header "plaintext SQLite header present"
else
  izk_result PASS header "page 1 is not a plaintext SQLite header"
fi

while IFS= read -r -d '' file; do
  izk_scan_file "${file}" "file:${file#"${pulled}"/}"
  if strings "${file}" | grep -q "SQLite format 3"; then
    izk_result FAIL "header:${file#"${pulled}"/}" "plaintext SQLite header"
  fi
done < <(find "${pulled}" -type f -print0)

if grep -E -r -q "[0-9a-f]{64}" "${pulled}/shared_prefs" 2>/dev/null; then
  izk_result FAIL keyPrefs "64-hex run in shared_prefs (possible plaintext key)"
else
  izk_result PASS keyPrefs "no 64-hex run in shared_prefs"
fi
cut -c1-200 "${pulled}/files/izakat_dataset/dataset.marker" >"${IZK_EVIDENCE}/marker.txt" 2>/dev/null || true
izk_result MANUAL marker "marker holds only format/ID/generation/alias/state: see marker.txt"

if [[ "${keep}" == "0" ]]; then
  izk_adb shell pm clear "${IZK_PACKAGE}" >"${IZK_EVIDENCE}/pm_clear.txt" 2>&1 || true
  izk_log "app data cleared on the device"
fi
