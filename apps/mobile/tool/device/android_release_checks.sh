#!/usr/bin/env bash
# T004 / ACC-09 release-build checks on an Android device:
#   - release APK: permissions (no INTERNET), allowBackup=false, backup and
#     data-extraction rules, no directBootAware, minSdk;
#   - installed release app: sockets owned by its uid, FLAG_SECURE on the
#     window, black screenshot and recents thumbnail;
#   - logcat scan for the non-financial scan patterns.
# Usage: tool/device/android_release_checks.sh [serial] [--skip-build]
# Evidence: $IZK_EVIDENCE_ROOT/<timestamp>-android-release/
source "$(dirname "$0")/lib.sh"

serial=""
skip_build=0
for arg in "$@"; do
  case "${arg}" in
    --skip-build) skip_build=1 ;;
    *) serial="${arg}" ;;
  esac
done

izk_setup_android_tools
izk_android_device "${serial}"
izk_evidence_dir android-release
izk_android_record_device

apk="${IZK_APP_DIR}/build/app/outputs/flutter-apk/app-release.apk"
if [[ "${skip_build}" == "0" ]]; then
  izk_log "building release APK"
  (cd "${IZK_APP_DIR}" && flutter build apk --release) >"${IZK_EVIDENCE}/build.log" 2>&1 ||
    izk_die "release build failed (see build.log)"
  izk_log "building release app bundle (Google Play testing)"
  (cd "${IZK_APP_DIR}" && flutter build appbundle --release) >>"${IZK_EVIDENCE}/build.log" 2>&1 ||
    izk_die "release app bundle build failed (see build.log)"
  shasum -a 256 "${IZK_APP_DIR}/build/app/outputs/bundle/release/app-release.aab" >"${IZK_EVIDENCE}/aab.sha256"
fi
[[ -f "${apk}" ]] || izk_die "missing ${apk}"
shasum -a 256 "${apk}" >"${IZK_EVIDENCE}/apk.sha256"

aapt2="$(izk_aapt2)"
"${aapt2}" dump permissions "${apk}" >"${IZK_EVIDENCE}/permissions.txt"
"${aapt2}" dump xmltree --file AndroidManifest.xml "${apk}" >"${IZK_EVIDENCE}/manifest.txt"
"${aapt2}" dump badging "${apk}" >"${IZK_EVIDENCE}/badging.txt"

if grep -q "android.permission.INTERNET" "${IZK_EVIDENCE}/permissions.txt"; then
  izk_result FAIL permissions "INTERNET permission present in release"
else
  izk_result PASS permissions "no INTERNET permission"
fi
if grep -A1 "allowBackup" "${IZK_EVIDENCE}/manifest.txt" | grep -q "=false"; then
  izk_result PASS allowBackup "allowBackup=false"
else
  izk_result FAIL allowBackup "allowBackup not false"
fi
for rule in fullBackupContent dataExtractionRules; do
  if grep -q "${rule}" "${IZK_EVIDENCE}/manifest.txt"; then
    izk_result PASS "${rule}" "declared"
  else
    izk_result FAIL "${rule}" "missing"
  fi
done
if grep -E -q "directBootAware\([^)]*\)=(true|0xffffffff)" "${IZK_EVIDENCE}/manifest.txt"; then
  izk_result FAIL directBootAware "app is direct-boot aware (runs before first unlock)"
else
  izk_result PASS directBootAware "not direct-boot aware"
fi
grep -E "^(minSdkVersion|targetSdkVersion)" "${IZK_EVIDENCE}/badging.txt" >"${IZK_EVIDENCE}/sdk.txt" || true
izk_result MANUAL minSdk "$(tr '\n' ' ' <"${IZK_EVIDENCE}/sdk.txt")(compare with the min-OS device)"

izk_log "installing release APK"
izk_adb install -r "${apk}" >"${IZK_EVIDENCE}/install.log" 2>&1 || izk_die "install failed"
izk_adb logcat -c
izk_adb shell am force-stop "${IZK_PACKAGE}"
izk_adb shell am start -W -n "${IZK_ACTIVITY}" >"${IZK_EVIDENCE}/launch.txt" 2>&1
sleep 5

uid="$(izk_adb shell pm list packages -U "${IZK_PACKAGE}" | tr -d '\r' | awk -v pkg="package:${IZK_PACKAGE}" '$1 == pkg { sub("uid:", "", $2); print $2; exit }')"
[[ -n "${uid}" ]] || izk_die "could not read the app uid"
sockets=0
socket_error=""
for table in tcp tcp6 udp udp6; do
  table_file="${IZK_EVIDENCE}/proc_net_${table}.txt"
  if ! izk_adb shell cat "/proc/net/${table}" | tr -d '\r' >"${table_file}"; then
    socket_error="could not read /proc/net/${table}"
    break
  fi
  if ! owned="$(awk -v uid="${uid}" '
    NR == 1 { if (NF < 8) exit 1; next }
    NF < 8 { exit 1 }
    $8 == uid { count++ }
    END { if (NR == 0) exit 1; print count + 0 }
  ' "${table_file}")"; then
    socket_error="malformed /proc/net/${table}"
    break
  fi
  sockets=$((sockets + owned))
done
if [[ -n "${socket_error}" ]]; then
  izk_result FAIL sockets "${socket_error}; socket gate is inconclusive"
elif [[ "${sockets}" == "0" ]]; then
  izk_result PASS sockets "0 sockets for uid ${uid}"
else
  izk_result FAIL sockets "${sockets} sockets for uid ${uid}"
fi

izk_adb shell dumpsys window windows | tr -d '\r' >"${IZK_EVIDENCE}/windows.txt"
if grep -A3 "${IZK_PACKAGE}/.*MainActivity" "${IZK_EVIDENCE}/windows.txt" | grep -q "SECURE"; then
  izk_result PASS flagSecure "MainActivity window has FLAG_SECURE"
else
  izk_result FAIL flagSecure "FLAG_SECURE not found on MainActivity window"
fi

izk_adb exec-out screencap -p >"${IZK_EVIDENCE}/foreground.png" || true
izk_adb shell input keyevent KEYCODE_APP_SWITCH
sleep 2
izk_adb exec-out screencap -p >"${IZK_EVIDENCE}/recents.png" || true
izk_adb shell input keyevent KEYCODE_HOME
izk_result MANUAL screenshots "inspect foreground.png (expect black) and recents.png (app tile black)"

izk_adb logcat -d >"${IZK_EVIDENCE}/logcat.txt"
izk_scan_file "${IZK_EVIDENCE}/logcat.txt" logcat
failures="$(awk '$1 == "FAIL" { count++ } END { print count + 0 }' "${IZK_EVIDENCE}/results.tsv")"
manuals="$(awk '$1 == "MANUAL" { count++ } END { print count + 0 }' "${IZK_EVIDENCE}/results.tsv")"
if [[ "${failures}" != "0" ]]; then
  izk_log "failed: ${failures} FAIL rows; ${manuals} MANUAL check(s) pending; see results.tsv"
  exit 1
fi
if [[ "${manuals}" != "0" ]]; then
  izk_log "no FAIL rows; ${manuals} MANUAL check(s) pending; see results.tsv"
  exit 2
else
  izk_log "passed: no FAIL or MANUAL rows; see results.tsv"
fi
