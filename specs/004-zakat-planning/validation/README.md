# Zakat planning (provisional): validation index and INCOMPLETE handoff (T029)

**Recorded:** 2026-10-18.

**Handoff status:** incomplete. T029 stays unchecked because T002 (scholarly gate), T024 (review of the release-scope change and product-owner sign-off), T025–T027 (deferred emulator and human gates) and T028 (blocked on 005 attachments) are open. ACC-15 to ACC-18 are open.

This page indexes the evidence that exists. **All of it is host evidence** (macOS test runner, real SQLite3MultipleCiphers files, in-memory ledger for widget tests). No emulator, simulator, physical device, screen-reader, native-Thai or usability evidence exists for this feature.

> **Scope statement.** Nothing in this handoff, the task list or the evidence implies:
> - policy approval: every result runs under `provisional-2026.1`, **UNAPPROVED**, with no scholar approval;
> - a certified obligation or an outstanding amount owed: results are provisional planning estimates, labelled as such;
> - a distributable build or store publication;
> - market validation.
>
> Device and human gates are deferred under the prototype device policy of 2026-10-17 (emulator-substituted evidence later; see [002 plan](../../002-core-ledger/plan.md) Phase 1). Human gates are unchanged.
>
> Passing ACC-01 to ACC-14 shows that the code executes an unapproved proposal on synthetic data. It does not show that any result is religiously correct or that the feature is ready for real data.

## Validation documents

| File | What it records |
|---|---|
| [prerequisites.md](prerequisites.md) | T001: the 003 domain API this feature consumes, and prerequisite checks |
| [domain.md](domain.md) | T003–T010 (2026-10-17): SHA-256, ledger history snapshot, planning input adapter, benchmark records, start assertions, evaluation, anniversary review, snapshots, payments |
| [persistence.md](persistence.md) | T011–T013 (2026-10-17): schema v2 migration, planning repository, combined-command fault injection and SIGKILL runs, planning service |
| [ports.md](ports.md) | T014 (2026-10-17): the `PaymentHistorySource` and `AssessmentReportSource` ports consumed by 005 |
| [release-scope-change.md](release-scope-change.md) | T015 and D-13: the deliberate change to the 002 release-scope test, and the T024 independent review findings and their resolution. Pending re-review and product-owner sign-off |
| [presentation.md](presentation.md) | T015–T021 (2026-10-18): planning screens, banner and wording; host widget tests only |
| [host.md](host.md) | T022–T023 (2026-10-18): all 16 fixtures and the five stories through the services; the host gate |
| [thai-string-review.md](thai-string-review.md) | Native Thai review sheet for the `zakatPlanning*` strings (T026). Not reviewed |

Planning documents: [spec](../spec.md), [plan](../plan.md), [data model](../data-model.md), [contracts](../contracts/planning.md), [tasks](../tasks.md). Upstream: [003 handoff](../../003-zakat-policy/validation/README.md). Downstream: [005 handoff](../../005-capture-recovery/validation/README.md).

## Acceptance (ACC-01 ... ACC-18)

Test files are under `apps/mobile/test/`. Counts are those recorded in the linked documents on the dates given; re-run for current numbers.

