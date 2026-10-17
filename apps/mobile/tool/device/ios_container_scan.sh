#!/usr/bin/env bash
# T004 / ACC-09 iOS app-container inspection. Copies the app's
# Library/Application Support (dataset directory) from a DEVELOPMENT-signed
# build (devicectl needs get-task-allow; App Store / TestFlight builds cannot
# be copied: inspect those through a backup, ios_backup_inspect.sh), then
# runs the stock-sqlite3 plaintext-client check and the pattern scan.
# Run the T004 suite first with the dataset kept:
#   flutter test integration_test/privacy_storage_test.dart -d <id> \
#     --dart-define=T004_KEEP_DATASET=true
# Usage: tool/device/ios_container_scan.sh <device-id>
source "$(dirname "$0")/ios_lib.sh"

izk_setup_ios_tools
izk_evidence_dir ios-container
izk_ios_device "${1:-}"

copy="${IZK_EVIDENCE}/container"
mkdir -p "${copy}"
xcrun devicectl device copy from --device "${IZK_IOS_DEVICE}" \
  --domain-type appDataContainer --domain-identifier "${IZK_BUNDLE_ID}" \
  --source "Library/Application Support" --destination "${copy}" \
  >"${IZK_EVIDENCE}/copy.log" 2>&1 ||
  izk_die "copy failed: is a development-signed build installed and the device unlocked? (copy.log)"
find "${copy}" -type f -exec ls -l {} \; >"${IZK_EVIDENCE}/copied_files.txt"
dataset="$(find "${copy}" -type d -name izakat_dataset | head -n 1)"
[[ -n "${dataset}" ]] || izk_die "no izakat_dataset directory in the copy"
izk_check_dataset_copy "${dataset}"
izk_result MANUAL marker "inspect ${dataset}/dataset.marker: only format/ID/generation/alias/state"
