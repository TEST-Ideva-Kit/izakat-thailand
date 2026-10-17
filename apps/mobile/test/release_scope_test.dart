// T035 scope and "no hidden dependencies" checks over the shipped sources:
// product wording in every ARB string and route name, the non-dev package
// closure, the release Android manifest and network imports in lib/.
//
// 004 T015 (D-13) deliberately narrows the 002 wording rule for the Zakat
// planning feature only (plan.md, "Release-scope test update"):
//  1. every ARB key outside the `zakatPlanning` namespace, its value and
//     every route still fail on [_forbiddenWording];
//  2. `zakatPlanning` values may use only [_planningTerms] from it;
//  3. no `zakatPlanning` value makes an obligation claim, except the three
//     label keys, which must equal their approved texts exactly;
//  4. both ARB files contain the three labels;
//  5. outside lib/features/zakat/presentation/, no Dart file uses a
//     `zakatPlanning` getter except the two entry-tile keys on the overview;
//  6. every planning screen is built with PlanningScaffold, which renders
//     ProvisionalBanner;
//  7. every /zakat-planning route maps to a screen in that directory.
// The checks are pure functions so that a negative self-check can prove
// each matcher rejects an injected sample. Host-only (reads the
// repository); runs with `flutter test`.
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

/// The planning subset of [_forbiddenWording], allowed only inside the
/// `zakatPlanning` ARB namespace (D-13).
final RegExp _planningTerms = RegExp(
  r'nisab|hawl|haul|นิศอบ|นิสาบ|ฮาวล์|ฮัวล์|ครบรอบ',
  caseSensitive: false,
);

/// Obligation, settlement or certification claims. The Thai list is fixed
/// by 004 T015 and awaits the native reviewer (T026,
/// specs/004-zakat-planning/validation/thai-string-review.md).
final RegExp _obligationClaims = RegExp(
  r'you owe|owed|must pay|pay now|settled|accepted by|certified|obligation|'
  r'คุณต้องจ่าย|ต้องจ่าย|ต้องชำระ|ค้างจ่าย|ค้างชำระ|จ่ายทันที|ชำระทันที|'
  r'จ่ายครบ|ชำระครบ|ได้รับการยอมรับ|ได้รับการรับรอง|รับรองแล้ว|ภาระ|หนี้',
  caseSensitive: false,
);

const String _namespace = 'zakatPlanning';

/// The three label keys and their approved texts (plan.md, "Presentation
/// and wording"). The Thai texts are pending native review (T026).
const Map<String, Map<String, String>> _labels = {
  'app_en.arb': {
    'zakatPlanningSelectedScopeLabel':
        'Based on the assets and amounts you selected.',
    'zakatPlanningProvisionalLabel':
        'Provisional planning estimate — not a ruling and not a certified '
        'obligation.',
    'zakatPlanningUnapprovedPolicyLabel':
        "Policy {policyId}: not approved by a qualified Shafi'i reviewer.",
  },
  'app_th.arb': {
    'zakatPlanningSelectedScopeLabel': 'อิงจากทรัพย์สินและจำนวนเงินที่คุณเลือก',
    'zakatPlanningProvisionalLabel':
        'ประมาณการเพื่อการวางแผนแบบชั่วคราว — ไม่ใช่คำวินิจฉัยทางศาสนา '
        'และไม่ใช่ภาระที่ได้รับการรับรอง',
    'zakatPlanningUnapprovedPolicyLabel': 'นโยบาย {policyId}: ยังไม่ได้รับการอนุมัติจากผู้ทรงคุณวุฒิในมัซฮับชาฟิอี',
  },
};

/// The only `zakatPlanning` getters allowed outside planning presentation,
/// and the one file allowed to use them.
const Set<String> _entryTileGetters = {
  'zakatPlanningEntryTitle',
  'zakatPlanningEntrySubtitle',
};
const String _entryTileFile =
    'lib/features/ledger/presentation/overview_screen.dart';
