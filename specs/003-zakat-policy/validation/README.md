# Provisional Zakat policy and domain: validation index and INCOMPLETE handoff (T013)

**Recorded:** 2026-10-18.

**Handoff status:** incomplete. T013 stays unchecked because T002 (data source) and T003 (scholarly approval) are open, and T001 (independent document review) has not been recorded. ACC-09 is explicitly open and ACC-01 has no recorded review.

This page indexes the evidence that exists. **All of it is host evidence** (macOS test runner, pure Dart). No emulator, simulator, physical device, scholar or human evidence exists for this feature.

> **Scope statement.** Nothing in this handoff, the task list or the evidence implies:
> - policy approval: `provisional-2026.1` is **UNAPPROVED**, with no reviewer and no approval record;
> - a certified Zakat obligation: `isCertified` is always `false` (ACC-07);
> - a distributable build or store publication;
> - market validation.
>
> Device and human gates are deferred under the prototype device policy of 2026-10-17 (emulator-substituted evidence later; see [002 plan](../../002-core-ledger/plan.md) Phase 1). Human gates are unchanged.
>
> Passing ACC-02 to ACC-08 shows only that the code executes an unapproved engineering proposal on synthetic fixtures as written. It does not show the proposal is religiously correct. PRD step 3 may show results only as provisional until an approved version exists.

## Validation documents

| File | What it records |
|---|---|
| [domain.md](domain.md) | T004–T012 host evidence (2026-10-17): commands and counts, what each suite covers, the FX-14 fixture defect found by the runner, engineering interpretations 1–13 (all OPEN), the independent domain-code review and its fixes, and what is not covered |

Planning documents: [spec](../spec.md), [plan](../plan.md), [tasks](../tasks.md), [policy](../policy/provisional-2026.1.md), [fixtures.md](../policy/fixtures.md), [fixtures.json](../policy/fixtures.json).

There is no `policy-review.md`: the T001 document review was not recorded (see ACC-01).

## Acceptance (ACC-01 ... ACC-09)

Test files are under `apps/mobile/test/zakat/`. Counts are those recorded in [domain.md](domain.md) after the 2026-10-17 review fixes. Re-run for current numbers.

| ACC | Passing host evidence that exists | Still required to pass |
|---|---|---|
| ACC-01 Coverage table and header | The policy and fixtures documents exist ([policy](../policy/provisional-2026.1.md)). No review is recorded | T001: an independent document review recorded in `validation/policy-review.md`. The 2026-10-17 domain-code review is deliberately **not** recorded as T001 ([tasks.md](../tasks.md)) |
| ACC-02 Hijri calendar | `hijri_calendar_test.dart` (14 tests at the first run): 1900-01-01 to 2199-12-31 round trip, all fixture date pairs, FX-12 clamp | Nothing on the host. Calendar convention is D-POL-08 |
| ACC-03 Threshold, FX, selection | `nisab_test.dart` (10), `selected_base_test.dart` (14 at the first run): FX-01, FX-02, FX-11, FX-13, 30-day window, stale and undecided cases | Benchmark price source (T002, D-POL-02) |
| ACC-04 Hawl fixtures | `hawl_test.dart` (31 at the first run): FX-03 to FX-10 and FX-14 to FX-16 with statuses, dates, reasons and timelines | Reviewer approval of the engineering interpretations in [domain.md](domain.md) |
| ACC-05 Estimate | `estimate_test.dart` (13): FX-03, 07, 08, 09, 12, two consecutive anniversaries, outstanding obligations persist | Reviewer approval (D-POL-06, D-POL-09) |
| ACC-06 Fixture runner | `policy_fixtures_test.dart` (28): all of FX-01 to FX-16, variants, negative checks, alternatives not produced. `domain_review_test.dart` holds the regression tests for the independent review | Independent re-review of the fixture correction (FX-14) and the 2026-10-17 rule changes |
| ACC-07 No certification | `policy_test.dart` (10 at the first run, 11 since the 004 T024 fixes): unapproved status, label keys, `isCertified == false` | Certified presentation is undefined until step 3; stays false even for an approved version |
| ACC-08 Purity and health | `policy_test.dart` purity checks; `release_scope_test.dart` (002); `flutter analyze` clean and no dependency change at 2026-10-17 | Re-run on the current tree (see Reproduce) |
| ACC-09 Shafi'i approval | None | **Deferred human gate (T003).** The owner records an al-Majmūʿ citation for every rule and approves a policy version and fixtures (PRD §3). Open |

