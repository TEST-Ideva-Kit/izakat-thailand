// T035 scope and "no hidden dependencies" checks over the shipped sources:
// product wording in every ARB string and route name, the non-dev package
// closure, the release Android manifest and network imports in lib/.
//
// 004 T015 (D-13) deliberately narrows the 002 wording rule for the Zakat
// planning feature only (plan.md, "Release-scope test update"); hardened
// after the T024 independent review
// (specs/004-zakat-planning/validation/release-scope-change.md):
//  1. every ARB key outside the `zakatPlanning` namespace, its value and
//     every route still fail on [forbiddenWording]; no such value or route
//     makes an obligation claim ([obligationClaims]) except the pinned
//     negated disclaimers in [_negatedDisclaimers];
//  2. `zakatPlanning` values may use only [planningTerms] from it;
//  3. no `zakatPlanning` value makes an obligation claim, except the three
//     label keys, which must equal their approved texts exactly;
//  4. both ARB files contain the three labels;
//  5. outside lib/features/zakat/presentation/, no Dart file uses a
//     `zakatPlanning` getter except the two entry-tile keys on the overview,
//     and outside lib/features/zakat/ no Dart file but routes.dart imports
//     or exports planning presentation (URIs resolved, T024 round 2);
//  6. every planning screen's build returns PlanningScaffold, which renders
//     ProvisionalBanner;
//  7. every /zakat-planning route maps to a screen in that directory, and
//     every screen in that directory is built only by those routes;
//  8. the reports view of saved planning estimates (005, outside planning
//     presentation) opens with its own non-dismissible provisional banner
//     (T024 round 2).
// Values and routes are matched after [normalizeWording] (zero-width
// characters removed, whitespace and dash runs collapsed, the space
// between two Thai characters removed). The matchers live in
// test/support/scope_wording.dart, shared with the rendered-text checks
// of test/presentation/zakat_planning_test.dart and reports_test.dart;
// directives are resolved by test/support/dart_imports.dart, shared with
// the 003 test/zakat/policy_test.dart (G7). The checks are
// pure functions so that a negative self-check can prove each matcher
// rejects an injected sample. Host-only (reads the repository); runs with
// `flutter test`.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/dart_imports.dart';
import 'support/scope_wording.dart';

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

/// Values outside the namespace that match [obligationClaims] only because
/// they negate a claim ("does not decide what is zakatable"). Each is
/// pinned to its exact text, so any edit is checked again; the
/// justification for each is in release-scope-change.md (T024 finding 3).
const Map<String, Map<String, String>> _negatedDisclaimers = {
  'app_th.arb': {
    'noCalculationNotice':
        'หน้าบัญชีเงินบันทึกเฉพาะสิ่งที่คุณกรอก การวางแผนซะกาตเป็นเพียง'
        'การประมาณการชั่วคราว และไม่ได้ตัดสินว่าทรัพย์สินใดต้องจ่ายซะกาต',
    'selectionExplanation':
        'นี่เป็นการเลือกของคุณเอง ไม่ใช่การวินิจฉัยว่าทรัพย์สินใดต้องจ่ายซะกาต',
  },
};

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

/// The authorized direct runtime dependencies (toolchain.md). The last
/// four were approved by the user on 2026-10-22 (005
/// package-proposals.md): three platform adapters and the OCR spike's
/// ONNX Runtime binding (005 validation/ocr-spike.md).
const Set<String> _authorizedDirect = {
  'flutter',
  'flutter_localizations',
  'drift',
  'sqlite3',
  'flutter_secure_storage',
  'path_provider',
  'path',
  'intl',
  'image_picker',
  'file_selector',
  'share_plus',
  'flutter_onnxruntime',
};

/// Transitive packages whose names match [_forbiddenPackage] but which the
/// 2026-10-22 approval brings in, each allowed only while every package
/// that depends on it is in its set (005 validation/packages.md):
/// - `http`: declared by the two flutter.dev platform interfaces, which
///   import it only on the web (`dart.library.js_interop`) or not at all;
/// - `url_launcher_*`: share_plus's Linux, Windows and web fallbacks
///   (mailto). No Android or iOS url_launcher implementation may appear,
///   and lib/ may not import any of them.
const Map<String, Set<String>> _approvedTransitive = {
  'http': {
    'file_selector_platform_interface',
    'image_picker_platform_interface',
  },
  'url_launcher_platform_interface': {
    'share_plus',
    'url_launcher_linux',
    'url_launcher_web',
    'url_launcher_windows',
  },
  'url_launcher_linux': {'share_plus'},
  'url_launcher_web': {'share_plus'},
  'url_launcher_windows': {'share_plus'},
};

