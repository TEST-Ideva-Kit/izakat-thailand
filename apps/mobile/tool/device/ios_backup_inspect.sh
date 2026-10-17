#!/usr/bin/env bash
# T004 / ACC-09 iOS backup exclusion (isExcludedFromBackup) check on a
# Finder/iTunes backup made AFTER the app created a dataset.
# Make an UNENCRYPTED local backup for this check (Finder > device >
# "Back up all of the data ... to this Mac", "Encrypt local backup" OFF);
# the backup lives in ~/Library/Application Support/MobileSync/Backup/<UDID>
# (Terminal needs Full Disk Access to read it).
# Expected: no file under Library/Application Support/izakat_dataset in the
# app's domain; the scan of the app's backed-up files finds no pattern.
# Usage: tool/device/ios_backup_inspect.sh <backup-dir>
source "$(dirname "$0")/lib.sh"

izk_require sqlite3
backup="${1:-}"
[[ -d "${backup}" ]] || izk_die "usage: ios_backup_inspect.sh <backup-dir> (MobileSync/Backup/<UDID>)"
izk_evidence_dir ios-backup
manifest="${backup}/Manifest.db"
[[ -f "${manifest}" ]] || izk_die "no Manifest.db in ${backup}"
if ! sqlite3 "${manifest}" "select count(*) from Files" >/dev/null 2>&1; then
  izk_die "Manifest.db unreadable: the backup is encrypted; make an unencrypted backup for this check"
fi
cp "${backup}/Info.plist" "${IZK_EVIDENCE}/Info.plist" 2>/dev/null || true
domain="AppDomain-${IZK_BUNDLE_ID}"
sqlite3 -separator $'\t' "${manifest}" \
  "select fileID, flags, relativePath from Files where domain = '${domain}' order by relativePath" \
  >"${IZK_EVIDENCE}/app_domain_files.tsv"
izk_result MANUAL appDomain "$(wc -l <"${IZK_EVIDENCE}/app_domain_files.tsv" | tr -d ' ') entries in ${domain}"
if [[ ! -s "${IZK_EVIDENCE}/app_domain_files.tsv" ]]; then
  izk_result MANUAL appDomain "no entries for the app: confirm the app was installed and the backup is complete"
fi
if grep -q "Library/Application Support/izakat_dataset" "${IZK_EVIDENCE}/app_domain_files.tsv"; then
  izk_result FAIL backupExclusion "dataset directory content present in the backup"
else
  izk_result PASS backupExclusion "no dataset file in the app's backup domain"
fi
while IFS=$'\t' read -r file_id flags path; do
  [[ "${flags}" == "1" ]] || continue
  stored="${backup}/${file_id:0:2}/${file_id}"
  [[ -f "${stored}" ]] || continue
  izk_scan_file "${stored}" "backup:${path}"
done <"${IZK_EVIDENCE}/app_domain_files.tsv"
