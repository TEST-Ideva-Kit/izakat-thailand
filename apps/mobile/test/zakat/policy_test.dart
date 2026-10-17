// T005 (versioned policy model and certification guard) and T012 (domain
// purity and scope).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

import '../support/dart_imports.dart';
import 'support/fixture_loader.dart';

ApprovalRecord _record({
  String reviewer = 'Named reviewer',
  String qualification = 'Qualified Shafi\'i jurist',
  List<String> references = const ['reference'],
  List<String> fixtures = const ['FX-01'],
}) => ApprovalRecord(
  reviewerName: reviewer,
  qualification: qualification,
  approvalDate: CalendarDate(2027, 1, 1),
  references: references,
  approvedFixtureIds: fixtures,
);

/// The only imports of lib/features/zakat/ from Dart files outside it, as
/// resolved directives (`import <target> [combinators]`, see
/// test/support/dart_imports.dart), per file (004 plan; T016 wiring, gap
/// G7, narrowed after the T024 review and resolved after its round 2):
/// routes.dart builds the planning screens and passes the service;
/// dependencies.dart creates the service and its availability guard and
/// reads the known policy versions; the 005 backup service reads the
/// policy ids referenced by planning rows; the 005 reports read planning
/// payments and assessments through the 004 report ports and adapters and
/// the label keys. No file outside the feature may import
/// lib/features/zakat/domain/, and none may export the feature.
final Map<String, RegExp> _zakatImportAllowlist = {
  'lib/app/routes.dart': RegExp(
    r'^import lib/features/zakat/(?:presentation/\w+_screen\.dart|'
    r'application/planning_service\.dart)$',
  ),
  'lib/app/dependencies.dart': RegExp(
    r'^import lib/features/zakat/application/(?:planning_'
    r'(?:service|availability)\.dart|policy_evaluator\.dart '
    r'show knownPolicies)$',
  ),
  'lib/features/recovery/application/backup_service.dart': RegExp(
    r'^import lib/features/zakat/data/planning_queries\.dart '
    r'show referencedPolicyIdsOf$',
  ),
  'lib/features/reports/application/report_service.dart': RegExp(
    r'^import lib/features/zakat/(?:application/planning_ports|'
    r'data/planning_sources)\.dart$',
  ),
  'lib/features/reports/domain/report_models.dart': RegExp(
    r'^import lib/features/zakat/application/(?:planning_ports\.dart|'
    r'planning_models\.dart show provisionalLabelKey, selectedScopeLabelKey, '
    r'unapprovedPolicyLabelKey)$',
  ),
  'lib/features/reports/presentation/reports_screen.dart': RegExp(
    r'^import lib/features/zakat/application/planning_ports\.dart$',
  ),
};

/// Every directive of [files] (path to content) that resolves into
/// lib/features/zakat/ and is not allowlisted, and every other line that
/// mentions `features/zakat` (comments, strings, ARB values).
List<String> _zakatReferences(Map<String, String> files) => [
  for (final MapEntry(key: path, value: content) in files.entries) ...[
    if (path.endsWith('.dart'))
      for (final directive in dartDirectives(path, content))
        if (directive.target?.startsWith('lib/features/zakat/') ?? false)
          if (describeDirective(directive) case final text
              when !(_zakatImportAllowlist[path]?.hasMatch(text) ?? false))
            '$path: $text',
    for (final line
        in (path.endsWith('.dart')
                ? content.replaceAll(dartDirective, '')
                : content)
            .split('\n'))
      if (line.contains('features/zakat')) '$path: ${line.trim()}',
  ],
];