/// Packages of the `dart pub deps --style=list` output whose names match
/// [_forbiddenPackage] and are not allowed by [_approvedTransitive] for
/// their actual dependents.
List<String> _packageClosureViolations(List<String> lines) {
  final dependents = <String, Set<String>>{};
  final names = <String>{};
  String? current;
  for (final line in lines) {
    if (line.startsWith('- ')) {
      current = line.substring(2).split(' ').first;
      names.add(current);
    } else if (line.startsWith('  - ') && current != null) {
      dependents
          .putIfAbsent(line.substring(4).split(' ').first, () => {})
          .add(current);
    }
  }
  return [
    for (final name in names)
      if (_forbiddenPackage.hasMatch(name))
        if (_approvedTransitive[name] case final allowed?
            when allowed.containsAll(dependents[name] ?? const <String>{}))
          ...const <String>[]
        else
          '$name <- ${(dependents[name] ?? const <String>{}).toList()..sort()}',
  ];
}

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
    final disclaimers = _negatedDisclaimers[file] ?? const <String, String>{};
    for (final MapEntry(:key, :value) in messages.entries) {
      final text = normalizeWording(value);
      if (!key.startsWith(_namespace)) {
        // Rule 1: the 002 rule, and no obligation claim (T024 finding 3).
        if (forbiddenWording.hasMatch(text)) {
          violations.add('$file $key: forbidden wording');
        }
        if (forbiddenWording.hasMatch(key)) {
          violations.add('$file $key: forbidden key name');
        }
        if (obligationClaims.hasMatch(text) && disclaimers[key] != value) {
          violations.add('$file $key: obligation claim');
        }
        continue;
      }
      // Rule 2: only the planning terms are allowed in the namespace.
      if (forbiddenWording.hasMatch(text.replaceAll(planningTerms, ' '))) {
        violations.add('$file $key: non-planning forbidden wording');
      }
      if (forbiddenWording.hasMatch(key.replaceAll(planningTerms, ' '))) {
        violations.add('$file $key: forbidden key name');
      }
      // Rule 3: no obligation claim; the labels are exact.
      final approved = labels[key];
      if (approved != null) {
        if (value != approved) violations.add('$file $key: label text');
      } else if (obligationClaims.hasMatch(text)) {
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

/// A route name literal in routes.dart, single- or double-quoted.
final RegExp _routeLiteral = RegExp(r"""(['"])(/[^'"]*)\1""");

/// Rule 1 for route names: no forbidden wording and no obligation claim.
List<String> _routeWordingViolations(String routesCode) => [
  for (final route in _routeLiteral.allMatches(routesCode))
    if (normalizeWording(route.group(2)!.replaceAll('/', ' ')) case final name
        when forbiddenWording.hasMatch(name) || obligationClaims.hasMatch(name))
      'route ${route.group(2)}',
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
      if (planningTerms.hasMatch(normalizeWording(messages[key] ?? ''))) {
        violations.add('$file $key: planning term on the ledger overview');
      }
    }
  }
  return violations;
}

/// Rule 5 over imports (T024 round 2): no Dart file under lib/ outside
/// lib/features/zakat/, other than routes.dart, imports or exports a
/// planning presentation file, whatever the URI form.
List<String> _presentationImportViolations(Map<String, String> files) => [
  for (final MapEntry(key: path, value: code) in files.entries)
    if (!path.startsWith('lib/features/zakat/') &&
        path != 'lib/app/routes.dart')
      for (final directive in dartDirectives(path, code))
        if (directive.target case final target?
            when target.startsWith(_planningPresentation))
          '$path ${directive.keyword}s $target',
];

/// The body of the first class in [code] whose declaration matches
/// [header], without its outer braces, or null.
String? _classBody(String code, RegExp header) {
  final match = header.firstMatch(code);
  if (match == null) return null;
  final open = code.indexOf('{', match.end);
  if (open < 0) return null;
  var depth = 0;
  for (var i = open; i < code.length; i++) {
    if (code[i] == '{') depth++;
    if (code[i] == '}' && --depth == 0) return code.substring(open + 1, i);
  }
  return null;
}

/// Whether the `build` method in [classBody] returns [scaffold] as its
/// first top-level statement that returns (`=> PlanningScaffold(`, or
/// `return PlanningScaffold(` preceded only by unconditional, balanced
/// statements such as `final l10n = …;`).
bool _buildReturnsScaffold(
  String classBody, [
  String scaffold = 'PlanningScaffold',
]) {
  final build = RegExp(r'Widget build\(\s*BuildContext\s+\w+\s*\)\s*')
      .firstMatch(classBody);
  if (build == null) return false;
  final rest = classBody.substring(build.end);
  if (rest.startsWith('=>')) {
    return RegExp('^=>\\s*$scaffold\\(').hasMatch(rest);
  }
  final at = rest.indexOf('return $scaffold(');
  if (!rest.startsWith('{') || at < 0) return false;
  final prefix = rest.substring(1, at);
  int count(String char) => char.allMatches(prefix).length;
  return count('{') == count('}') &&
      count('(') == count(')') &&
      !RegExp(r'\b(?:return|if|else|switch|for|while|do|try|catch)\b')
          .hasMatch(prefix);
}

