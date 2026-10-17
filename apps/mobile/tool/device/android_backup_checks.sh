#!/usr/bin/env bash
# T004 / ACC-09 backup exclusion on Android with the platform test
# transports (developer.android.com/identity/data/testingbackup):
#   1. cloud backup through LocalTransport: expect "Backup is not allowed";
#   2. device-to-device backup in D2D test mode: expect no path under
#      files/izakat_dataset and no shared_prefs file in the measured set;
#   3. device-transfer restore through LocalTransport (is_device_transfer):
#      after pm clear + restore, expect neither the dataset nor the
#      secure-storage preferences, but the control file restored.
# Needs a debuggable build with a kept dataset (run
# android_plaintext_client_check.sh --keep first, or the T004 test with
# --dart-define=T004_KEEP_DATASET=true). A real Google-account cloud backup
# and a real two-device transfer are manual steps (device-runbook.md).
# Usage: tool/device/android_backup_checks.sh [serial]
source "$(dirname "$0")/lib.sh"

izk_setup_android_tools
izk_android_device "${1:-}"
izk_evidence_dir android-backup
izk_android_record_device

control="files/t004_backup_control.txt"
izk_adb shell "run-as ${IZK_PACKAGE} sh -c 'echo izakat-backup-control > ${control}'" ||
  izk_die "run-as failed: install a debuggable build with a kept dataset first"
izk_adb shell run-as "${IZK_PACKAGE}" ls -R files shared_prefs >"${IZK_EVIDENCE}/before.txt" 2>&1 || true
grep -q "ledger.db" "${IZK_EVIDENCE}/before.txt" ||
  izk_die "no kept dataset on the device (files/izakat_dataset/ledger.db missing)"

original_transport="$(izk_adb shell bmgr list transports | tr -d '\r' | awk '/^ *\*/ { print $2 }')"
izk_log "current transport: ${original_transport:-unknown}"

# 1. Cloud backup (LocalTransport).
izk_adb shell bmgr enable true >/dev/null
izk_adb shell bmgr transport com.android.localtransport/.LocalTransport >"${IZK_EVIDENCE}/transport_local.txt" 2>&1
izk_adb shell settings put secure backup_local_transport_parameters "is_encrypted=true"
izk_adb shell bmgr backupnow "${IZK_PACKAGE}" | tr -d '\r' >"${IZK_EVIDENCE}/cloud_backup.txt" 2>&1 || true
if grep -q "Backup is not allowed" "${IZK_EVIDENCE}/cloud_backup.txt"; then
  izk_result PASS cloudBackup "Backup is not allowed"
else
  izk_result FAIL cloudBackup "$(tr '\n' ' ' <"${IZK_EVIDENCE}/cloud_backup.txt" | cut -c1-200)"
fi

# 2. Device-to-device backup in D2D test mode (measures included paths).
izk_adb logcat -c
izk_adb shell settings put secure backup_enable_d2d_test_mode 1
izk_adb shell bmgr transport com.google.android.gms/.backup.migrate.service.D2dTransport \
  >"${IZK_EVIDENCE}/transport_d2d.txt" 2>&1 || true
izk_adb shell bmgr init com.google.android.gms/.backup.migrate.service.D2dTransport >/dev/null 2>&1 || true
izk_adb shell bmgr backupnow "${IZK_PACKAGE}" | tr -d '\r' >"${IZK_EVIDENCE}/d2d_backup.txt" 2>&1 || true
izk_adb logcat -d >"${IZK_EVIDENCE}/d2d_logcat.txt"
grep -i "FullBackup_native" "${IZK_EVIDENCE}/d2d_logcat.txt" >"${IZK_EVIDENCE}/d2d_measured.txt" || true
if grep -q "D2dTransport" "${IZK_EVIDENCE}/transport_d2d.txt" && ! grep -qi "unknown\|not found" "${IZK_EVIDENCE}/transport_d2d.txt"; then
  if grep -E -q "izakat_dataset|shared_prefs/FlutterSecure" "${IZK_EVIDENCE}/d2d_measured.txt"; then
    izk_result FAIL d2dBackup "dataset or secure-storage prefs in the D2D set"
  else
    izk_result PASS d2dBackup "no dataset or secure-storage prefs in the measured D2D set"
  fi
else
  izk_result MANUAL d2dBackup "GMS D2dTransport unavailable on this device: use the manual two-device transfer"
fi
izk_adb shell settings put secure backup_enable_d2d_test_mode 0

# 3. Device-transfer restore through LocalTransport.
izk_adb shell bmgr transport com.android.localtransport/.LocalTransport >/dev/null 2>&1
izk_adb shell settings put secure backup_local_transport_parameters "is_device_transfer=true"
izk_adb shell run-as "${IZK_PACKAGE}" rm -rf app_flutter >/dev/null 2>&1 || true
izk_adb shell bmgr backupnow "${IZK_PACKAGE}" | tr -d '\r' >"${IZK_EVIDENCE}/transfer_backup.txt" 2>&1 || true
izk_adb shell pm clear "${IZK_PACKAGE}" >/dev/null
izk_adb shell bmgr restore 1 "${IZK_PACKAGE}" | tr -d '\r' >"${IZK_EVIDENCE}/transfer_restore.txt" 2>&1 || true
izk_adb shell run-as "${IZK_PACKAGE}" ls -R files shared_prefs >"${IZK_EVIDENCE}/after_restore.txt" 2>&1 || true
if grep -E -q "ledger.db|dataset.marker|FlutterSecure" "${IZK_EVIDENCE}/after_restore.txt"; then
  izk_result FAIL transferRestore "dataset or secure-storage prefs restored"
elif grep -q "t004_backup_control.txt" "${IZK_EVIDENCE}/after_restore.txt"; then
  izk_result PASS transferRestore "only non-dataset files restored (control file present)"
else
  izk_result MANUAL transferRestore "control file not restored either: check transfer_*.txt (quota or transport)"
fi
izk_adb shell settings delete secure backup_local_transport_parameters >/dev/null 2>&1 || true
if [[ -n "${original_transport}" ]]; then
  izk_adb shell bmgr transport "${original_transport}" >/dev/null 2>&1 || true
fi
