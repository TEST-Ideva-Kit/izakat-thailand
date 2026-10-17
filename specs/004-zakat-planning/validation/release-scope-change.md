# Release-scope test change (T015, D-13) — awaiting independent review (T024)

**Date:** 2026-10-18. **Policy:** `provisional-2026.1`, **UNAPPROVED**. Host evidence only. This change deliberately deviates from 002 ACC-15 / FR-021 for the Zakat planning namespace only. It is **not** accepted until a reviewer who did not write it completes T024 and the product owner signs off the deviation. T024 stays unchecked.

## Before (002 T035)

`apps/mobile/test/release_scope_test.dart` applied one rule everywhere: no ARB key or value in `app_en.arb` / `app_th.arb`, and no route in `lib/app/routes.dart`, may match `_forbiddenWording` (`nisab|hawl|haul|zakat due|is due|due date|eligib|login|log in|sign in|sign up|password|account login|นิศอบ|นิสาบ|ฮาวล์|ฮัวล์|ถึงกำหนด|ครบรอบ|เข้าสู่ระบบ|รหัสผ่าน|สมัครสมาชิก|มีสิทธิ์`). Two other suites repeated parts of it: `test/presentation/app_test.dart` ("no obligation status, eligibility claim or login wording", every ARB value) and the 003 `test/zakat/policy_test.dart` ("no route, ARB key or widget references the zakat domain", no file outside `lib/features/zakat/` mentions `features/zakat`).

## After (plan.md, "Release-scope test update")

`_forbiddenWording` is unchanged. The test is now a set of pure checker functions, used both on the repository and on injected samples:

| Rule | What the test asserts |
|---|---|
| 1 Unchanged global rule | Every ARB key that does not start with `zakatPlanning`, its value, and every route still fail on `_forbiddenWording`. |
| 2 Planning terms only in the namespace | `_planningTerms` = `nisab\|hawl\|haul\|นิศอบ\|นิสาบ\|ฮาวล์\|ฮัวล์\|ครบรอบ`. A `zakatPlanning` key or value, with those terms removed, must not match `_forbiddenWording` (so `zakat due`, `is due`, `due date`, `eligib`, `ถึงกำหนด`, `มีสิทธิ์`, login and password wording stay banned there). |
| 3 No obligation claims | No `zakatPlanning` value matches `_obligationClaims` — English `you owe\|owed\|must pay\|pay now\|settled\|accepted by\|certified\|obligation`; Thai `คุณต้องจ่าย\|ต้องจ่าย\|ต้องชำระ\|ค้างจ่าย\|ค้างชำระ\|จ่ายทันที\|ชำระทันที\|จ่ายครบ\|ชำระครบ\|ได้รับการยอมรับ\|ได้รับการรับรอง\|รับรองแล้ว\|ภาระ\|หนี้` — except the three label keys, which must equal their approved texts exactly (English from plan.md; Thai fixed in the test, pending T026). |
| 4 Labels present | Both ARB files contain `zakatPlanningSelectedScopeLabel`, `zakatPlanningProvisionalLabel`, `zakatPlanningUnapprovedPolicyLabel` with non-empty values; the English values are "Based on the assets and amounts you selected.", "Provisional planning estimate — not a ruling and not a certified obligation." and "Policy {policyId}: not approved by a qualified Shafi'i reviewer." |
| 5 Namespace confined | Outside `lib/features/zakat/presentation/` (and the generated `lib/l10n/` classes that define the getters), no Dart file uses a `.zakatPlanning…` getter, except `zakatPlanningEntryTitle` and `zakatPlanningEntrySubtitle` in `lib/features/ledger/presentation/overview_screen.dart`; those two values must not match `_planningTerms`. (The planning route constants are therefore named `AppRoutes.planning…`.) |
| 6 Banner on every planning screen | Every `*_screen.dart` under `lib/features/zakat/presentation/` contains `PlanningScaffold(` and no direct `Scaffold(`; `planning_scaffold.dart` renders `ProvisionalBanner(`. |
| 7 Routes | Every `static const … = '/zakat-planning…'` route in `routes.dart` is built (`AppRoutes.x => page((…) => Screen(`) with a widget class declared in a `*_screen.dart` of that directory. |

