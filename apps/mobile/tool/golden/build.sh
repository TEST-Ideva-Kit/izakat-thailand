#!/bin/bash
# Build a standalone, offline Android evaluator without changing the ledger app.
set -eu
cd "$(dirname "$0")/../.."
export PATH="$PWD/../../.tooling/flutter/bin:$PATH"
export JAVA_HOME="${GOLDEN_JAVA_HOME:-/Applications/Android Studio.app/Contents/jbr/Contents/Home}"
work=$(mktemp -d "${TMPDIR:-/tmp}/izakat-golden.XXXXXXXX")
echo "Workspace $work"
rsync -a --exclude=key.properties --exclude='*.jks' --exclude='*.keystore' --exclude=.gradle --exclude=.kotlin --exclude=build --exclude=.cxx android lib assets pubspec.yaml pubspec.lock l10n.yaml "$work/"
mkdir -p "$work/tool"
cp -R tool/golden "$work/tool/"
cd "$work"
cp tool/golden/MainActivity.kt android/app/src/main/kotlin/com/jaizakat/app/MainActivity.kt
python3 - <<'PY'
from pathlib import Path
for name in ['backup_rules','data_extraction_rules']:
 p=Path('android/app/src/main/res/xml/'+name+'.xml')
 p.write_text(p.read_text().replace('path="izakat_dataset"', 'path="."'))
for file, before, after in [
 ('android/app/build.gradle.kts','applicationId = "com.jaizakat.app"','applicationId = "com.jaizakat.app.golden"'),
 ('android/app/src/main/AndroidManifest.xml','android:label="JaiZakat"','android:label="JaiZakat Golden Set"'),
]:
 p=Path(file)
 s=p.read_text()
 assert s.count(before)==1
 p.write_text(s.replace(before,after))
PY
cat >android/app/src/debug/AndroidManifest.xml <<'XML'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" xmlns:tools="http://schemas.android.com/tools">
  <uses-permission android:name="android.permission.INTERNET" tools:node="remove"/>
</manifest>
XML
flutter pub get --offline
cd android
./gradlew :app:assembleDebug --offline --console=plain -Ptarget-platform=android-arm64 -Ptarget="$work/tool/golden/main.dart"
echo "$work/build/app/outputs/flutter-apk/app-debug.apk"
