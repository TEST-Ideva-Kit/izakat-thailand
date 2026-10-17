# 004 prerequisites record (T001)

**Date:** 2026-10-17. **Policy:** `provisional-2026.1`, **UNAPPROVED**. Host evidence only; no device, scholar or human gate is claimed.

## 003 domain API used by this feature

Read from `apps/mobile/lib/features/zakat/domain/` at commit `d99af5c` and from [003 validation/domain.md](../../003-zakat-policy/validation/domain.md).

| Concern | Public names |
|---|---|
| Policy version | `PolicyVersion` (`id`, `status`, `parameters`, `calendarConvention`, `isApproved`), `PolicyStatus { unapproved, approved }`, `PolicyParameters` (`nisabMassMg`, `nisabPurity`, `benchmarkValidityDays`, `fxValidityDays`, `zakatRate`), `ApprovalRecord`, the constant `provisional2026_1` (`provisional-2026.1`, unapproved, no record). |
| Calendar | `tabularCivilConvention` (`tabular-civil-2026.1`), `HijriDate` (`tryCreate`, `tryParseIso`, `toIso`), `gregorianToJdn`, `jdnToGregorian`, `hijriToJdn`, `jdnToHijri`, `anniversaryOf`, `daysBetween`, `toHijri`, `toGregorian`, `dualDateOf`, `dualDateOfHijri`, `DualDate`, `CalendarOk` / `CalendarOutOfRange`. Supported range `supportedRangeStart` 1900-01-01 to `supportedRangeEnd` 2199-12-31. |
| Benchmark | `BenchmarkUnit` (`fineGram` 1000 mg, purity 1; `thaiBar965` 15244 mg, purity 965/1000), `BenchmarkPrice.tryCreate`, `thresholdOn` → `ThresholdFound(NisabThreshold)` / `ThresholdMissing`, `NisabThreshold` (`exact`, `ceiling`, `price`, `ageDays`), `exactNisabThreshold`, `meetsNisab`. |
| Policy input | `PolicyAccount`, `PolicyAccountType { cash, bank, eWallet, investment }`, `MovementKind`, `MovementFact.flow` / `.transfer` / `.target`, `PolicySelection`, `StartAssertion`, `PolicyInput.validate` → `PolicyInputOk` / `PolicyInputRejected(List<PolicyInputError>)`, `PolicyInputErrorCode`. |
| Evaluation entry point | `evaluatePolicy(PolicyInput, {PolicyVersion? policy})` → `PolicyEvaluated(PolicyResult)` / `PolicyEvaluationFailed(PolicyEvaluationError)`. |
| Result | `PolicyResult`: `policyId`, `policyStatus`, `calendarConvention`, `asOf`, `status` (`ZakatStatus`), `evidence` (`EvidenceQuality`), `reasons` (`ReviewReason`, RES-01 order), `selectedBase`, `knownSubtotal`, `threshold`, `hawlStart`, `anniversary`, `nextHawlStart`, `interruptedOn`, `interruptedHawlStart`, `abandonedAnniversary`, `zakat` (`ZakatEstimate`: `amount`, `exact`, `wasRounded`), `receiptsDuringHawl`, `assessments` (`Assessment`), `timeline` (`TimelinePoint`), `labelKeys`, `isCertified` (always false). |
| Label keys | 003 `resultLabelKeys` = `selectedScopeLabel`, `provisionalLabel`, `unapprovedPolicyLabel`. 004 maps them to the ARB keys `zakatPlanningSelectedScopeLabel`, `zakatPlanningProvisionalLabel`, `zakatPlanningUnapprovedPolicyLabel` (plan, "Presentation and wording"). |

## Differences from the 003 plan (gaps raised against 003)

None blocks Phase 2. 004 does not work around a 003 rule; where the input cannot express a 002 fact, 004 reports a planning input issue, which can only make the displayed result more conservative.

