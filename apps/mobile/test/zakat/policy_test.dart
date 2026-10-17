// T005 (versioned policy model and certification guard) and T012 (domain
// purity and scope).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/zakat/domain/hijri_calendar.dart';
import 'package:mobile/features/zakat/domain/policy_result.dart';
import 'package:mobile/features/zakat/domain/policy_version.dart';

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

/// The only lines outside lib/features/zakat/ that may mention
/// `features/zakat`: the composition root's imports (004 plan; T016 wiring,
/// gap G7, narrowed after the T024 review). routes.dart builds the planning
/// screens and passes the service; dependencies.dart creates the service
/// and its availability guard, and reads the known policy versions.
final Map<String, RegExp> _compositionRootImports = {
  'lib/app/routes.dart': RegExp(
    r"^import '\.\./features/zakat/(?:presentation/\w+_screen\.dart|"
    r"application/planning_service\.dart)';$",
  ),
  'lib/app/dependencies.dart': RegExp(
    r"^import '\.\./features/zakat/(?:application/planning_"
    r"(?:service|availability)\.dart'|application/policy_evaluator\.dart' "
    r'show knownPolicies);$',
  ),
};

/// Every line of [files] (path to content) that mentions `features/zakat`
/// and is not an allowed composition-root import.
List<String> _zakatMentions(Map<String, String> files) => [
  for (final MapEntry(key: path, value: content) in files.entries)
    for (final line in content.split('\n'))
      if (line.contains('features/zakat') &&
          !(_compositionRootImports[path]?.hasMatch(line.trim()) ?? false))
        '$path: ${line.trim()}',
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
      expect(_zakatMentions(outside), isEmpty);
    });

    test('the composition-root exemption rejects anything but its '
        'imports', () {
      for (final (path, line) in [
        (
          'lib/app/routes.dart',
          "import '../features/zakat/domain/hijri_calendar.dart';",
        ),
        (
          'lib/app/routes.dart',
          "import '../features/zakat/application/planning_availability.dart';",
        ),
        (
          'lib/app/dependencies.dart',
          "import '../features/zakat/presentation/timeline_screen.dart';",
        ),
        (
          'lib/app/dependencies.dart',
          "import '../features/zakat/application/policy_evaluator.dart';",
        ),
        ('lib/app/dependencies.dart', '// see features/zakat/domain'),
        (
          'lib/features/ledger/presentation/overview_screen.dart',
          "import '../../../features/zakat/presentation/timeline_screen.dart';",
        ),
      ]) {
        expect(_zakatMentions({path: line}), ['$path: $line'], reason: line);
      }
    });
  });
}
