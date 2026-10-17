#!/usr/bin/env bash
# T003 locked-key behaviour on Android. The dataset key has no
# user-authentication requirement, so Android has no "locked key" state
# while the app runs. The relevant locked state is credential-encrypted (CE)
# storage before the first unlock after a reboot: the app is not
# direct-boot aware, so it must not start, and must not create an empty
# dataset, until the user unlocks. Interactive.
# Usage: tool/device/android_before_first_unlock.sh [serial]
source "$(dirname "$0")/lib.sh"

izk_setup_android_tools
izk_android_device "${1:-}"
izk_evidence_dir android-before-first-unlock
izk_android_record_device

izk_adb shell run-as "${IZK_PACKAGE}" ls files/izakat_dataset >"${IZK_EVIDENCE}/before_reboot.txt" 2>&1 ||
  izk_log "run-as unavailable (release build): skipping the file listing"
izk_log "rebooting; DO NOT unlock the device until asked"
izk_adb reboot
izk_adb wait-for-device
until [[ "$(izk_adb shell getprop sys.boot_completed | tr -d '\r')" == "1" ]]; do sleep 2; done
izk_adb shell getprop vold.decrypt >"${IZK_EVIDENCE}/vold.txt" 2>&1 || true
izk_adb shell dumpsys user | tr -d '\r' >"${IZK_EVIDENCE}/users_locked.txt"
izk_adb logcat -c
izk_adb shell am start -W -n "${IZK_ACTIVITY}" | tr -d '\r' >"${IZK_EVIDENCE}/start_locked.txt" 2>&1 || true
sleep 5
izk_adb shell pidof "${IZK_PACKAGE}" >"${IZK_EVIDENCE}/pid_locked.txt" 2>&1 || true
if [[ -s "${IZK_EVIDENCE}/pid_locked.txt" ]]; then
  izk_result FAIL beforeUnlock "app process running before first unlock"
else
  izk_result PASS beforeUnlock "no app process before first unlock"
fi
printf 'Unlock the device now, then press Enter. '
read -r _
izk_adb shell am start -W -n "${IZK_ACTIVITY}" | tr -d '\r' >"${IZK_EVIDENCE}/start_unlocked.txt" 2>&1 || true
izk_adb shell run-as "${IZK_PACKAGE}" ls files/izakat_dataset >"${IZK_EVIDENCE}/after_unlock.txt" 2>&1 || true
izk_adb logcat -d >"${IZK_EVIDENCE}/logcat.txt"
izk_scan_file "${IZK_EVIDENCE}/logcat.txt" logcat
izk_result MANUAL afterUnlock "app shows the existing dataset (not setup/empty); compare before_reboot.txt and after_unlock.txt"
