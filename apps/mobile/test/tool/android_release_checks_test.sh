#!/usr/bin/env bash
# Runs android_release_checks.sh against a mocked device. No Android SDK or
# physical device is needed: inaccessible /proc/net must hold the gate.
set -euo pipefail

test_dir="$(cd "$(dirname "$0")" && pwd)"
app_dir="$(cd "${test_dir}/../.." && pwd)"
source_script="${app_dir}/tool/device/android_release_checks.sh"
scratch="$(mktemp -d)"
trap 'rm -rf "${scratch}"' EXIT

mkdir -p "${scratch}/tool/device" "${scratch}/app/build/app/outputs/flutter-apk" "${scratch}/bin"
cp "${source_script}" "${scratch}/tool/device/android_release_checks.sh"
touch "${scratch}/app/build/app/outputs/flutter-apk/app-release.apk"

cat >"${scratch}/tool/device/lib.sh" <<'LIB'
set -euo pipefail
IZK_PACKAGE="com.izakat.mobile"
IZK_ACTIVITY="${IZK_PACKAGE}/.MainActivity"
IZK_APP_DIR="${TEST_ROOT}/app"
izk_setup_android_tools() { :; }
izk_android_device() { :; }
izk_evidence_dir() {
  IZK_EVIDENCE="${IZK_EVIDENCE_ROOT}/evidence"
  mkdir -p "${IZK_EVIDENCE}"
  printf 'status\tcheck\tdetail\n' >"${IZK_EVIDENCE}/results.tsv"
  export IZK_EVIDENCE
}
izk_android_record_device() { :; }
izk_log() { printf '%s\n' "$*"; }
izk_result() { printf '%s\t%s\t%s\n' "$1" "$2" "${3:-}" >>"${IZK_EVIDENCE}/results.tsv"; }
izk_die() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
izk_aapt2() { printf '%s/bin/aapt2' "${TEST_ROOT}"; }
izk_scan_file() { izk_result PASS "scan:$2" "0 hits"; }
izk_adb() {
  case "$*" in
    'shell pm list packages -U com.izakat.mobile') printf 'package:com.izakat.mobile uid:10001\n' ;;
    'shell cat /proc/net/tcp')
      if [[ "${MOCK_TCP:-unreadable}" == "malformed" ]]; then
        printf 'header\nmalformed\n'
      elif [[ "${MOCK_TCP:-unreadable}" == "valid" ]]; then
        printf 'sl local_address rem_address st tx_queue rx_queue tr tm->when retrnsmt uid timeout inode\n'
      elif [[ "${MOCK_TCP:-unreadable}" == "owned" ]]; then
        printf 'sl local_address rem_address st tx_queue rx_queue tr tm->when retrnsmt uid timeout inode\n0: a b c d e f 10001\n'
      else
        return 1
      fi
      ;;
    'shell cat /proc/net/'*) printf 'sl local_address rem_address st tx_queue rx_queue tr tm->when retrnsmt uid timeout inode\n' ;;
    'shell dumpsys window windows') printf 'com.izakat.mobile/.MainActivity\n  SECURE\n' ;;
    'exec-out screencap -p') printf 'png' ;;
    *) : ;;
  esac
}
LIB

cat >"${scratch}/bin/aapt2" <<'AAPT'
#!/usr/bin/env bash
case "$2" in
  permissions) exit 0 ;;
  xmltree) printf 'allowBackup\n=false\nfullBackupContent\ndataExtractionRules\n';;
  badging) printf "minSdkVersion:'24'\ntargetSdkVersion:'36'\n" ;;
esac
AAPT
chmod +x "${scratch}/bin/aapt2"

run_check() {
  local mode="$1" description="$2"
  local evidence="${scratch}/${mode}"
  set +e
  TEST_ROOT="${scratch}" IZK_EVIDENCE_ROOT="${evidence}" MOCK_TCP="${mode}" \
    bash "${scratch}/tool/device/android_release_checks.sh" --skip-build >"${scratch}/${mode}.log" 2>&1
  local status=$?
  set -e
  if [[ "${status}" == "0" ]]; then
    printf 'expected %s to fail the release gate\n' "${description}" >&2
    exit 1
  fi
  grep -q $'^FAIL\tsockets\t' "${evidence}/evidence/results.tsv"
}

run_check unreadable 'inaccessible /proc/net'
run_check malformed 'malformed /proc/net'
run_check owned 'app-owned socket'

pending_evidence="${scratch}/valid"
set +e
TEST_ROOT="${scratch}" IZK_EVIDENCE_ROOT="${pending_evidence}" MOCK_TCP=valid \
  bash "${scratch}/tool/device/android_release_checks.sh" --skip-build >"${scratch}/valid.log" 2>&1
pending_status=$?
set -e
[[ "${pending_status}" == "2" ]]
grep -q '2 MANUAL check(s) pending' "${scratch}/valid.log"
! grep -q $'^FAIL\t' "${pending_evidence}/evidence/results.tsv"