const String _planningPresentation = 'lib/features/zakat/presentation/';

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

/// Messages of one ARB file (no `@` metadata).
Map<String, String> _arb(String name) => {
  for (final e in (jsonDecode(
    File('lib/l10n/$name').readAsStringSync(),
  ) as Map<String, Object?>).entries)
    if (!e.key.startsWith('@')) e.key: e.value! as String,
};

const List<String> _arbFiles = ['app_en.arb', 'app_th.arb'];

/// Rules 1 to 4 over the ARB messages of each file ([requireLabels]
/// false checks rules 1 to 3 only, for a subset of the messages).
List<String> _wordingViolations(
  Map<String, Map<String, String>> arbs, {
  bool requireLabels = true,
}) {
  final violations = <String>[];
  for (final MapEntry(key: file, value: messages) in arbs.entries) {
    final labels = _labels[file] ?? const <String, String>{};
    for (final MapEntry(:key, :value) in messages.entries) {
      if (!key.startsWith(_namespace)) {
        // Rule 1: the 002 rule, unchanged.
        if (_forbiddenWording.hasMatch(value)) {
          violations.add('$file $key: forbidden wording');
        }
        if (_forbiddenWording.hasMatch(key)) {
          violations.add('$file $key: forbidden key name');
        }
        continue;
      }
      // Rule 2: only the planning terms are allowed in the namespace.
      if (_forbiddenWording.hasMatch(value.replaceAll(_planningTerms, ' '))) {
        violations.add('$file $key: non-planning forbidden wording');
      }
      if (_forbiddenWording.hasMatch(key.replaceAll(_planningTerms, ' '))) {
        violations.add('$file $key: forbidden key name');
      }
      // Rule 3: no obligation claim; the labels are exact.
      final approved = labels[key];
      if (approved != null) {
        if (value != approved) violations.add('$file $key: label text');
      } else if (_obligationClaims.hasMatch(value)) {
        violations.add('$file $key: obligation claim');
      }
    }
    // Rule 4: the three labels are present.
    for (final key in requireLabels ? labels.keys : const <String>[]) {
      if ((messages[key] ?? '').trim().isEmpty) {
        violations.add('$file $key: missing label');
      }
    }
  }
  return violations;
}

/// Rule 1 for route names.
List<String> _routeWordingViolations(String routesCode) => [
  for (final route in RegExp(r"'(/[^']*)'").allMatches(routesCode))
    if (_forbiddenWording.hasMatch(route.group(1)!.replaceAll('/', ' ')))
      'route ${route.group(1)}',
];

/// Rule 5 over Dart files under lib/ (path to code without comments) and
/// the ARB messages of the two entry-tile keys.
List<String> _getterViolations(
  Map<String, String> files,
  Map<String, Map<String, String>> arbs,
) {
  final getter = RegExp(r'\.(zakatPlanning[A-Za-z0-9_]*)');
  final violations = <String>[];
  for (final MapEntry(key: path, value: code) in files.entries) {
    // The generated localization classes define the getters.
    if (path.startsWith('lib/l10n/') ||
        path.startsWith(_planningPresentation)) {
      continue;
    }
    for (final match in getter.allMatches(code)) {
      final name = match.group(1)!;
      if (path == _entryTileFile && _entryTileGetters.contains(name)) {
        continue;
      }
      violations.add('$path uses $name');
    }
  }
  for (final MapEntry(key: file, value: messages) in arbs.entries) {
    for (final key in _entryTileGetters) {
      if (_planningTerms.hasMatch(messages[key] ?? '')) {
        violations.add('$file $key: planning term on the ledger overview');
      }
    }
  }
  return violations;
}

