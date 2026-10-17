# 004 host verification and gate (T022, T023)

**Date:** 2026-10-18. **Policy:** `provisional-2026.1`, **UNAPPROVED**. Synthetic data only. These results show that the code executes an unapproved proposal on synthetic data; they do not show that any result is religiously correct or ready for real data (spec, ACC note). Emulator, accessibility, Thai and usability gates (T025–T027) and the scholar gate (T002) stay open.

## Toolchain

Flutter 3.47.7 (vendored `.tooling/flutter`), Dart 3.13.5, macOS 27.0.1 arm64, host `libsqlite3mc.dylib` as in 002. Commands run from `apps/mobile/`.

## T022 — fixtures and stories through the services

Seeding: `test/zakat/support/ledger_fixture_seeder.dart` creates a fresh SQLite3MultipleCiphers dataset per run and records each fixture only through `LedgerService` commands (`CreateAccountPayload`, `OpeningPayload`, `EntryPayload` income/expense, `TransferPayload`, `ObservationPayload` valuations, `ConfirmSelectionPayload`, `RecordFxEvidencePayload`, `ReviseOperationPayload` for variants) and the planning service (`RecordBenchmarkPricePayload`, `AssertStartDatePayload`). "Today" is the fixture's as-of date. Results are read through `ZakatPlanningService.readTimeline` (isolate executor) and compared with `fixtures.json` by the 003 loader (`expectResult`, `expectTimeline`: status, evidence, reasons, Gregorian and Hijri dates, timeline, amounts).

| Check | Result |
|---|---|
| `flutter test test/zakat/planning_fixtures_test.dart` | **22 passed**: every fixture is expressible by 002 commands (event kinds `opening`, `income`, `expense`, `transfer`, `valuation`; **no fixture listed as inexpressible**); FX-01 to FX-16 each match their expected result and timeline with no planning input issue, display status equal to the 003 status, `isCertified == false`; the FX-02 (002 correction to 3,999,999), FX-05 (asserted 2025-11-20, recollection), FX-11 (same-date 002 FX record) and both FX-16 (002 corrections adding instants) variants match. |
| Order independence | Each fixture is reseeded with two shuffle seeds: selections, FX evidence and prices are shuffled and interleaved at random points among the events; the evaluation summary is identical to fixture order for all 16. Events keep their recorded order: shuffling them was tried first and the ledger asked for review instead of committing (FX-09: an expense submitted before the income gives a transient `negativeBalance` review), so event reordering is not a sequence the ledger allows. |
| `flutter test test/data/planning_story_test.dart` | **11 passed**. Story 1: 4,000.00/g → threshold 340,000.00; 340,000.00 meets and 339,999.99 does not; 58,970.00 per 96.5% baht bar → 340,740.54; no price within 30 days → no threshold, `missingBenchmark`, known base, Needs review; replace then retire keep both records and recompute the point. Story 2: FX-06 interruption 2025-06-15, new start 2025-08-01 (1447-02-06), no reached abandoned anniversary, projected anniversaries provisional; a backdated 002 correction gives a new ledger revision and removes the interruption. Story 3: Hijri 1447-05-29 stored as 2025-11-20 with the convention, user-attested, anniversary 2026-11-10; a range keeps `startUnknown` with a provisional window; withdrawal keeps three versions; FX-06 with an asserted 2025-01-01 gives `assertionConflict`, both visible, and the withdrawal leaves the recorded interruption. Story 4: FX-03 review 400,000.00 × 1/40 = 10,000.00 provisional; FX-09 300,000.00 expense on 2026-02-10 → current status below nisab, interrupted 2026-02-10, saved estimate still 10,000.00 with the same digest and no notice; a backdated correction → `ledgerCorrection`, revised 10,250.00, saved revision linked both ways; withdrawal keeps the original with its reason; an investment needs a valuation dated on the anniversary or a user confirmation (illustrative amount). Story 5: no link (not reflected), "also record as spending" (one transaction; the retry with both IDs is `alreadyCommitted`; balance down once), existing expense (balance down once); allocation 10,000.00 → remaining 0.00 (provisional, rules unapproved); an advance payment needs the confirmation; a USD payment cannot be allocated (`currencyMismatch`). |

## T023 — host gate

| Command | Result |
|---|---|
| `flutter gen-l10n` | Regenerated `lib/l10n/app_localizations*.dart` from the ARB files (never hand-edited). |
| `dart run build_runner build` | Completed ("wrote 303 outputs"); no generated Drift file changed (`git status` shows none). |
| `dart format --output=none --set-exit-if-changed lib test` | 230 files, 0 changed. |
| `flutter analyze` | **No issues found.** |
| `flutter test` (full host suite) | **1473 passed, 0 failed** (baseline before Phase 4: 1385). New: release-scope +9 (4 → 13), `zakat_planning_test.dart` 46, `planning_fixtures_test.dart` 22, `planning_story_test.dart` 11. The known `crash_recovery_test.dart` "journal files left by a kill" flake did not occur in this run. |

Confirmed:
- `pubspec.yaml` and `pubspec.lock` are unchanged (`git diff --stat HEAD -- pubspec.yaml pubspec.lock` empty); no package was added.
- The release-scope test's package-closure, Android-manifest and no-socket checks still pass (`flutter test test/release_scope_test.dart`, 13 passed).
- No planning file logs, notifies or opens a socket: `lib/features/zakat/` contains no `print(`, `debugPrint(`, `dart:developer`, `log(`, notification, `Socket` or `HttpClient`; the release-scope socket scan covers all of `lib/`.
- No `TODO`, `FIXME`, `skip` or `only` (`.only(`, `solo:`) in the planning tests or planning presentation files (the only `.only(` matches are `EdgeInsets.only`).