| ACC | Passing host evidence that exists | Still required to pass |
|---|---|---|
| ACC-01 Adapter maps every 002 kind | `zakat/planning_input_test.dart` (39), `data/ledger_history_test.dart` (9), `core/sha256_test.dart` (15) ([domain.md](domain.md)) | Reviewer confirmation of the mapping for kinds without a 003 movement (D-11) |
| ACC-02 Benchmark records | `zakat/benchmark_records_test.dart` (25) | Price source and licensing (003 T002, D-POL-02) |
| ACC-03 Fixtures FX-01 to FX-16 through services | `zakat/planning_fixtures_test.dart` (22): every fixture seeded through `LedgerService` and the planning service, plus two shuffle seeds and the variants. `data/planning_story_test.dart` (11) ([host.md](host.md)) | Reviewer approval of the fixtures (003 T003) |
| ACC-04 Start assertions | `zakat/start_assertion_test.dart` (12) | D-05: whether a range may feed the evaluator needs a 003 policy rule |
| ACC-05 Revision-bound recomputation | `zakat/planning_service_test.dart` (14), `zakat/planning_evaluation_test.dart` (16) ([persistence.md](persistence.md), [domain.md](domain.md)) | Emulator run (ACC-15) |
| ACC-06 Anniversary review | `zakat/anniversary_review_test.dart` (10) | D-06: what confirms an investment value at the anniversary |
| ACC-07 Immutable snapshots | `zakat/snapshot_test.dart` (18), `data/planning_repository_test.dart` (21) | None on the host |
| ACC-08 Revised estimate and withdrawal | `zakat/snapshot_test.dart`; Story 4 in `data/planning_story_test.dart` | None on the host |
| ACC-09 Payments and allocations | `zakat/payments_test.dart` (9) | D-03 and D-04: conversion, allocation and advance-payment rules need reviewer approval |
| ACC-10 Fault injection | `data/planning_transaction_test.dart` (20: 14 in-process fault points, 6 SIGKILL runs) | Emulator kill runs |
| ACC-11 Migration | `data/migrations_planning_test.dart` (19), `data/migrations_test.dart` (20, renumbered) | Upgrade of a real installed dataset on an emulator |
| ACC-12 005 ports | `zakat/planning_ports_test.dart` (7) ([ports.md](ports.md)); consumed by 005's `data/zakat_report_sources_test.dart` | None on the host |
| ACC-13 Release-scope wording and banner | `release_scope_test.dart` (20 after the T024 fixes), `presentation/zakat_planning_test.dart` (46), `zakat/policy_test.dart` (11) ([release-scope-change.md](release-scope-change.md), [presentation.md](presentation.md)) | **T024:** independent re-review of the fixes and product-owner sign-off of the deviation from 002 ACC-15 (D-13) |
| ACC-14 No new dependency; health | `pubspec.yaml` and `pubspec.lock` unchanged at the T023 gate; `flutter analyze` clean; the 2026-10-18 gate passed 1473 tests, and 1613 after the T024 fixes ([host.md](host.md), [release-scope-change.md](release-scope-change.md)) | Re-run on the current tree (see Reproduce) |
| ACC-15 Journeys on emulators and simulator | None | **Deferred (T025).** Emulator-substituted run and privacy inspection |
| ACC-16 Screen reader, large text, native Thai | None | **Deferred human gate (T026).** Review sheet: [thai-string-review.md](thai-string-review.md) |
| ACC-17 Usability with simulated histories | None | **Deferred human gate (T027)** |
| ACC-18 Shafi'i approval | None | **Deferred human gate (T002; 003 T003).** Open |

## Tasks T001-T029

Checked: 22. Open: 2 (T024, T029). Deferred: 4 (T002, T025, T026, T027). Blocked: 1 (T028). Total: 29.

| Tasks | Status | Evidence level | Blocking gate |
|---|---|---|---|
| T001, T003–T023 Prerequisites, domain, persistence, ports, release-scope change, screens, fixtures and stories, host gate | **Checked** | Host ([prerequisites.md](prerequisites.md), [domain.md](domain.md), [persistence.md](persistence.md), [ports.md](ports.md), [release-scope-change.md](release-scope-change.md), [presentation.md](presentation.md), [host.md](host.md)) | None for the host claim |
| T002 Non-provisional results under an approved policy | Deferred (scholarly) | None | 003 T003 |
| T024 Independent review of the release-scope change | Open | Review done 2026-10-18; findings fixed; re-review and sign-off not recorded | Reviewer re-review; product-owner sign-off of the 002 ACC-15 deviation |
| T025 Planning journeys and privacy inspection on emulators | Deferred (emulator) | None | Emulator and simulator runs |
| T026 Accessibility and native Thai review | Deferred (human) | Review sheet only | Testers; native Thai reviewer |
| T027 Usability with simulated histories | Deferred (human) | None | Participants and authorization |
| T028 Attach a receipt image to a payment | Blocked | None | 005 `attachments` table and image-source adapter (005 D-04) |
| T029 Handoff | **Incomplete** (this page) | None | Everything above |

## Limitations