void main() {
  final document = loadFixtureDocument();

  group('provisional-2026.1', () {
    test('is unapproved, has no approval record and the tabular calendar', () {
      expect(provisional2026_1.id, 'provisional-2026.1');
      expect(provisional2026_1.status, PolicyStatus.unapproved);
      expect(provisional2026_1.approval, isNull);
      expect(provisional2026_1.isApproved, isFalse);
      expect(provisional2026_1.calendarConvention, 'tabular-civil-2026.1');
      expect(provisional2026_1.receiptRule, ReceiptRule.singleHawl);
    });

    test('parameters equal fixtures.json "parameters"', () {
      final json = document['parameters']! as Json;
      checkKeys(json, {
        'benchmarkMetal',
        'nisabMassMg',
        'nisabPurity',
        'benchmarkValidityDays',
        'fxValidityDays',
        'zakatRate',
        'thresholdRounding',
        'fxRounding',
        'zakatRounding',
      }, 'parameters');
      final p = provisional2026_1.parameters;
      Ratio ratio(Object? value) {
        final r = value! as Json;
        return Ratio.ints(r['numerator']! as int, r['denominator']! as int);
      }

      expect(p.metal.name, json['benchmarkMetal']);
      expect(p.nisabMassMg, json['nisabMassMg']);
      expect(p.nisabPurity, ratio(json['nisabPurity']));
      expect(p.benchmarkValidityDays, json['benchmarkValidityDays']);
      expect(p.fxValidityDays, json['fxValidityDays']);
      expect(p.zakatRate, ratio(json['zakatRate']));
      expect(p.zakatRate, Ratio.ints(25, 1000));
      expect(p.thresholdRounding.name, json['thresholdRounding']);
      expect(p.fxRounding.name, json['fxRounding']);
      expect(p.zakatRounding.name, json['zakatRounding']);
    });

    test('a silver benchmark can be modelled without a schema change', () {
      final silver = PolicyParameters(
        metal: BenchmarkMetal.silver,
        nisabMassMg: 595000,
        nisabPurity: Ratio.ints(1, 1),
        benchmarkValidityDays: 30,
        fxValidityDays: 0,
        zakatRate: Ratio.ints(1, 40),
      );
      expect(silver.metal, BenchmarkMetal.silver);
    });
  });

  group('approved versions', () {
    PolicyVersion approved(ApprovalRecord? record) => PolicyVersion.approved(
      id: 'approved-x',
      parameters: provisional2026_1.parameters,
      calendarConvention: tabularCivilConvention,
      approval: record,
    );

    test('require a complete approval record', () {
      expect(() => approved(null), throwsArgumentError);
      expect(() => approved(_record(reviewer: ' ')), throwsArgumentError);
      expect(() => approved(_record(qualification: '')), throwsArgumentError);
      expect(() => approved(_record(references: [])), throwsArgumentError);
      expect(() => approved(_record(fixtures: [])), throwsArgumentError);
      final version = approved(_record());
      expect(version.status, PolicyStatus.approved);
      expect(version.isApproved, isTrue);
      expect(version.approval!.reviewerName, 'Named reviewer');
    });

    test('unapproved versions never carry a record', () {
      final draft = PolicyVersion.unapproved(
        id: 'draft-y',
        parameters: provisional2026_1.parameters,
        calendarConvention: tabularCivilConvention,
      );
      expect(draft.status, PolicyStatus.unapproved);
      expect(draft.approval, isNull);
    });
  });

  group('results', () {
    test('expose policy id, status, labels and are never certified', () {
      for (final fixture in fixturesOf(document)) {
        final result = evaluateOk(partsFromJson(document, fixture).toInput());
        expect(result.policyId, 'provisional-2026.1');
        expect(result.policyStatus, PolicyStatus.unapproved);
        expect(result.calendarConvention, tabularCivilConvention);
        expect(result.isCertified, isFalse);
        expect(result.labelKeys, [
          'selectedScopeLabel',
          'provisionalLabel',
          'unapprovedPolicyLabel',
        ]);
        for (final assessment in result.assessments) {
          expect(assessment.policyId, 'provisional-2026.1');
          expect(assessment.policyStatus, PolicyStatus.unapproved);
          expect(assessment.calendarConvention, tabularCivilConvention);
          expect(assessment.isCertified, isFalse);
        }
      }
    });

    test('status, evidence and reason enums match RES-01 and the JSON', () {
      expect(
        ZakatStatus.values.map((v) => v.name).toList(),
        document['statusValues'],
      );
      expect(
        EvidenceQuality.values.map((v) => v.name).toList(),
        document['evidenceValues'],
      );
      expect(ReviewReason.values.map((v) => v.name).toList(), [
        'startUnknown',
        'missingBenchmark',
        'missingFxRate',
        'undecidedSelection',
        'staleSelection',
        'scopeChangeOnly',
        'incompleteTransfer',
        'declaredInvestment',
        'benchmarkOnlyCrossing',
        'fxOnlyCrossing',
        'adjustmentTiming',
        'restrictedOrDisputed',
        'chronologyUnknown',
        'assertionConflict',
        'unsupportedTransition',
        // Added after the 2026-10-17 domain review (OWN-07, HWL-09, FXR-02).
        'negativeBalance',
        'anniversaryBeforeRecords',
        'conflictingFxRates',
      ]);
    });
  });

  group('T012 domain purity and scope', () {
    // The 003 domain only; 004 planning code lives beside it in
    // application/ and has its own purity test.
    final files = Directory('lib/features/zakat/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    test('zakat files import only dart:core, core money/time, selections '
        'and their own directory', () {
      expect(files, isNotEmpty);
      final allowed = RegExp(
        r"^import '(\.\./\.\./\.\./core/(money|time)/[a-z_]+\.dart|"
        r"\.\./\.\./ledger/domain/selections\.dart|[a-z_]+\.dart)';$",
      );
      for (final file in files) {
        final lines = file.readAsLinesSync();
        for (final line in lines.where((l) => l.startsWith('import '))) {
          expect(allowed.hasMatch(line), isTrue, reason: '${file.path}: $line');
        }
        final code = lines.where((l) => !l.trimLeft().startsWith('//'));
        for (final line in code) {
          expect(line, isNot(contains('package:flutter')), reason: file.path);
          expect(line, isNot(contains('dart:io')), reason: file.path);
          expect(line, isNot(contains('DateTime.now')), reason: file.path);
          expect(line, isNot(contains('double')), reason: file.path);
          expect(line, isNot(contains('export ')), reason: file.path);
        }
      }
    });

    test('the calendar imports only core/time/effective_date.dart', () {
      final calendar = File('lib/features/zakat/domain/hijri_calendar.dart')
          .readAsLinesSync()
          .where((l) => l.startsWith('import '))
          .toList();
      expect(calendar, ["import '../../../core/time/effective_date.dart';"]);
    });

    test('no route, ARB key or widget references the zakat domain', () {
      final outside = {
        for (final f in Directory('lib').listSync(recursive: true))
          if (f is File &&
              (f.path.endsWith('.dart') || f.path.endsWith('.arb')) &&
              !f.path.startsWith('lib/features/zakat/'))
            f.path: f.readAsStringSync(),
      };
      expect(outside, contains('lib/app/routes.dart'));
      expect(_zakatReferences(outside), isEmpty);
    });

    test('the import allowlist rejects anything but the listed imports, in '
        'any URI form', () {
      const backup = 'lib/features/recovery/application/backup_service.dart';
      const models = 'lib/features/reports/domain/report_models.dart';
      const reports = 'lib/features/reports/presentation/reports_screen.dart';
      const service = 'lib/features/reports/application/report_service.dart';
      const overview = 'lib/features/ledger/presentation/overview_screen.dart';
      for (final (path, line, expected) in [
        (
          'lib/app/routes.dart',
          "import '../features/zakat/domain/hijri_calendar.dart';",
          'import lib/features/zakat/domain/hijri_calendar.dart',
        ),
        (
          'lib/app/routes.dart',
          "import '../features/zakat/application/planning_availability.dart';",
          'import lib/features/zakat/application/planning_availability.dart',
        ),
        (
          'lib/app/dependencies.dart',
          "import '../features/zakat/presentation/timeline_screen.dart';",
          'import lib/features/zakat/presentation/timeline_screen.dart',
        ),
        (
          'lib/app/dependencies.dart',
          "import '../features/zakat/application/policy_evaluator.dart';",
          'import lib/features/zakat/application/policy_evaluator.dart',
        ),
        (
          'lib/app/dependencies.dart',
          '// see features/zakat/domain',
          '// see features/zakat/domain',
        ),
        (
          overview,
          "import '../../../features/zakat/presentation/timeline_screen.dart';",
          'import lib/features/zakat/presentation/timeline_screen.dart',
        ),
        // T024 round 2 (R2): feature-relative and package URIs.
        (
          backup,
          "import '../../zakat/domain/policy_version.dart';",
          'import lib/features/zakat/domain/policy_version.dart',
        ),
        (
          backup,
          "import '../../zakat/data/planning_queries.dart';",
          'import lib/features/zakat/data/planning_queries.dart',
        ),
        (
          backup,
          "export '../../zakat/data/planning_queries.dart' "
              'show referencedPolicyIdsOf;',
          'export lib/features/zakat/data/planning_queries.dart '
              'show referencedPolicyIdsOf',
        ),
        (
          reports,
          "import '../../zakat/data/planning_sources.dart';",
          'import lib/features/zakat/data/planning_sources.dart',
        ),
        (
          models,
          "import 'package:mobile/features/zakat/domain/policy_result.dart';",
          'import lib/features/zakat/domain/policy_result.dart',
        ),
        (
          service,
          "import '../../zakat/application/planning_service.dart';",
          'import lib/features/zakat/application/planning_service.dart',
        ),
        (
          overview,
          "import '../../zakat/application/planning_ports.dart';",
          'import lib/features/zakat/application/planning_ports.dart',
        ),
      ]) {
        expect(_zakatReferences({path: line}), [
          '$path: $expected',
        ], reason: line);
      }
      // No allowlisted file may import the zakat domain.
      for (final path in _zakatImportAllowlist.keys) {
        expect(
          _zakatReferences({
            path:
                "import 'package:mobile/features/zakat/domain/"
                "policy_version.dart';",
          }),
          ['$path: import lib/features/zakat/domain/policy_version.dart'],
          reason: path,
        );
      }
    });
  });
}