## Tasks T001-T013

Checked: 9. Open: 2. Deferred: 2. Total: 13.

| Tasks | Status | Evidence level | Blocking gate |
|---|---|---|---|
| T001 Independent policy and fixture review | Open | None recorded as T001 | A reviewer to examine the policy rule by rule against PRD §3 |
| T002 Benchmark price and FX data source | Deferred (product and licensing) | None | Product owner and reviewer (D-POL-02, D-POL-03) |
| T003 Shafi'i review and approval | Deferred (scholarly) | None | A named qualified reviewer |
| T004–T012 Calendar, policy model, threshold, base, timeline, state machine, estimate, fixture runner, purity | **Checked** | Host ([domain.md](domain.md)) | None for the host claim |
| T013 Handoff | **Incomplete** (this page) | None | T002, T003 |

## Limitations

- **Host only.** The domain is pure Dart. Nothing ran on an emulator, simulator or device, and none is needed to run it. No integration test exists for this feature.
- **Unapproved policy.** Every rule is OPEN. Fixtures are synthetic and proposed. The fixture runner can only show that code matches the document.
- **No data source.** Benchmark prices and FX rates are user-entered and dated; no feed or provider is chosen (T002).
- **Review gaps.** The 2026-10-17 fixes and new rules (OWN-07, HWL-03, HWL-04, HWL-09, CHR-01, FXR-02) have had no independent re-review ([domain.md](domain.md), "Not covered here").
- **Interpretations.** Thirteen engineering interpretations are open for the reviewer.
- **Calendar range.** An anniversary beyond 2199-12-31 is reported as unknown.
- **Persistence and UI** are not part of this feature. They are built in [004](../../004-zakat-planning/validation/README.md).
- **PRD dependency.** Written against PRD v1.1 with working-tree sha256 `e169c28e36faefa685fa55f0ed4b0596a27878a0785875e940bfa12336ece82d`, which was uncommitted when recorded. Re-check every PRD citation if the committed PRD differs.

## Reproduce

From `izakat-thailand/apps/mobile` (see [002 quickstart](../../002-core-ledger/quickstart.md)):

```sh
export PATH="$PWD/../../.tooling/flutter/bin:$PATH"   # vendored Flutter 3.47.7 / Dart 3.13.5
flutter pub get
flutter gen-l10n
dart run build_runner build
dart format --output=none --set-exit-if-changed lib/features/zakat test/zakat
flutter analyze
flutter test test/zakat                                 # domain suites
flutter test test/zakat/policy_fixtures_test.dart       # ACC-06 (reads ../../specs/003-zakat-policy/policy/fixtures.json)
flutter test                                            # whole host suite
```

## Open decisions

| Decision | Where recorded | Blocks |
|---|---|---|
| D-SCOPE-01: `AGENTS.md` (personal money only) versus PRD v1.1 and the constitution (user-declared investments) | [spec](../spec.md) | Reconciliation by the product owner. Neither document is modified here |
| D-POL-01 Gold versus silver benchmark | [spec](../spec.md) | Reviewer (T003) |
| D-POL-02 Benchmark price provider and licensing | [spec](../spec.md) | Product owner and reviewer (T002) |
| D-POL-03 Valuation frequency and validity window | [spec](../spec.md) | Reviewer |
| D-POL-04 Declared investments in status and amount | [spec](../spec.md) | Reviewer and product owner |
| D-POL-05 User-attested start yielding `dueProvisional` | [spec](../spec.md), [domain.md](domain.md) interpretation 4 | Reviewer |
| D-POL-06 Single hawl (RCP-01) versus per-receipt hawl (RCP-02) | [spec](../spec.md) | Reviewer |
| D-POL-07 Price-only crossings | [spec](../spec.md) | Reviewer |
| D-POL-08 Hijri convention and day boundary | [spec](../spec.md) | Reviewer |
| D-POL-09 Debts, advance payments, prior unpaid Zakat | [spec](../spec.md) | Reviewer |
| D-POL-10 Hawl completion at close versus start of day | [spec](../spec.md) | Reviewer |
| PRD v1.1 is uncommitted: the dependency hash `e169c28e...ece82d` refers to a working-tree file | [spec](../spec.md) header | Committing the PRD, then re-checking citations |
| Interpretations 1–13 | [domain.md](domain.md) | Reviewer |