/// Rules 6 and 7 over the planning presentation files (file name to code)
/// and routes.dart.
List<String> _screenViolations(
  Map<String, String> presentation,
  String routesCode,
) {
  final violations = <String>[];
  final screens = {
    for (final e in presentation.entries)
      if (e.key.endsWith('_screen.dart')) e.key: e.value,
  };
  if (screens.isEmpty) violations.add('no planning screen');
  final directScaffold = RegExp(r'(^|[^A-Za-z0-9_])Scaffold\(');
  for (final MapEntry(key: name, value: code) in screens.entries) {
    if (!code.contains('PlanningScaffold(')) {
      violations.add('$name: no PlanningScaffold');
    }
    if (directScaffold.hasMatch(code)) {
      violations.add('$name: direct Scaffold');
    }
  }
  if (!(presentation['planning_scaffold.dart'] ?? '').contains(
    'ProvisionalBanner(',
  )) {
    violations.add('planning_scaffold.dart: no ProvisionalBanner');
  }
  final screenClasses = {
    for (final code in screens.values)
      for (final m in RegExp(
        r'class (\w+) extends State(?:less|ful)Widget',
      ).allMatches(code))
        m.group(1)!,
  };
  final built = {
    for (final m in RegExp(
      r'AppRoutes\.(\w+)(?:\s+when[^=]*)?\s*=>\s*page\(\s*\(\w*\)\s*=>\s*'
      r'(\w+)\(',
    ).allMatches(routesCode))
      m.group(1)!: m.group(2)!,
  };
  final planningRoutes = RegExp(
    r"static const (\w+) = '(/zakat-planning[^']*)';",
  ).allMatches(routesCode);
  if (planningRoutes.isEmpty) violations.add('no /zakat-planning route');
  for (final route in planningRoutes) {
    final screen = built[route.group(1)!];
    if (screen == null || !screenClasses.contains(screen)) {
      violations.add('route ${route.group(2)} -> $screen');
    }
  }
  return violations;
}

Map<String, String> _planningPresentationFiles() => {
  for (final f in Directory(_planningPresentation).listSync().whereType<File>())
    if (f.path.endsWith('.dart')) f.uri.pathSegments.last: _code(f),
};

