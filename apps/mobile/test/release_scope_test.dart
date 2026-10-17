// T035 scope and "no hidden dependencies" checks over the shipped sources:
// product wording in every ARB string and route name, the non-dev package
// closure, the release Android manifest and network imports in lib/.
// Host-only (reads the repository); runs with `flutter test`.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// No obligation status, eligibility claim or account/login wording.
final RegExp _forbiddenWording = RegExp(
  r'nisab|hawl|haul|zakat due|is due|due date|eligib|login|log in|sign in|'
  r'sign up|password|account login|นิศอบ|นิสาบ|ฮาวล์|ฮัวล์|ถึงกำหนด|ครบรอบ|'
  r'เข้าสู่ระบบ|รหัสผ่าน|สมัครสมาชิก|มีสิทธิ์',
  caseSensitive: false,
);

/// Package names that would mean a network, analytics, crash-reporting,
/// remote-auth or backend client in the shipped closure.
final RegExp _forbiddenPackage = RegExp(
  r'^(http|http2|dio|chopper|retrofit|graphql.*|grpc|web_socket.*|'
  r'socket_io.*|firebase.*|cloud_.*|google_sign_in.*|sign_in_with_.*|'
  r'.*analytics.*|.*crashlytics.*|sentry.*|bugsnag.*|datadog.*|amplitude.*|'
  r'mixpanel.*|segment.*|supabase.*|gotrue|postgrest|realtime_client|'
  r'appwrite|parse_server.*|connectivity_plus.*|url_launcher.*|webview.*|'
  r'oauth.*|openid.*|flutter_appauth.*|local_auth.*|in_app_purchase.*|'
  r'onesignal.*|.*_messaging|.*push.*)$',
);

/// The authorized direct runtime dependencies (toolchain.md).
const Set<String> _authorizedDirect = {
  'flutter',
  'flutter_localizations',
  'drift',
  'sqlite3',
  'flutter_secure_storage',
  'path_provider',
  'path',
  'intl',
};

String _code(File file) => file
    .readAsLinesSync()
    .where((line) => !line.trimLeft().startsWith('//'))
    .join('\n');

void main() {
  test('no ARB string or route uses obligation, eligibility or login '
      'wording', () {
    for (final name in ['app_en.arb', 'app_th.arb']) {
      final arb = jsonDecode(
        File('lib/l10n/$name').readAsStringSync(),
      ) as Map<String, Object?>;
      for (final entry in arb.entries) {
        if (entry.key.startsWith('@')) continue;
        expect(
          _forbiddenWording.hasMatch(entry.value! as String),
          isFalse,
          reason: '$name ${entry.key}',
        );
        expect(_forbiddenWording.hasMatch(entry.key), isFalse, reason: name);
      }
    }
    final routes = RegExp(r"'(/[^']*)'")
        .allMatches(_code(File('lib/app/routes.dart')));
    expect(routes, isNotEmpty);
    for (final route in routes) {
      expect(
        _forbiddenWording.hasMatch(route.group(1)!.replaceAll('/', ' ')),
        isFalse,
        reason: route.group(1),
      );
    }
  });

  test('the shipped package closure has no network, analytics or auth '
      'client', () async {
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    final dart = flutterRoot == null
        ? 'dart'
        : '$flutterRoot${Platform.pathSeparator}bin'
              '${Platform.pathSeparator}dart';
    final result = await Process.run(dart, [
      'pub',
      'deps',
      '--no-dev',
      '--style=list',
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final lines = LineSplitter.split(result.stdout as String).toList();
    final names = {
      for (final line in lines)
        if (line.startsWith('- ')) line.substring(2).split(' ').first,
    };
    expect(names, contains('drift'));
    for (final name in names) {
      expect(_forbiddenPackage.hasMatch(name), isFalse, reason: name);
    }
    final direct = <String>{};
    var inDirect = false;
    for (final line in lines) {
      if (line == 'dependencies:') {
        inDirect = true;
      } else if (line.isNotEmpty &&
          !line.startsWith('-') &&
          !line.startsWith(' ')) {
        inDirect = false;
      } else if (inDirect && line.startsWith('- ')) {
        direct.add(line.substring(2).split(' ').first);
      }
    }
    expect(direct, _authorizedDirect);
  });

  test('the release Android manifest requests no network permission', () {
    final main = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(main, isNot(contains('android.permission.INTERNET')));
    expect(main, isNot(contains('ACCESS_NETWORK_STATE')));
    expect(main, contains('android:allowBackup="false"'));
    // Only the debug and profile tooling manifests may add INTERNET.
    for (final dir in Directory('android/app/src').listSync()) {
      final manifest = File('${dir.path}/AndroidManifest.xml');
      if (!manifest.existsSync()) continue;
      final name = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (manifest.readAsStringSync().contains('permission.INTERNET')) {
        expect({'debug', 'profile'}, contains(name), reason: manifest.path);
      }
    }
  });

  test('lib/ opens no sockets and imports no network client', () {
    final banned = RegExp(
      r'package:http\b|package:dio|dart:html|HttpClient|HttpServer|'
      r'\bSocket\b|RawSocket|WebSocket|SecureSocket|InternetAddress|'
      r'Uri\.https?\(|NetworkImage|Image\.network|'
      r'firebase|analytics|crashlytics|sentry|supabase',
    );
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    expect(files, isNotEmpty);
    for (final file in files) {
      expect(banned.hasMatch(_code(file)), isFalse, reason: file.path);
    }
  });
}
