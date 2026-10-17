# Release-scope test change (T015, D-13) — T024 review findings (rounds 1 and 2) resolved, pending re-review and product-owner sign-off

**Date:** 2026-10-18. **Policy:** `provisional-2026.1`, **UNAPPROVED**. Host evidence only. This change deliberately deviates from 002 ACC-15 / FR-021 for the Zakat planning namespace only. It is **not** accepted until a reviewer who did not write it completes T024 and the product owner signs off the deviation. An independent review was done on 2026-10-18; its findings and their resolutions are in [T024 independent review](#t024-independent-review-2026-10-18). T024 stays unchecked: the fixes need a re-review and the product-owner sign-off is a human gate.

## Before (002 T035)

`apps/mobile/test/release_scope_test.dart` applied one rule everywhere: no ARB key or value in `app_en.arb` / `app_th.arb`, and no route in `lib/app/routes.dart`, may match `_forbiddenWording` (`nisab|hawl|haul|zakat due|is due|due date|eligib|login|log in|sign in|sign up|password|account login|นิศอบ|นิสาบ|ฮาวล์|ฮัวล์|ถึงกำหนด|ครบรอบ|เข้าสู่ระบบ|รหัสผ่าน|สมัครสมาชิก|มีสิทธิ์`). Two other suites repeated parts of it: `test/presentation/app_test.dart` ("no obligation status, eligibility claim or login wording", every ARB value) and the 003 `test/zakat/policy_test.dart` ("no route, ARB key or widget references the zakat domain", no file outside `lib/features/zakat/` mentions `features/zakat`).

## After T015 (plan.md, "Release-scope test update")

This section records the change as first written; the current rules are in [Rules after the T024 fixes](#rules-after-the-t024-fixes).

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

002 ACC-15 banned planning wording because no planning feature existed. 004 adds one, behind the availability guard and always under the provisional labels. Narrowing the ban to one namespace, confined to planning presentation files and to screens that render the banner, keeps the 002 guarantee for every ledger screen and route while letting planning screens name nisab, hawl and anniversaries. Obligation claims stay banned everywhere: in every ARB value inside and outside the namespace (except the three exact labels and two pinned negated disclaimers, see below), in every route name, and in every text rendered by the planning widget tests. (Before the T024 fixes this sentence was not true: `_obligationClaims` ran only on `zakatPlanning` values.)

## T024 independent review (2026-10-18)

An independent reviewer (did not write T015) probed the guard after the 005 capture/recovery screens were merged (173 new EN/TH keys: inbox, backup, restore). Findings and resolutions, all under `apps/mobile/`:

| # | Severity | Finding | Resolution |
|---|---|---|---|
| 1 | MAJOR | `_obligationClaims` missed realistic phrasings (`Amount due`, `Zakat payable`, `You'll owe`, `Owing`, `You should pay`, `Pay 2,500 THB`, `Paid in full`, `Obligatory`, `Wajib`, `Outstanding zakat`, `Required zakat`; Thai ควรจ่าย, ซะกาตที่ต้องออก, ถึงเวลาออกซะกาต, ครบกำหนดจ่ายซะกาต, ซะกาตเป็นวาญิบ, ยอดค้าง, จ่ายซะกาตแล้วครบถ้วน, ชำระเรียบร้อย). `owed`/`settled` also matched "allowed"/"unsettled". | List extended (see rules below); `\b` on English alternatives only (Dart's `\b` is ASCII-based and never matches between Thai characters); `owed`, `owing`, `owe`, `settled` bounded by `\b`. Every reviewer probe and every new term is an injected negative sample; "Allowed", "Unsettled", "Showing", "Following", "Borrowing", "Payment", "Repay later" are asserted not to match. The Thai list goes to native review (T026, [thai-string-review.md](thai-string-review.md) question 2). Added: `\bpay ` + amount (EN) and จ่าย/ชำระ + amount (TH), needed for the reviewer's `Pay 2,500 THB` probe. This required one rewording: Thai `zakatPlanningPaymentLine` จ่าย {amount} วันที่ {date} (readable as "pay {amount}") → จ่ายแล้ว {amount} วันที่ {date} ("paid"); English unchanged; `flutter gen-l10n` rerun. |
| 2 | MAJOR | Values and routes were matched raw: NBSP, double spaces, hyphens, line breaks and zero-width characters evaded every rule. | `normalizeWording` removes U+00AD, U+200B–U+200D, U+2060, U+FEFF and collapses runs of whitespace (incl. NBSP U+00A0, U+202F, line breaks) and hyphen/dash/minus variants (U+2010–U+2015, U+2212, `-`) to one space, before rules 1–3, the entry-tile check, route names and rendered text. Self-checks: `zakat` NBSP `due`, `zakat  due`, `Zakat-due`, `Zakat`–`due`, soft hyphen + ZWSP, `must\npay`, `must` NBSP `pay`, `pay`‑`now`, ต้อง ZWSP จ่าย, ต้อง U+2060 ชำระ, ค้าง U+FEFF จ่าย, `Hawl is` U+202F `due`, `Log-in`, routes `/zakat-due`, `/log-in`, `/pay-now` and a double-quoted `"/login"` (the route literal matcher now accepts both quote styles). |
| 3 | MAJOR | The Rationale claimed obligation claims are banned everywhere; `_obligationClaims` ran only on `zakatPlanning` values. | Rule 1 now also rejects obligation claims in every non-namespace value and every route name. Allowlist (`_negatedDisclaimers`): only the two **Thai** values below, each pinned to its exact current text so any edit is checked again (the English texts do not match and are not allowlisted). No 005 key needed an exemption. The Rationale is now true. |
| 4 | MAJOR | The "no logging, analytics, network or literal UI strings" scan in `test/presentation/app_test.dart` covered only `lib/main.dart`, `lib/app/` and ledger presentation. | It now scans every `lib/features/*/presentation/` directory recursively (ledger, capture, recovery, zakat, and any added later; `lib/features/reports/` has no presentation layer) and asserts the four known directories are present. Test-first: the widened scan failed before these code changes. The wider scan found four literal-led `Text('…')` calls: the reviewer's bullet `Text('• ${…}')` (`snapshots_screen.dart`) is now a `PlanningStatusLine` with an `Icons.arrow_right` icon (the widget test expects the cause text without the bullet); three interpolation-only texts (`'${a} · ${b}'` in 005 `capture_review_screen.dart`, `'${reached}\n${date}'` in `planning_home_screen.dart` and `timeline_screen.dart`) now use `[…].join(…)`, the pattern the ledger screens already use. Rendered strings are identical. No logging, analytics or network use was found. |
| 5 | MINOR | 003 `test/zakat/policy_test.dart` (G7) exempted `lib/app/routes.dart` and `lib/app/dependencies.dart` wholesale. | Line-level allowlist per file: `routes.dart` may only `import '../features/zakat/presentation/<name>_screen.dart'` or `…/application/planning_service.dart`; `dependencies.dart` may only import `…/application/planning_service.dart`, `…/application/planning_availability.dart` and `…/application/policy_evaluator.dart' show knownPolicies` (the policy list it already used; no `data/` import is needed). Any other line mentioning `features/zakat` fails, including `features/zakat/domain`. New self-check with six rejected samples. Residual (not in scope, recorded for the 003 owner): the check matches the text `features/zakat`, so feature-relative imports such as `../../zakat/application/…` (used by the 005 reports and recovery services) are not seen by it; release-scope rule 7's new reverse check covers planning screens in any file. |
| 6 | MINOR | `zakat_planning_test.dart` had its own English-only `_obligation` regex (a third diverging copy) and skipped only the English provisional label. | One copy of `forbiddenWording`, `planningTerms`, `obligationClaims` and `normalizeWording` in `test/support/scope_wording.dart`, used by `release_scope_test.dart` and the widget test. `_expectNoObligation(tester, l10n)` checks every rendered text in English and Thai against `obligationClaims` and against `forbiddenWording` with planning terms removed (so `eligib` and the old `\bdue\b` stay covered), skipping only the three exact label texts of the active locale. The overview check uses the shared `planningTerms`. |
| 7 | MINOR | Rule 7 missed typed constants (`static const String x = '/zakat-planning…'`) and had no reverse check. | Constants: `static (const\|final) (String )?name = '…'` or `"…"`. Arms are collected as a list (two arms for one route are both checked) and a `when` guard may contain `!=`. Reverse: each planning screen class must be constructed in `routes.dart` only by `/zakat-planning` arms (count of `Screen(` equals the number of planning arms building it), and no Dart file under `lib/` other than planning presentation and `routes.dart` may name it. Self-checks: typed constant, a planning route built with `HistoryScreen`, `SnapshotsScreen` built by `/history`, `SnapshotsScreen` pushed from a recovery screen. |
| 8 | MINOR | Rule 6 only checked that `PlanningScaffold(` appeared somewhere in each screen file. | Each widget class in a `*_screen.dart` (the State's `build` for a StatefulWidget) must have `build` written as `=> PlanningScaffold(` or `{ … return PlanningScaffold(` where everything before that return is balanced and contains no `return`, `if`, `else`, `switch`, `for`, `while`, `do`, `try` or `catch`. Self-checks: an early `if (busy) return …;` and a scaffold only in an unused helper. Residual risk (documented, not checked statically): dialogs and bottom sheets opened from a planning screen are not under the banner; a helper widget class added to a `*_screen.dart` must itself return the scaffold (so helpers belong in other files); the parse is textual, not an AST. The widget tests still pump every route and find the banner. |
| 9 | MINOR | The timeline's saved-estimate line lacked the policy line. | `timeline_screen.dart` shows `zakatPlanningPolicyLine(snapshot.policyId)` under each saved estimate. Test-first: the T020 widget test now opens the timeline after saving and expects the policy line (failed in English and Thai before the fix). |
| 10 | MINOR | Missing negative self-checks. | Added: forbidden key name inside the namespace (`zakatPlanningLoginHint`), changed Thai provisional label, a planning route mapped to a non-planning screen class, a typed route constant, whitespace/ZWSP/dash variants, obligation claims outside the namespace, and a changed pinned disclaimer. |
| — | (also) | Add `ครบกำหนด` to the global 002 `_forbiddenWording` if no non-planning string uses it. | No string (planning or not, EN or TH) uses it; added. It is in the obligation list too. |

**Pinned negated disclaimers (rule 1 exemptions).**

| File | Key | Pinned text | Why it is not a claim |
|---|---|---|---|
| `app_th.arb` | `noCalculationNotice` (002, revised by 004 T015) | หน้าบัญชีเงินบันทึกเฉพาะสิ่งที่คุณกรอก การวางแผนซะกาตเป็นเพียงการประมาณการชั่วคราว และไม่ได้ตัดสินว่าทรัพย์สินใดต้องจ่ายซะกาต | "…and does **not** decide which assets are zakatable"; ต้องจ่ายซะกาต is the object of a negated verb. English "…does not decide what is zakatable." does not match. |
| `app_th.arb` | `selectionExplanation` (002) | นี่เป็นการเลือกของคุณเอง ไม่ใช่การวินิจฉัยว่าทรัพย์สินใดต้องจ่ายซะกาต | "This is your own choice, **not** a ruling on which assets are zakatable." English "It is not a ruling on what is zakatable." does not match. |

Both are flagged for the native reviewer (T026), who may reword them to avoid ต้องจ่าย and remove the exemption.

### Rules after the T024 fixes

Matchers: `apps/mobile/test/support/scope_wording.dart`. Every value, route name and rendered text is first passed through `normalizeWording`.

- `forbiddenWording` = the 002 list plus `ครบกำหนด`.
- `planningTerms` = unchanged.
- `obligationClaims` — English: `you owe`, `\bowe\b`, `\bowed\b`, `\bowing\b`, `must pay`, `pay now`, `\bsettled\b`, `accepted by`, `certified`, `obligat`, `\bdue\b`, `payable`, `outstanding`, `\bwajib`, `\bfard`, `mandatory`, `should pay`, `need to pay`, `to pay\b`, `\bpay ` followed by a digit, `{`, `฿` or `thb`, `paid in full`, `fully paid`, `required zakat`. Thai: the T015 list, plus ค้าง, ควรจ่าย, ควรชำระ, ต้องออก, ออกซะกาต, ครบกำหนด, กำหนดจ่าย, วาญิบ, วาจิบ, ฟัรฎู, จ่าย/ชำระ + optional space + digit/`{`/฿, จ่าย/ชำระ/ออก followed within 20 characters by ครบถ้วน, ชำระเรียบร้อย. Case-insensitive.

| Rule | What the test asserts now |
|---|---|
| 1 | Every non-namespace key and value and every route name (single- or double-quoted) fail on `forbiddenWording`; every non-namespace value and every route name also fail on `obligationClaims`, except the two pinned disclaimers. |
| 2 | Unchanged, on normalized values. |
| 3 | Unchanged (labels exact, raw comparison), with the extended list on normalized values. |
| 4 | Unchanged. |
| 5 | Unchanged (entry-tile values normalized before the planning-term check). |
| 6 | Each screen widget's `build` returns `PlanningScaffold` as above; no direct `Scaffold(`; `planning_scaffold.dart` renders `ProvisionalBanner(`. |
| 7 | Every `/zakat-planning` constant (typed or untyped) is built by arms whose screens are declared in planning presentation; every planning screen is built only by `/zakat-planning` arms and named by no other `lib/` file. |

The widget test (`test/presentation/zakat_planning_test.dart`) applies `obligationClaims` and `forbiddenWording` (planning terms removed) to every rendered text in both languages, except the three labels.

### Test-first record (T024 fixes)

1. The new self-checks were added to `test/release_scope_test.dart` before any checker change. Against the T015 checkers: **14 passed, 6 failed**. The failures were: the reviewer's obligation probes not rejected; "Allowed"/"Unsettled" falsely rejected; obligation claims outside the namespace not rejected; whitespace/dash variants not rejected; the typed route constant not reported; a `build` that does not return the scaffold not reported. One new test already passed (forbidden key name inside the namespace, changed Thai label), as did the `HistoryScreen` half of the route test: missing coverage, not missing behaviour. The reverse rule 7 self-checks (`SnapshotsScreen` built by `/history`, pushed from a recovery screen) and the `Log-in` sample were added together with the checkers, because the reverse check needs the new `lib:` argument.
2. The widened `app_test.dart` scan failed on the unchanged presentation code; the T020 widget test's new timeline policy-line expectation failed in English and Thai before the timeline fix.
3. After the checker changes the repository failed rule 3 on Thai `zakatPlanningPaymentLine` (จ่าย {amount}); reworded. Then all passed.

### Results (2026-10-18, Flutter 3.47.7, Dart 3.13.5)

- `flutter test test/release_scope_test.dart`: **20 passed** (13 before).
- `flutter test test/zakat/policy_test.dart`: **11 passed**.
- `flutter test test/release_scope_test.dart test/zakat/policy_test.dart test/presentation/app_test.dart test/presentation/zakat_planning_test.dart`: **130 passed**.
- `flutter gen-l10n` ok; `flutter analyze`: no issues; `dart format` on hand-written files: 0 changed.
- Full `flutter test`: **1613 passed, 0 failed** (baseline before these fixes 1605: +7 release-scope tests, +1 policy test; the known flakes did not occur).

## T024 review round 2 (2026-10-18)

A second independent pass over the round 1 fixes (after 005 `541fcf6` added the reports screens). Findings and resolutions, all under `apps/mobile/`:

| # | Severity | Finding | Resolution |
|---|---|---|---|
| R1 | MAJOR | Rule 5 and the 003 G7 check matched URI text, so feature-relative imports (`import '../../zakat/presentation/planning_text.dart';` from a ledger screen) were invisible; only the getter use was checked. | New shared resolver `test/support/dart_imports.dart`: every `import`, `export` and `part` directive (from a line start to `;`, so multi-line directives count; every URI of a conditional import; percent-escapes decoded) is resolved to a repository path — relative URIs against the file's directory, `package:mobile/` to `lib/`; `dart:` and other packages are ignored. Rule 5 now also fails when a Dart file under `lib/` outside `lib/features/zakat/`, other than `lib/app/routes.dart`, resolves to anything under `lib/features/zakat/presentation/`. Self-checks (all rejected): the reviewer's two samples (feature-relative from a ledger screen, `package:mobile/…/planning_scaffold.dart` from the overview), an `export … show PlanningScaffold`, a multi-line double-quoted import with `as`, a conditional import, and an import from `lib/app/app.dart`. Not rejected: `routes.dart`, files inside the feature, a ledger import of `zakat/application/`, `package:other/…`, `dart:io` and a commented-out import. |
| R2 | MINOR | G7 in `test/zakat/policy_test.dart` had the same blind spot; the 005 services and reports import the feature with `../../zakat/…`. | The G7 check uses the same resolver. Each resolved directive into `lib/features/zakat/` is rendered `import <target> [combinators]` and must match the per-file pattern of an exact allowlist of what is imported today (listed in [prerequisites.md](prerequisites.md) G7): `routes.dart` (screens, planning service), `dependencies.dart` (service, availability, `policy_evaluator.dart show knownPolicies`), 005 `backup_service.dart` (`data/planning_queries.dart show referencedPolicyIdsOf`), 005 `report_service.dart` (`application/planning_ports.dart`, `data/planning_sources.dart`, which `ReportService.withPlanningSources` uses), 005 `report_models.dart` (`application/planning_ports.dart`, `application/planning_models.dart` with its three label-key names), 005 `reports_screen.dart` (`application/planning_ports.dart`). No export is allowed and no allowlisted file may import `lib/features/zakat/domain/`. Every other line mentioning `features/zakat` (comments, strings, ARB values) still fails. Self-checks: 13 rejected samples (the six round 1 samples plus feature-relative domain, data-without-`show`, export, reports screen importing `planning_sources.dart`, `package:mobile/…/domain` from `report_models.dart`, report service importing the planning service, overview importing `planning_ports.dart`) and a domain import from each allowlisted file. The 003-owner confirmation stays open (prerequisites.md G7). |
| m1 | MINOR | Obligation list gaps: EN `overdue`, `unpaid`, `dues`, `liable`, "payment/zakat (is) (now) required"; TH ถึงเวลาจ่าย, ถึงเวลาชำระ, ต้องให้, ต้องบริจาค, ฟัรดู; and a plain space or NBSP inside a Thai pair (ต้อง จ่าย, ต้อง NBSP ชำระ) evaded the Thai patterns. | Added EN `overdue`, `unpaid`, `\bdues\b`, `\bliable\b` (bounded so "reliable" passes), `(?:payment\|zakat) (?:is )?(?:now )?required`; TH ถึงเวลาจ่าย, ถึงเวลาชำระ, `ต้อง(?:ให้\|บริจาค)`, ฟัรดู. `normalizeWording` now also removes the one space left between two Thai characters (after NBSP and other separators collapse to a space), so every Thai pattern tolerates it — for ARB values, route names and rendered text alike. Self-checks: the 13 new phrasings plus ต้อง จ่าย, ต้อง NBSP ชำระ, ควร + two spaces + จ่าย, ถึงเวลา + U+202F + จ่าย, ต้อง บริจาค, ชำระ เรียบร้อย, each rejected inside and outside the namespace; "Reliable", "Residues", "This field is required.", "Reason for this change (required)" pass. One existing string tripped: Thai `zakatPlanningHelpRestrictedOrDisputed` …ต้องให้ผู้ตรวจทานพิจารณา… ("needs to have a reviewer decide", but ต้องให้ also reads "must give") → …ผู้ตรวจทานต้องพิจารณา… ("the reviewer must decide"); English unchanged ("A reviewer needs to decide how it counts."); `flutter gen-l10n` rerun; recorded in [thai-string-review.md](thai-string-review.md). No other EN/TH string (including the 005 reports, backup and capture strings with "required") trips; no exemption was added. |
| m2 | MINOR | The literal-UI scan in `test/presentation/app_test.dart` caught only `Text('…')`. | It also rejects a string literal right after `labelText:`, `hintText:`, `helperText:`, `tooltip:`, `semanticsLabel:` or `title:` (so `title: Text('…')` and `title: '…'`), and a non-empty literal `?? '…'` fallback (`?? ''` stays allowed), across `lib/main.dart`, `lib/app/` and every `lib/features/*/presentation/`. In-test self-check: 11 samples rejected, 4 l10n or empty-fallback forms accepted. Hits fixed: 002 `fx_editor.dart` `vm.quoteCode ?? '…'` / `vm.baseCode ?? '…'` → new 002 key `fxCurrencyPending` (`…` in EN and TH); interpolation-only `labelText: '$label · ${…}'` in `start_date_screen.dart` and two `semanticsLabel: '${…}, ${…}'` in 002 `observation_screen.dart` → `[…].join(…)` (the round 1 pattern). Rendered strings are identical. |
| — | (also) | Should the reports view of saved planning estimates (005 `AssessmentReportScreen`, outside planning presentation, `reports*` keys) be covered by a banner rule? | **Yes, rule 8 (light static check).** Rule 6 stays scoped to planning presentation: the reports screen is 005-owned, renders no `zakatPlanning*` getter and has its own reports-owned non-dismissible `_ProvisionalBanner`. Rule 8: every widget State in `lib/features/reports/presentation/` that calls `readAssessments(` has a build that returns `_ReportScaffold` (same no-early-return parse as rule 6) whose first child is `_ProvisionalBanner()`; that banner shows `l10n.reportsProvisionalLabel` and contains no `Dismissible`, `onDismiss`, `onClose`, `IconButton`, other `…Button(` or `setState`; at least one such State exists. Self-checks: banner removed, banner not first, an early `return`, a close button in the banner, the provisional label removed, no estimates screen. The 005 widget test (`test/presentation/reports_test.dart`) still finds the banner at runtime. |

### Rules after round 2

| Rule | Change |
|---|---|
| 1–3 | Extended `obligationClaims` (m1); `normalizeWording` also removes the space between two Thai characters. |
| 5 | Plus: no `lib/` Dart file outside `lib/features/zakat/` except `routes.dart` imports, exports or parts any file under `lib/features/zakat/presentation/` (resolved URIs). |
| 8 | New: the reports estimates screen opens with its own non-dismissible provisional banner. |
| G7 (003 test) | Resolved-directive allowlist per file (R2). |

### Test-first record (round 2)

1. The new self-checks were written before any checker change: in `test/release_scope_test.dart` the m1 phrasings (first failure: "Zakat overdue" not rejected) and R1 import samples (against a stub checker returning nothing); in `test/zakat/policy_test.dart` the R2 samples (the text matcher reported raw lines and missed every feature-relative sample); in `app_test.dart` the m2 literal samples (`labelText: 'Amount'` not matched). All three suites failed.
2. After the checker changes the repository failed rule 3 on Thai `zakatPlanningHelpRestrictedOrDisputed` (ต้องให้) and the widened literal scan on `fx_editor.dart`, `start_date_screen.dart` and `observation_screen.dart`; fixed as above. The R1 and R2 checks passed on the real `lib/` at once (no current violation).
3. Rule 8: real-code test and self-checks added against a stub; the self-checks failed, then passed with the checker.

### Results round 2 (2026-10-18, Flutter 3.47.7, Dart 3.13.5)

- `flutter test test/release_scope_test.dart`: **24 passed** (20 before: + m1 wording, + R1 imports, + rule 8 and its self-check).
- `flutter test test/zakat/policy_test.dart`: **11 passed** (the round 1 G7 self-check replaced by the resolved-import one).
- `flutter test test/release_scope_test.dart test/zakat/policy_test.dart test/presentation/app_test.dart test/presentation/zakat_planning_test.dart test/presentation/reports_test.dart`: **153 passed** (the widget suites apply the extended matchers and Thai-space normalization to every rendered text).
- `flutter gen-l10n` ok; `flutter analyze`: no issues; `dart format` on hand-written changed files: 0 changed.
- Full `flutter test`: **1636 passed, 0 failed** (baseline 1632 at `541fcf6`; +4 release-scope tests; the known flakes did not occur).

## Final review fixes (2026-10-18)

`obligationClaims` (`test/support/scope_wording.dart`) now also rejects EN `\bsettle\b` and `\bpay (?:your )?zakat\b`, and TH `ยังไม่(?:ได้)?(?:จ่าย|ชำระ)`. The new self-check in `release_scope_test.dart` ("settlement, pay-zakat and not-yet-paid phrasings") failed first. It injects samples, including spacing and zero-width variants, and checks that "Settlement date", "Unsettled", "Payment of zakat recorded" and "Prepay zakat" are not flagged. No shipped ARB string matches the new patterns, so no string was reworded and no disclaimer was pinned. The new Thai pattern also needs the native reviewer (T026). Full host suite: 1645/1645 passed.

## Reviewer request (T024 — open)

A reviewer who did not write T015 checks, and records findings here. First review done 2026-10-18 (findings 1–10 above, all resolved); round 2 done 2026-10-18 (R1, R2, m1, m2 and rule 8 above, all resolved); a **re-review of the round 2 fixes** is still needed before these boxes are ticked:

- [ ] the global rule is unchanged outside the namespace and for all routes (now strengthened: `ครบกำหนด`, obligation claims, normalization);
- [ ] the namespace allows only the planning terms;
- [ ] obligation claims are rejected and the label texts are exact;
- [ ] the namespace is confined to planning presentation and every planning screen renders the banner;
- [ ] the negative self-checks fail as intended;
- [ ] the two collateral suite changes (app_test, 003 policy_test G7) are acceptable;
- [ ] the two pinned negated disclaimers are acceptable;
- [ ] product-owner sign-off of the deviation from 002 ACC-15.

The Thai obligation list (now including the T024 additions), the pinned Thai disclaimers and the Thai label texts also need the native reviewer (T026).