/// Rules 6 and 7 over the planning presentation files (file name to code),
/// routes.dart and, for the reverse of rule 7, the other Dart files under
/// lib/ (path to code).
List<String> _screenViolations(
  Map<String, String> presentation,
  String routesCode, {
  Map<String, String> lib = const {},
}) {
  final violations = <String>[];
  final screens = {
    for (final e in presentation.entries)
      if (e.key.endsWith('_screen.dart')) e.key: e.value,
  };
  if (screens.isEmpty) violations.add('no planning screen');
  final directScaffold = RegExp(r'(^|[^A-Za-z0-9_])Scaffold\(');
  final widgetClass = RegExp(r'class (\w+) extends State(less|ful)Widget');
  final screenClasses = <String>{};
  for (final MapEntry(key: name, value: code) in screens.entries) {
    if (!code.contains('PlanningScaffold(')) {
      violations.add('$name: no PlanningScaffold');
    }
    // Rule 6: each screen widget's build returns the scaffold.
    for (final m in widgetClass.allMatches(code)) {
      final screen = m.group(1)!;
      screenClasses.add(screen);
      final body = _classBody(
        code,
        m.group(2) == 'less'
            ? RegExp('class $screen extends StatelessWidget')
            : RegExp(
                r'class \w+ extends State<'
                '$screen'
                r'>',
              ),
      );
      if (body == null || !_buildReturnsScaffold(body)) {
        violations.add('$name: $screen build does not return PlanningScaffold');
      }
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
  // Rule 7: route constants (typed or not) and the screen each arm builds.
  final paths = {
    for (final m in RegExp(
      r"""static (?:const|final) (?:String\s+)?(\w+)\s*=\s*(['"])(/[^'"]*)\2""",
    ).allMatches(routesCode))
      m.group(1)!: m.group(3)!,
  };
  final arms = [
    for (final m in RegExp(
      r'AppRoutes\.(\w+)(?:\s+when(?:[^=]|=(?!>))*)?\s*=>\s*page\(\s*'
      r'\(\w*\)\s*=>\s*(\w+)\(',
    ).allMatches(routesCode))
      (route: m.group(1)!, screen: m.group(2)!),
  ];
  bool planning(String route) =>
      paths[route]?.startsWith('/zakat-planning') ?? false;
  final planningRoutes = paths.keys.where(planning).toList();
  if (planningRoutes.isEmpty) violations.add('no /zakat-planning route');
  for (final route in planningRoutes) {
    final built = [
      for (final arm in arms)
        if (arm.route == route) arm.screen,
    ];
    for (final screen in built.isEmpty ? const [null] : built) {
      if (!screenClasses.contains(screen)) {
        violations.add('route ${paths[route]} -> $screen');
      }
    }
  }
  // Reverse: a planning screen is built only by /zakat-planning arms and
  // named nowhere else under lib/.
  for (final screen in screenClasses) {
    final uses = RegExp('\\b$screen\\(').allMatches(routesCode).length;
    final planningArms = arms
        .where((arm) => arm.screen == screen && planning(arm.route))
        .length;
    if (uses != planningArms) {
      violations.add('$screen built outside a /zakat-planning route');
    }
    for (final MapEntry(key: path, value: code) in lib.entries) {
      if (path.startsWith(_planningPresentation) ||
          path == 'lib/app/routes.dart') {
        continue;
      }
      if (RegExp('\\b$screen\\b').hasMatch(code)) {
        violations.add('$path uses $screen');
      }
    }
  }
  return violations;
}

/// Rule 8 (T024 round 2) over the reports presentation files (file name
/// to code): every widget State that reads saved planning estimates
/// (`readAssessments(`) has a build that returns `_ReportScaffold` (as in
/// rule 6) whose first child is the reports-owned `_ProvisionalBanner`;
/// that banner shows the provisional label and has no dismiss control.
/// At least one such State exists.
List<String> _estimatesBannerViolations(Map<String, String> reports) {
  final violations = <String>[];
  final opensWithBanner = RegExp(
    r'return _ReportScaffold\([^\[]*children:\s*\[\s*(?:const\s+)?'
    r'_ProvisionalBanner\(\)',
  );
  var screens = 0;
  for (final MapEntry(key: name, value: code) in reports.entries) {
    for (final m in RegExp(
      r'class (\w+) extends State<(\w+)>',
    ).allMatches(code)) {
      final body = _classBody(code, RegExp('class ${m.group(1)} extends'));
      if (body == null || !body.contains('readAssessments(')) continue;
      screens++;
      if (!_buildReturnsScaffold(body, '_ReportScaffold') ||
          !opensWithBanner.hasMatch(body)) {
        violations.add('$name: ${m.group(2)} does not open with the banner');
      }
    }
    final banner = _classBody(
      code,
      RegExp(r'class _ProvisionalBanner extends StatelessWidget'),
    );
    if (banner != null &&
        (!banner.contains('l10n.reportsProvisionalLabel') ||
            RegExp(
              r'Dismissible|onDismiss|onClose|IconButton|Button\(|setState',
            ).hasMatch(banner))) {
      violations.add('$name: _ProvisionalBanner is dismissible or unlabelled');
    }
  }
  if (screens == 0) violations.add('no estimates report');
  return violations;
}

Map<String, String> _reportsPresentationFiles() => {
  for (final f in Directory(
    'lib/features/reports/presentation',
  ).listSync().whereType<File>())
    if (f.path.endsWith('.dart')) f.uri.pathSegments.last: _code(f),
};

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
    expect(_routeLiteral.allMatches(routesCode), isNotEmpty);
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
      'the overview entry tile, and planning presentation is imported only '
      'by routes.dart (rule 5)', () {
    final lib = _libFiles();
    expect(_getterViolations(lib, arbs), isEmpty);
    expect(_presentationImportViolations(lib), isEmpty);
  });

  test('every planning screen renders the provisional banner and every '
      '/zakat-planning route maps to one (rules 6 and 7)', () {
    expect(
      _screenViolations(
        _planningPresentationFiles(),
        routesCode,
        lib: _libFiles(),
      ),
      isEmpty,
    );
  });

  test('the reports view of saved planning estimates opens with its own '
      'non-dismissible provisional banner (rule 8)', () {
    expect(_estimatesBannerViolations(_reportsPresentationFiles()), isEmpty);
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
      const forbidden =
          'app_en.arb zakatPlanningSample: non-planning forbidden wording';
      // "due" is also an obligation claim since the T024 review.
      const claim = 'app_en.arb zakatPlanningSample: obligation claim';
      for (final (sample, expected) in [
        ('Zakat due today', [forbidden, claim]),
        ('Is due', [forbidden, claim]),
        ('Eligible', [forbidden]),
        ('ถึงกำหนด', [forbidden]),
        ('Log-in to continue', [forbidden]),
      ]) {
        expect(
          _wordingViolations(
            withMessage('app_en.arb', 'zakatPlanningSample', sample),
          ),
          expected,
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

    // T024 round 2, finding R1.
    test('planning presentation imported from outside the feature, by any '
        'URI form', () {
      const screen = 'lib/features/ledger/presentation/history_screen.dart';
      const service = 'lib/features/reports/application/report_service.dart';
      expect(
        _presentationImportViolations({
          screen: "import '../../zakat/presentation/planning_text.dart';",
          _entryTileFile:
              'import '
              "'package:mobile/features/zakat/presentation/"
              "planning_scaffold.dart';",
          service:
              "export '../../zakat/presentation/planning_scaffold.dart' "
              'show PlanningScaffold;\n'
              'import\n    "../../zakat/presentation/timeline_screen.dart"\n'
              '    as timeline;\n'
              "import 'stub.dart' if (dart.library.io) "
              "'../../zakat/presentation/planning_text.dart';",
          'lib/app/app.dart':
              "import '../features/zakat/presentation/planning_scaffold.dart';",
        }),
        [
          '$screen imports lib/features/zakat/presentation/planning_text.dart',
          '$_entryTileFile imports '
              'lib/features/zakat/presentation/planning_scaffold.dart',
          '$service exports '
              'lib/features/zakat/presentation/planning_scaffold.dart',
          '$service imports '
              'lib/features/zakat/presentation/timeline_screen.dart',
          '$service imports lib/features/zakat/presentation/planning_text.dart',
          'lib/app/app.dart imports '
              'lib/features/zakat/presentation/planning_scaffold.dart',
        ],
      );
      // Allowed: routes.dart, the feature itself, other zakat layers,
      // other packages and commented-out lines.
      expect(
        _presentationImportViolations({
          'lib/app/routes.dart':
              "import '../features/zakat/presentation/timeline_screen.dart';",
          'lib/features/zakat/application/planning_service.dart':
              "import '../presentation/planning_text.dart';",
          screen:
              "import '../../zakat/application/planning_ports.dart';\n"
              "import 'package:other/features/zakat/presentation/x.dart';\n"
              "import 'dart:io';\n"
              "// import '../../zakat/presentation/planning_text.dart';",
        }),
        isEmpty,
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
          'sample_screen.dart: SampleScreen build does not return '
              'PlanningScaffold',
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

    // T024 review findings 1, 2, 3 and 10.
    test('obligation phrasings beyond the T015 list, inside the '
        'namespace', () {
      for (final (file, sample) in [
        ('app_en.arb', 'Amount due'),
        ('app_en.arb', 'Due: 2,500 THB'),
        ('app_en.arb', 'Total due'),
        ('app_en.arb', 'Due now'),
        ('app_en.arb', 'Zakat payable'),
        ('app_en.arb', 'Zakat is payable'),
        ('app_en.arb', "You'll owe 2,500"),
        ('app_en.arb', 'Owing'),
        ('app_en.arb', 'Owed to the poor'),
        ('app_en.arb', 'Outstanding zakat'),
        ('app_en.arb', 'Obligatory'),
        ('app_en.arb', 'Wajib'),
        ('app_en.arb', 'Fard upon you'),
        ('app_en.arb', 'Mandatory zakat'),
        ('app_en.arb', 'You should pay'),
        ('app_en.arb', 'You need to pay'),
        ('app_en.arb', 'Zakat to pay: {amount}'),
        ('app_en.arb', 'Pay 2,500 THB'),
        ('app_en.arb', 'Pay {amount}'),
        ('app_en.arb', 'Paid in full'),
        ('app_en.arb', 'Fully paid'),
        ('app_en.arb', 'Required zakat'),
        ('app_th.arb', 'ควรจ่าย 2,500 บาท'),
        ('app_th.arb', 'ควรชำระซะกาต'),
        ('app_th.arb', 'ซะกาตที่ต้องออก'),
        ('app_th.arb', 'ต้องออกซะกาต 2,500 บาท'),
        ('app_th.arb', 'ถึงเวลาออกซะกาต'),
        ('app_th.arb', 'กำหนดจ่ายซะกาต'),
        ('app_th.arb', 'ซะกาตเป็นวาญิบ'),
        ('app_th.arb', 'ซะกาตเป็นวาจิบ'),
        ('app_th.arb', 'ซะกาตเป็นฟัรฎู'),
        ('app_th.arb', 'ยอดค้าง'),
        ('app_th.arb', 'จ่ายซะกาตแล้วครบถ้วน'),
        ('app_th.arb', 'ชำระเรียบร้อย'),
        ('app_th.arb', 'จ่าย 2,500 บาท'),
        ('app_th.arb', 'ชำระ {amount}'),
      ]) {
        expect(
          _wordingViolations(withMessage(file, 'zakatPlanningSample', sample)),
          ['$file zakatPlanningSample: obligation claim'],
          reason: sample,
        );
      }
      // ครบกำหนด ("due date reached") is also global forbidden wording.
      expect(
        _wordingViolations(
          withMessage('app_th.arb', 'zakatPlanningSample', 'ครบกำหนดจ่ายซะกาต'),
        ),
        [
          'app_th.arb zakatPlanningSample: non-planning forbidden wording',
          'app_th.arb zakatPlanningSample: obligation claim',
        ],
      );
      expect(
        _wordingViolations(
          withMessage('app_th.arb', 'ledgerSample', 'ครบกำหนด'),
        ),
        [
          'app_th.arb ledgerSample: forbidden wording',
          'app_th.arb ledgerSample: obligation claim',
        ],
      );
    });

    test('words that only contain an obligation term are not claims', () {
      for (final sample in [
        'Allowed',
        'Unsettled',
        'Showing',
        'Following',
        'Borrowing',
        'Payment',
        'Repay later',
      ]) {
        expect(
          _wordingViolations(
            withMessage('app_en.arb', 'zakatPlanningSample', sample),
          ),
          isEmpty,
          reason: sample,
        );
      }
    });

    // T024 round 2, finding m1.
    test('obligation phrasings and Thai spacing beyond the round 1 list', () {
      for (final (file, sample) in [
        ('app_en.arb', 'Zakat overdue'),
        ('app_en.arb', 'Unpaid zakat'),
        ('app_en.arb', 'Annual dues'),
        ('app_en.arb', 'You are liable for zakat'),
        ('app_en.arb', 'Payment required'),
        ('app_en.arb', 'Zakat is required'),
        ('app_en.arb', 'Payment is now required'),
        ('app_en.arb', 'Zakat now required'),
        ('app_th.arb', 'ถึงเวลาจ่ายซะกาต'),
        ('app_th.arb', 'ถึงเวลาชำระ'),
        ('app_th.arb', 'ต้องให้ซะกาต'),
        ('app_th.arb', 'ต้องบริจาคซะกาต'),
        ('app_th.arb', 'ซะกาตเป็นฟัรดู'),
        // One separator between two Thai characters is ignored.
        ('app_th.arb', 'ต้อง จ่าย'),
        ('app_th.arb', 'ต้อง ชำระ'),
        ('app_th.arb', 'ควร  จ่าย'),
        ('app_th.arb', 'ถึงเวลา จ่าย'),
        ('app_th.arb', 'ต้อง บริจาค'),
        ('app_th.arb', 'ชำระ เรียบร้อย'),
      ]) {
        expect(
          _wordingViolations(withMessage(file, 'zakatPlanningSample', sample)),
          ['$file zakatPlanningSample: obligation claim'],
          reason: sample,
        );
        expect(_wordingViolations(withMessage(file, 'ledgerSample', sample)), [
          '$file ledgerSample: obligation claim',
        ], reason: sample);
      }
      for (final sample in [
        'Reliable',
        'Residues',
        'This field is required.',
        'Reason for this change (required)',
      ]) {
        expect(
          _wordingViolations(
            withMessage('app_en.arb', 'zakatPlanningSample', sample),
          ),
          isEmpty,
          reason: sample,
        );
      }
    });

    // Final review (T024 minor): settle, pay zakat and "not yet paid".
    test('settlement, pay-zakat and not-yet-paid phrasings', () {
      for (final (file, sample) in [
        ('app_en.arb', 'Settle this estimate'),
        ('app_en.arb', 'Time to settle'),
        ('app_en.arb', 'Pay zakat'),
        ('app_en.arb', 'Pay your zakat today'),
        ('app_en.arb', 'pay  your Zakat'),
        ('app_th.arb', 'ยังไม่จ่าย'),
        ('app_th.arb', 'ยังไม่ชำระ'),
        ('app_th.arb', 'ยังไม่ได้จ่ายซะกาต'),
        ('app_th.arb', 'ยังไม่ได้ ชำระ'),
        ('app_th.arb', 'ยังไม่\u200Bได้จ่าย'),
      ]) {
        expect(
          _wordingViolations(withMessage(file, 'zakatPlanningSample', sample)),
          ['$file zakatPlanningSample: obligation claim'],
          reason: sample,
        );
        expect(_wordingViolations(withMessage(file, 'ledgerSample', sample)), [
          '$file ledgerSample: obligation claim',
        ], reason: sample);
      }
      for (final sample in [
        'Settlement date',
        'Unsettled',
        'Payment of zakat recorded',
        'Prepay zakat',
      ]) {
        expect(
          _wordingViolations(
            withMessage('app_en.arb', 'zakatPlanningSample', sample),
          ),
          isEmpty,
          reason: sample,
        );
      }
    });

    test('an obligation claim outside the namespace, and a changed negated '
        'disclaimer', () {
      for (final (file, sample) in [
        ('app_en.arb', 'Amount due'),
        ('app_en.arb', 'You owe 10,000.00 THB'),
        ('app_th.arb', 'ต้องจ่ายซะกาต'),
        ('app_th.arb', 'ยอดค้าง'),
      ]) {
        expect(_wordingViolations(withMessage(file, 'ledgerSample', sample)), [
          '$file ledgerSample: obligation claim',
        ], reason: sample);
      }
      expect(
        _wordingViolations(
          withMessage(
            'app_th.arb',
            'selectionExplanation',
            'ทรัพย์สินนี้ต้องจ่ายซะกาต',
          ),
        ),
        ['app_th.arb selectionExplanation: obligation claim'],
      );
    });

    test('whitespace, dash and zero-width variants', () {
      for (final sample in [
        'zakat\u00A0due',
        'zakat  due',
        'Zakat-due',
        'Zakat\u2013due',
        'Za\u00ADkat\u200B due',
      ]) {
        expect(
          _wordingViolations(
            withMessage('app_en.arb', 'zakatPlanningSample', sample),
          ),
          [
            'app_en.arb zakatPlanningSample: non-planning forbidden wording',
            'app_en.arb zakatPlanningSample: obligation claim',
          ],
          reason: sample,
        );
        expect(
          _wordingViolations(withMessage('app_en.arb', 'ledgerSample', sample)),
          [
            'app_en.arb ledgerSample: forbidden wording',
            'app_en.arb ledgerSample: obligation claim',
          ],
          reason: sample,
        );
      }
      for (final (file, sample) in [
        ('app_en.arb', 'must\npay'),
        ('app_en.arb', 'must\u00A0pay'),
        ('app_en.arb', 'pay\u2011now'),
        ('app_th.arb', 'ต้อง\u200Bจ่าย'),
        ('app_th.arb', 'ต้อง\u2060ชำระ'),
        ('app_th.arb', 'ค้าง\uFEFFจ่าย'),
      ]) {
        expect(
          _wordingViolations(withMessage(file, 'zakatPlanningSample', sample)),
          ['$file zakatPlanningSample: obligation claim'],
          reason: sample,
        );
      }
      expect(
        _wordingViolations(
          withMessage('app_en.arb', 'zakatPlanningSample', 'Hawl is\u202Fdue'),
        ),
        [
          'app_en.arb zakatPlanningSample: non-planning forbidden wording',
          'app_en.arb zakatPlanningSample: obligation claim',
        ],
      );
      for (final route in ["'/zakat-due'", "'/log-in'", "'/pay-now'"]) {
        expect(_routeWordingViolations(route), [
          'route ${route.replaceAll("'", '')}',
        ]);
      }
      expect(_routeWordingViolations('"/login"'), ['route /login']);
    });

    test('a forbidden key name inside the namespace and a changed Thai '
        'label', () {
      expect(
        _wordingViolations(
          withMessage('app_en.arb', 'zakatPlanningLoginHint', 'Hint'),
        ),
        ['app_en.arb zakatPlanningLoginHint: forbidden key name'],
      );
      expect(
        _wordingViolations(
          withMessage(
            'app_th.arb',
            'zakatPlanningProvisionalLabel',
            'ประมาณการเพื่อการวางแผนแบบชั่วคราว',
          ),
        ),
        ['app_th.arb zakatPlanningProvisionalLabel: label text'],
      );
    });

    test('a planning route mapped to a non-planning screen, and a typed '
        'route constant', () {
      final files = _planningPresentationFiles();
      expect(
        _screenViolations(
          files,
          routesCode.replaceFirst(
            'SnapshotsScreen(planning: planning)',
            'HistoryScreen(planning: planning)',
          ),
        ),
        ['route /zakat-planning/estimates -> HistoryScreen'],
      );
      expect(
        _screenViolations(
          files,
          "$routesCode\nstatic const String sample = '/zakat-planning/sample';",
        ),
        ['route /zakat-planning/sample -> null'],
      );
      // Reverse: a planning screen built by a non-planning route or named
      // by a file outside planning presentation.
      expect(
        _screenViolations(
          files,
          '$routesCode\nAppRoutes.history => page((_) => '
          'SnapshotsScreen(planning: p)),',
        ),
        ['SnapshotsScreen built outside a /zakat-planning route'],
      );
      expect(
        _screenViolations(
          files,
          routesCode,
          lib: {
            'lib/features/recovery/presentation/backup_screen.dart':
                'Navigator.push(c, MaterialPageRoute(builder: (_) => '
                'SnapshotsScreen(planning: p)));',
          },
        ),
        [
          'lib/features/recovery/presentation/backup_screen.dart uses '
              'SnapshotsScreen',
        ],
      );
    });

    // T024 round 2: the reports-owned estimates screen.
    test('the estimates report without its banner first, or with a '
        'dismissible banner', () {
      const file = 'reports_screen.dart';
      final code = _reportsPresentationFiles()[file]!;
      const banner = 'const _ProvisionalBanner(),';
      expect(code, contains(banner));
      expect(
        _estimatesBannerViolations({file: code.replaceFirst(banner, '')}),
        ['$file: AssessmentReportScreen does not open with the banner'],
      );
      expect(
        _estimatesBannerViolations({
          file: code.replaceFirst(
            banner,
            'const SizedBox(height: 8),\n$banner',
          ),
        }),
        ['$file: AssessmentReportScreen does not open with the banner'],
      );
      expect(
        _estimatesBannerViolations({
          file: code.replaceFirst(
            'return _ReportScaffold(\n'
                '      title: l10n.reportsAssessmentsTitle,',
            'if (result == null) return const SizedBox();\n'
                '    return _ReportScaffold(\n'
                '      title: l10n.reportsAssessmentsTitle,',
          ),
        }),
        ['$file: AssessmentReportScreen does not open with the banner'],
      );
      expect(
        _estimatesBannerViolations({
          file: code.replaceFirst(
            'Text(l10n.reportsBannerReadOnly, style: text),',
            'Text(l10n.reportsBannerReadOnly, style: text),\n'
                'IconButton(onPressed: close, icon: icon),',
          ),
        }),
        ['$file: _ProvisionalBanner is dismissible or unlabelled'],
      );
      expect(
        _estimatesBannerViolations({
          file: code.replaceFirst(
            'Text(l10n.reportsProvisionalLabel, style: text),',
            '',
          ),
        }),
        ['$file: _ProvisionalBanner is dismissible or unlabelled'],
      );
      expect(_estimatesBannerViolations({'export_sheet.dart': ''}), [
        'no estimates report',
      ]);
    });

    test('a planning screen whose build does not return the scaffold', () {
      final files = _planningPresentationFiles();
      expect(
        _screenViolations({
          ...files,
          'sample_screen.dart':
              'class SampleScreen extends StatefulWidget {} '
              'class _SampleScreenState extends State<SampleScreen> { '
              'Widget build(BuildContext context) { '
              "if (busy) return const Text(''); "
              'return PlanningScaffold(title: t, policyId: p, body: b); } }',
        }, routesCode),
        [
          'sample_screen.dart: SampleScreen build does not return '
              'PlanningScaffold',
        ],
      );
      expect(
        _screenViolations({
          ...files,
          'sample_screen.dart':
              'class SampleScreen extends StatelessWidget { '
              'Widget build(BuildContext context) => const Column(); '
              'Widget unused() => PlanningScaffold(title: t, policyId: p, '
              'body: b); }',
        }, routesCode),
        [
          'sample_screen.dart: SampleScreen build does not return '
              'PlanningScaffold',
        ],
      );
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
    expect(_packageClosureViolations(lines), isEmpty);
    expect(names.where((n) => n.startsWith('url_launcher')).toSet(), {
      'url_launcher_linux',
      'url_launcher_platform_interface',
      'url_launcher_web',
      'url_launcher_windows',
    });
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

  test('the transitive exemptions hold only for their approved dependents', () {
    expect(
      _packageClosureViolations([
        '- http 1.6.0',
        '- file_selector_platform_interface 2.7.0',
        '  - http >=0.13.0 <2.0.0',
        '- url_launcher_web 2.4.3',
        '- share_plus 13.3.1',
        '  - url_launcher_web ^2.4.2',
      ]),
      isEmpty,
    );
    expect(
      _packageClosureViolations([
        '- http 1.6.0',
        '- mobile 1.0.0+1',
        '  - http 1.6.0',
        '- url_launcher_android 6.3.0',
        '- share_plus 13.3.1',
        '  - url_launcher_android ^6.0.0',
        '- dio 5.0.0',
      ]),
      ['http <- [mobile]', 'url_launcher_android <- [share_plus]', 'dio <- []'],
    );
  });

  test('no Android plugin in the build requests a network, camera or broad '
      'media permission (plugin manifests; the merged manifest is checked '
      'on the release APK, 005 validation/packages.md)', () {
    final plugins =
        (jsonDecode(File('.flutter-plugins-dependencies').readAsStringSync())
                as Map<String, Object?>)['plugins']!
            as Map<String, Object?>;
    final android = [
      for (final plugin in plugins['android']! as List<Object?>)
        plugin! as Map<String, Object?>,
    ];
    expect(
      android.map((p) => p['name']),
      containsAll([
        'image_picker_android',
        'file_selector_android',
        'share_plus',
        'flutter_onnxruntime',
      ]),
    );
    final banned = RegExp(
      r'permission\.(INTERNET|ACCESS_NETWORK_STATE|CAMERA|READ_MEDIA_\w+|'
      r'READ_EXTERNAL_STORAGE|WRITE_EXTERNAL_STORAGE|'
      r'MANAGE_EXTERNAL_STORAGE|ACCESS_MEDIA_LOCATION)',
    );
    for (final plugin in android) {
      final manifest = File(
        '${plugin['path']}android/src/main/AndroidManifest.xml',
      );
      if (!manifest.existsSync()) continue;
      expect(
        banned.hasMatch(manifest.readAsStringSync()),
        isFalse,
        reason: '${plugin['name']}',
      );
    }
  });

  test('flutter_onnxruntime pins ONNX Runtime 1.28.0 on Android and iOS: '
      'below 1.29, whose official builds turn usage telemetry on by default '
      '(005 validation/ocr-spike.md)', () {
    final plugins =
        (jsonDecode(File('.flutter-plugins-dependencies').readAsStringSync())
                as Map<String, Object?>)['plugins']!
            as Map<String, Object?>;
    String path(String platform) => [
      for (final plugin in plugins[platform]! as List<Object?>)
        if (plugin case {'name': 'flutter_onnxruntime', 'path': String path})
          path,
    ].single;
    final android = path('android');
    expect(android, endsWith('flutter_onnxruntime-1.9.0/'));
    final gradle = File('${android}android/build.gradle').readAsStringSync();
    expect(
      RegExp(r'onnxruntime-android:([\d.]+)')
          .allMatches(gradle)
          .map((m) => m.group(1))
          .toSet(),
      {'1.28.0'},
    );
    final ios = path('ios');
    expect(ios, android);
    final podspec = File('${ios}ios/flutter_onnxruntime.podspec')
        .readAsStringSync();
    expect(
      RegExp(r"dependency 'onnxruntime-objc', '([\d.]+)'")
          .allMatches(podspec)
          .map((m) => m.group(1))
          .toSet(),
      {'1.28.0'},
    );
    final package = File('${ios}ios/flutter_onnxruntime/Package.swift')
        .readAsStringSync();
    expect(
      RegExp(r'onnxruntime-swift-package-manager", exact: "([\d.]+)"')
          .allMatches(package)
          .map((m) => m.group(1))
          .toSet(),
      {'1.28.0'},
    );
  });

  test('the release Android manifest requests no network permission', () {
    final main = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(main, isNot(contains('android.permission.INTERNET')));
    expect(main, isNot(contains('ACCESS_NETWORK_STATE')));
    // The system pickers need no camera or media permission (005 D-08).
    expect(main, isNot(contains('uses-permission')));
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
      r'package:url_launcher|launchUrl|ShareParams\([^)]*\buri:|'
      r'firebase|analytics|crashlytics|sentry|supabase|'
      // The ONNX Runtime Azure execution provider runs inference remotely.
      r'AZURE',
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