The package-closure, Android-manifest and no-socket tests are unchanged.

**Negative self-checks** (group "negative self-checks: the matchers reject injected samples"): `Nisab` in a non-planning English key and `ฮาวล์` in a Thai one; `Zakat due today`, `Is due`, `Eligible` and `ถึงกำหนด` in a planning key; `You owe 10,000.00 THB`, `Zakat settled`, `คุณต้องจ่ายซะกาต` and `ชำระครบแล้ว` in a planning key; a changed provisional label and a missing selected-scope label; a planning getter used from `history_screen.dart` and a non-entry getter from `overview_screen.dart`; `Hawl status` as the entry-tile title; a `*_screen.dart` without `PlanningScaffold` and with a direct `Scaffold(`; an unmapped `/zakat-planning/sample` route and a `/zakat-planning/hawl` route name. Each is rejected with the exact expected violation.

**Rendering evidence.** Static checks cannot prove rendering. `test/presentation/zakat_planning_test.dart` pumps every `/zakat-planning` route (8, the review with an anniversary argument) through `AppRouter` in English and Thai and finds the three label texts inside `ProvisionalBanner`, no dismiss control in it, and one merged screen-reader node with all labels (ACC-13).

## Test-first record

1. The updated test was written before any ARB key or screen existed. Run against the unchanged 002 ARB: rule 1 **passed** (every non-planning key and route), the package, manifest and socket tests passed; rules 2–4 **failed** with `missing label` for the three keys in both files; rules 6–7 failed (no `lib/features/zakat/presentation/`); the self-checks that depend on the labels failed for the same reason.
2. After the ARB keys, screens and routes: `flutter test test/release_scope_test.dart` **13 passed** (2026-10-18).

## Collateral changes to suites that repeated the old rule

Both are part of this deliberate change and are in scope for T024.

| Suite | Change | Why |
|---|---|---|
| `test/presentation/app_test.dart`, "no obligation status, eligibility claim or login wording" (002 T022) | Skips keys starting with `zakatPlanning`; every other ARB value is still checked with the same regex. | Duplicate of release-scope rule 1; the namespace is governed by rules 2–4. |
| `test/zakat/policy_test.dart`, "no route, ARB key or widget references the zakat domain" (003 T012) | Exempts exactly `lib/app/routes.dart` and `lib/app/dependencies.dart`. | The 004 plan wires the planning service and routes in the composition root. **Gap G7 raised against 003** (as G4 was in prerequisites.md): the 003 owner should confirm the exemption or move the check into the release-scope test. |

The 002 string `noCalculationNotice` was revised so it stays true: "Ledger screens only record what you enter. Zakat planning is provisional and does not decide what is zakatable." (Thai in `thai-string-review.md`). It was kept to roughly the old length so the 002 shell layouts are unchanged (a longer first draft pushed a button off-screen in four `app_test.dart` bootstrap tests; the text was shortened instead of changing those tests).

## Rationale

002 ACC-15 banned planning wording because no planning feature existed. 004 adds one, behind the availability guard and always under the provisional labels. Narrowing the ban to one namespace, confined to planning presentation files and to screens that render the banner, keeps the 002 guarantee for every ledger screen and route while letting planning screens name nisab, hawl and anniversaries. Obligation claims stay banned everywhere, including inside the namespace.

## Reviewer request (T024 — open)

A reviewer who did not write T015 checks, and records findings here:

- [ ] the global rule is unchanged outside the namespace and for all routes;
- [ ] the namespace allows only the planning terms;
- [ ] obligation claims are rejected and the label texts are exact;
- [ ] the namespace is confined to planning presentation and every planning screen renders the banner;
- [ ] the negative self-checks fail as intended;
- [ ] the two collateral suite changes (app_test, 003 policy_test G7) are acceptable;
- [ ] product-owner sign-off of the deviation from 002 ACC-15.

The Thai obligation list and the Thai label texts also need the native reviewer (T026).