| # | Gap | 004 handling |
|---|---|---|
| G1 | The 003 plan lists a `correction` marker, and the 004 data model maps `postReversal` (and any kind without a 003 kind, D-11) to `unsupportedTransition`. 003 `MovementKind` has neither. | The operation is left out of the 003 input and reported as `unmappedOperation` (display Needs review). Corrections are already applied through active revisions (HWL-05); the assembler lists `correctedOperations` (revision count > 1). Raise against 003: add an `unsupportedTransition` fact kind if the reviewer wants it inside the state machine. |
| G2 | The plan names one `untrackedTransfer`; the code has `untrackedTransferIn` / `untrackedTransferOut`. | Compatible: the direction comes from the tracked endpoint. |
| G3 | `PolicyAccount.restrictedOrDisputed` exists; 002 has no such flag (D-07). | Always false; `restrictedOrDisputed` is never produced. |
| G4 | The 003 purity test (`test/zakat/policy_test.dart`, T012) scanned every file under `lib/features/zakat/`, so any 004 `application/` file failed it, although the 003 plan scopes purity to `domain/`. | **Minimal 003 test fix:** the scan is scoped to `lib/features/zakat/domain` (one line). 004 adds its own purity test for `application/` (no Flutter, `dart:io`, network, `double`, `print`, `DateTime.now`). |
| G5 | `Assessment` has no `policyStatus` field (a parallel 003 review may add it). | 004 snapshots take the policy status from the `PolicyVersion` they were evaluated under; adding the field changes nothing here. |
| G6 | 003 marks a specified amount stale after any later movement (domain.md interpretation 2); 002 uses the balance fingerprint. | The evaluation follows 003. The review shows the 002 fingerprint freshness per account. Both give "stale after +1,000 then −1,000". |
| G7 | (2026-10-18, T016) The 003 purity test "no route, ARB key or widget references the zakat domain" (`test/zakat/policy_test.dart`) forbids any file outside `lib/features/zakat/` from naming `features/zakat`, but the 004 plan wires the planning service and `/zakat-planning` routes in `lib/app/dependencies.dart` and `lib/app/routes.dart`. | **Minimal 003 test change:** exactly those two composition-root files are exempted; recorded for the T024 reviewer in [release-scope-change.md](release-scope-change.md). Raise against 003: confirm the exemption or move the check into the release-scope test. **T024 round 2 (2026-10-18):** the check now resolves every `import`/`export`/`part` URI (relative, `package:mobile/`, multi-line, conditional; `test/support/dart_imports.dart`) instead of matching the text `features/zakat`, which missed feature-relative imports such as `../../zakat/data/…`. Resolved allowlist, one pattern per file, nothing else may resolve into `lib/features/zakat/`, no export, and no `lib/features/zakat/domain/` target anywhere: `lib/app/routes.dart` → `presentation/<name>_screen.dart`, `application/planning_service.dart`; `lib/app/dependencies.dart` → `application/planning_service.dart`, `application/planning_availability.dart`, `application/policy_evaluator.dart show knownPolicies`; `lib/features/recovery/application/backup_service.dart` (005) → `data/planning_queries.dart show referencedPolicyIdsOf`; `lib/features/reports/application/report_service.dart` (005) → `application/planning_ports.dart`, `data/planning_sources.dart`; `lib/features/reports/domain/report_models.dart` (005) → `application/planning_ports.dart`, `application/planning_models.dart show provisionalLabelKey, selectedScopeLabelKey, unapprovedPolicyLabelKey`; `lib/features/reports/presentation/reports_screen.dart` (005) → `application/planning_ports.dart`. Any other line mentioning `features/zakat` (comment, string, ARB value) still fails. **003-owner confirmation still open** for this exemption list. |

## Schema version and 005

- `LedgerMigrationPlan.current.targetVersion` is **1** (`lib/features/ledger/data/migrations.dart`).
- 005 T003 has **not** landed (unchecked; no 005 `validation/` directory). Under the [ordering rule](../data-model.md#schema-version-ordering) the 004 step (T011) lands as **schema v2** and 005 renumbers to v3. Re-check at T011.
- 005 T002 (SHA-256) had not landed. `lib/core/crypto/sha256.dart` is implemented by 004 T009 to the 005 T002 contract (D-10).

## Synthetic-prototype designation

No designation exists in the 002 code (`lib/app/`, `lib/platform/`, `lib/main.dart` contain no prototype, synthetic or flavor flag). Defined here for T013: the availability guard receives an explicit `PlanningBuild` value by constructor injection from `lib/app/dependencies.dart`, `syntheticPrototype` for every build of this increment (all 002 builds are synthetic-data prototypes) and `distributable` otherwise. `PlanningAvailability.resolve(policy, build)` returns `enabled` only for an approved policy or the `syntheticPrototype` build, in release-mode logic. Implementation and tests are T013.

## Baseline

From `apps/mobile/` with the vendored toolchain (Flutter 3.47.7, Dart 3.13.5), before any 004 code:

| Command | Result |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test` | **824 passed**, 0 failed |