Map<String, String> _libFiles() => {
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
    if (f.path.endsWith('.dart')) f.path.replaceAll(r'\', '/'): _code(f),
};

void main() {
  final arbs = {for (final name in _arbFiles) name: _arb(name)};
  final routesCode = _code(File('lib/app/routes.dart'));

  test('no ARB string or route uses obligation, eligibility or login '
      'wording outside the zakatPlanning namespace (rule 1)', () {
    final outside = {
      for (final e in arbs.entries)
        e.key: {
          for (final m in e.value.entries)
            if (!m.key.startsWith(_namespace)) m.key: m.value,
        },
    };
    expect(outside.values.every((m) => m.isNotEmpty), isTrue);
    expect(_wordingViolations(outside, requireLabels: false), isEmpty);
    expect(RegExp(r"'(/[^']*)'").allMatches(routesCode), isNotEmpty);
    expect(_routeWordingViolations(routesCode), isEmpty);
  });

  test('the zakatPlanning namespace uses only planning terms, makes no '
      'obligation claim and carries the exact labels (rules 2 to 4)', () {
    for (final file in _arbFiles) {
      expect(
        arbs[file]!.keys.where((k) => k.startsWith(_namespace)),
        isNotEmpty,
        reason: file,
      );
      for (final MapEntry(:key, :value) in _labels[file]!.entries) {
        expect(arbs[file]![key], value, reason: '$file $key');
      }
    }
    expect(_wordingViolations(arbs), isEmpty);
  });

  test('zakatPlanning getters are used only by planning presentation and '
      'the overview entry tile (rule 5)', () {
    expect(_getterViolations(_libFiles(), arbs), isEmpty);
  });

  test('every planning screen renders the provisional banner and every '
      '/zakat-planning route maps to one (rules 6 and 7)', () {
    expect(
      _screenViolations(_planningPresentationFiles(), routesCode),
      isEmpty,
    );
  });

  group('negative self-checks: the matchers reject injected samples', () {
    Map<String, Map<String, String>> withMessage(
      String file,
      String key,
      String value,
    ) => {
      for (final e in arbs.entries)
        e.key: {...e.value, if (e.key == file) key: value},
    };

    test('a planning term in a non-planning key', () {
      expect(
        _wordingViolations(withMessage('app_en.arb', 'ledgerSample', 'Nisab')),
        ['app_en.arb ledgerSample: forbidden wording'],
      );
      expect(
        _wordingViolations(withMessage('app_th.arb', 'ledgerSample', 'ฮาวล์')),
        ['app_th.arb ledgerSample: forbidden wording'],
      );
    });

    test('other forbidden wording inside the namespace', () {
      for (final sample in [
        'Zakat due today',
        'Is due',
        'Eligible',
        'ถึงกำหนด',
      ]) {
        expect(
          _wordingViolations(
            withMessage('app_en.arb', 'zakatPlanningSample', sample),
          ),
          ['app_en.arb zakatPlanningSample: non-planning forbidden wording'],
          reason: sample,
        );
      }
    });

    test('an obligation claim inside the namespace', () {
      for (final (file, sample) in [
        ('app_en.arb', 'You owe 10,000.00 THB'),
        ('app_en.arb', 'Zakat settled'),
        ('app_th.arb', 'คุณต้องจ่ายซะกาต'),
        ('app_th.arb', 'ชำระครบแล้ว'),
      ]) {
        expect(
          _wordingViolations(withMessage(file, 'zakatPlanningSample', sample)),
          ['$file zakatPlanningSample: obligation claim'],
          reason: sample,
        );
      }
    });

    test('a changed or missing label', () {
      expect(
        _wordingViolations(
          withMessage(
            'app_en.arb',
            'zakatPlanningProvisionalLabel',
            'A certified obligation.',
          ),
        ),
        ['app_en.arb zakatPlanningProvisionalLabel: label text'],
      );
      final missing = {
        for (final e in arbs.entries)
          e.key: {...e.value}..remove('zakatPlanningSelectedScopeLabel'),
      };
      expect(_wordingViolations(missing), [
        'app_en.arb zakatPlanningSelectedScopeLabel: missing label',
        'app_th.arb zakatPlanningSelectedScopeLabel: missing label',
      ]);
    });

    test('a planning getter used from a ledger screen', () {
      expect(
        _getterViolations({
          'lib/features/ledger/presentation/history_screen.dart':
              'Text(l10n.zakatPlanningTimelineTitle)',
          _entryTileFile: 'Text(l10n.zakatPlanningProvisionalLabel)',
        }, arbs),
        [
          'lib/features/ledger/presentation/history_screen.dart uses '
              'zakatPlanningTimelineTitle',
          '$_entryTileFile uses zakatPlanningProvisionalLabel',
        ],
      );
      expect(
        _getterViolations(
          const {},
          withMessage('app_en.arb', 'zakatPlanningEntryTitle', 'Hawl status'),
        ),
        [
          'app_en.arb zakatPlanningEntryTitle: planning term on the ledger '
              'overview',
        ],
      );
    });

    test('a planning screen without the scaffold, and an unmapped route', () {
      final files = _planningPresentationFiles();
      expect(
        _screenViolations({
          ...files,
          'sample_screen.dart':
              'class SampleScreen extends StatelessWidget { '
              'Widget build(c) => Scaffold(); }',
        }, routesCode),
        [
          'sample_screen.dart: no PlanningScaffold',
          'sample_screen.dart: direct Scaffold',
        ],
      );
      expect(
        _screenViolations(
          files,
          "$routesCode\nstatic const sample = '/zakat-planning/sample';",
        ),
        ['route /zakat-planning/sample -> null'],
      );
      expect(_routeWordingViolations("'/zakat-planning/hawl'"), [
        'route /zakat-planning/hawl',
      ]);
    });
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
