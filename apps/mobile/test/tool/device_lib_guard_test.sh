#!/usr/bin/env bash
# Checks that the device scripts refuse the owner's package ids on a
# physical device and allow them on an emulator. adb is mocked.
set -euo pipefail

test_dir="$(cd "$(dirname "$0")" && pwd)"
lib="${test_dir}/../../tool/device/lib.sh"

run_guard() {
  # run_guard <qemu-prop> <package>
  MOCK_QEMU="$1" PKG="$2" LIB="${lib}" bash -c '
    source "${LIB}"
    IZK_PACKAGE="${PKG}"
    ANDROID_SERIAL=mock
    izk_adb() { [[ "$*" == "shell getprop ro.kernel.qemu" ]] && printf "%s\r\n" "${MOCK_QEMU}"; }
    izk_refuse_owner_phone
  ' 2>/dev/null
}

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

run_guard "" com.jaizakat.app && fail "physical device allowed com.jaizakat.app"
run_guard "0" com.izakat.mobile && fail "physical device allowed com.izakat.mobile"
run_guard "1" com.jaizakat.app || fail "emulator refused com.jaizakat.app"
run_guard "" com.jaizakat.app.devicecheck || fail "physical device refused a test package id"
printf 'PASS device_lib_guard_test\n'