- **Host only.** No emulator, simulator or device ran any planning journey. Planning journeys therefore have no ACC-15 evidence, and the privacy checks (no network, notification or logging) are static greps and the release-scope test.
- **Unapproved policy.** All results are provisional. The `dueProvisional` status and the 2.5% estimate carry no religious authority.
- **Deliberate 002 deviation.** The release-scope test now allows nisab, hawl and anniversary wording in the `zakatPlanning` namespace. This is not accepted until T024 is complete (D-13).
- **Thai strings.** 290 new `zakatPlanning*` keys have not been read by a native speaker.
- **No receipts.** `receiptAttached` is always false until 005 attachments are wired into payments (T028).
- **Schema.** Planning tables are part of schema v2; 005 later adds v3. A migration was tested on host only.
- **Fixtures order.** Events are seeded in recorded order. Reordering events is not a sequence the ledger allows ([host.md](host.md)).
- **Watch item.** The 002 `crash_recovery_test.dart` flake and a 5-minute SIGKILL child timeout under heavy parallel load are recorded in [host.md](host.md) and [persistence.md](persistence.md).
- **Not built:** reminders and notifications (D-08), a ledger-overview Zakat summary (D-12), restricted or disputed flags (D-07).

## Reproduce

From `izakat-thailand/apps/mobile` (see [002 quickstart](../../002-core-ledger/quickstart.md)):

```sh
export PATH="$PWD/../../.tooling/flutter/bin:$PATH"   # vendored Flutter 3.47.7 / Dart 3.13.5
flutter pub get
flutter gen-l10n
dart run build_runner build
find lib test integration_test tool -name '*.dart' ! -name '*.g.dart' ! -name 'app_localizations*.dart' -print0 \
  | xargs -0 dart format --output=none --set-exit-if-changed
flutter analyze
flutter test test/zakat test/data/planning_repository_test.dart test/data/planning_transaction_test.dart \
  test/data/migrations_planning_test.dart test/data/planning_story_test.dart
flutter test test/release_scope_test.dart test/presentation/zakat_planning_test.dart
flutter test                                            # whole host suite
git diff --stat HEAD -- pubspec.yaml pubspec.lock       # must be empty (ACC-14)
```

The 003 fixtures are read from `../../specs/003-zakat-policy/policy/fixtures.json` and are never copied.

## Open decisions

| Decision | Where recorded | Blocks |
|---|---|---|
| D-01 Scope conflict: `AGENTS.md` (personal money only) versus PRD v1.1 and the constitution (investments) | [spec](../spec.md) | Product owner to reconcile; neither document is modified here |
| D-02 Schema ordering 004 then 005 (v2 then v3) | [spec](../spec.md), [data model](../data-model.md) | Implementer confirmation at landing; the code uses v2 for 004 and v3 for 005 |
| D-03 Payment currency conversion and allocation | [spec](../spec.md) | Reviewer (PRD FR-09) |
| D-04 Advance payments (ta'jil) | [spec](../spec.md) | Reviewer |
| D-05 Date-range assertion feeding the evaluator | [spec](../spec.md) | Reviewer and 003 owner |
| D-06 What confirms an investment value at the anniversary | [spec](../spec.md) | Product owner and reviewer |
| D-07 Restricted or disputed account flags | [spec](../spec.md) | Product owner (a 002 extension) |
| D-08 Reminders and notifications | [spec](../spec.md) | Later increment |
| D-09 Restoring snapshots with an unknown policy ID | [spec](../spec.md) | 005 owner |
| D-10 SHA-256 source (in-repo `core/crypto/sha256.dart`, no package) | [spec](../spec.md), 005 D-11 | User (package policy) |
| D-11 002 operation kinds with no 003 movement kind | [spec](../spec.md) | 003 owner and reviewer |
| D-12 Nisab/hawl summary on the ledger overview | [spec](../spec.md) | Product owner, after T024 |
| D-13 Deliberate change to 002 ACC-15 (release-scope test) | [spec](../spec.md), [release-scope-change.md](release-scope-change.md) | T024 re-review and product-owner sign-off |
| D-14 003 D-POL-01 to D-POL-10 inherited | [003 handoff](../../003-zakat-policy/validation/README.md) | Shafi'i reviewer (003 T003) |
| D-15 Device, accessibility, Thai and usability validation deferred | [spec](../spec.md) | User |
| D-16 Wording for `dueProvisional`; Thai terms for nisab, hawl, anniversary | [spec](../spec.md), [thai-string-review.md](thai-string-review.md) | Product owner and native Thai reviewer |
| T024 product-owner sign-off of the 002 ACC-15 deviation | [tasks.md](../tasks.md), [release-scope-change.md](release-scope-change.md) | T024, T029 |
| Native Thai review of the planning strings (T026) | [thai-string-review.md](thai-string-review.md) | T026, ACC-16 |
