# 004 Phase 2 host validation record (T003–T010)

**Date:** 2026-10-17. **Policy:** `provisional-2026.1`, **UNAPPROVED**. Synthetic data only.

> This record shows that the planning domain executes an unapproved engineering proposal on synthetic histories. It is not religious approval and not device evidence. Every result is provisional and `isCertified` is false. ACC-15 to ACC-18 stay open.

## Toolchain and commands

Flutter 3.47.7 (revision abaf9c5237), Dart 3.13.5, macOS arm64 host; run from `apps/mobile/`. No dependency added: `pubspec.yaml` and `pubspec.lock` are unchanged (`git diff --quiet` passes).

| Command | Result |
|---|---|
| `flutter test` before any 004 code | 824 passed |
| Each new suite before its implementation existed | failed to load (red) |
| `flutter test test/core/sha256_test.dart` | 15 passed |
| `flutter test test/data/ledger_history_test.dart` | 9 passed |
| `flutter test test/zakat/planning_input_test.dart` | 39 passed |
| `flutter test test/zakat/benchmark_records_test.dart` | 25 passed |
| `flutter test test/zakat/start_assertion_test.dart` | 12 passed |
| `flutter test test/zakat/planning_evaluation_test.dart` | 16 passed |
| `flutter test test/zakat/anniversary_review_test.dart` | 10 passed |
| `flutter test test/zakat/snapshot_test.dart` | 18 passed |
| `flutter test test/zakat/payments_test.dart` | 9 passed |
| `flutter test` (full host suite, 002 and 003 included) | **977 passed**, 0 failed (824 + 153) |
| `flutter analyze` | No issues found |
| `dart format --output=none --set-exit-if-changed lib test` | 0 changed |

## What the suites cover

- **T003 history read model** (`ledger_history_test.dart`, real encrypted database through `LedgerService`): stamped with its ledger revision; active revisions only (a voided entry and an entry after the as-of date are absent), revision counts, origin and active command kinds, movements, roles, date evidence, transfer details including an untracked endpoint; the valuation 125,000 → 128,000 gives +3,000 and the balance follows the target; selection revisions with fingerprints, dated representations (`total` 3/2, `holdings` 3/10), active FX evidence only, open review items (stale selection, incomplete transfer); drafts and later-dated records excluded; narrowing a read to an earlier date equals a direct read; ledger revision and database file hash unchanged after reads; a concurrent commit is wholly in or out; a future as-of date is rejected and a locked store is unavailable.
- **T004 assembler** (`planning_input_test.dart`): the mapping table is total over `OperationKind` (a new kind fails the test); `postReversal`, a positive ownership adjustment and a negative refund give no fact plus `unmappedOperation`; a sale gives valuation (end-of-day value), transfer and fee expense; a transfer fee is an expense; a payment-linked expense is `payment`; untracked transfers map in/out and a resolution replaces them; only the active representation contributes and an unreconciled or unchosen representation gives `representationUnresolved`; stale after +1,000 then −1,000; selection corrections never conflict and same-date conflicts are undecided with `ledgerReviewOpen`; a negative balance on an included account gives `ledgerReviewOpen`; an account without an opening stays unknown; out-of-range dates give `dateOutOfRange`; no history gives a typed unavailable result; identical output for 5 shuffled orders and for renamed IDs; **all 16 fixtures FX-01 to FX-16 and the FX-02, FX-11 and FX-16 variants executed through the 002 history, the assembler and the 003 evaluator** match `expected` and `expectedTimeline` with no input issue; application files import no Flutter, `dart:io` or network code and use no `double`.
- **T005 benchmark records**: field errors for zero, negative, over-precision, bad format, future, out-of-range, empty source, non-THB, unknown currency, missing unit and bad ID; one active price per date unless replacing; FX-01 34,000,000 and FX-13 34,074,054 (exact `25062250000000/735523`, not the PRD 5.66 value) through `thresholdOn`; mass and purity copied; replacement and retirement keep history and leave inputs; 30 days applies, 31 days gives `missingBenchmark` directly and through the evaluator; all 16 fixtures with prices entered as records.
- **T006 start assertions**: exact, range and Hijri entry (1447-05-29 → 2025-11-20, convention ID); reason and source required; FX-05 `startUnknown` without and the fixture variant (`hawlRunning`, `userAttested`, anniversary 2026-11-10) with an assertion; a conflicting below-nisab point (FX-06) gives `assertionConflict` with both visible; a range keeps `startUnknown` with a provisional window from `anniversaryOf`; revise and withdraw keep every version; the input facts are identical with, without and after withdrawing an assertion, and the FX-06 interruption returns; no default start; out-of-range Gregorian and Hijri dates give `dateOutOfRange`.
- **T007 evaluation**: the display rule for every status; an input issue keeps the 003 status and reasons; three label keys, policy ID, `unapproved`, `isCertified == false` on every fixture view; FX-06 events (start 2025-02-01, interruption 2025-06-15, start 2025-08-01, projected anniversary 2026-07-22) in both calendars, no reached old anniversary; FX-10 points; the FX-03 "anniversary reached—review values" task and none once saved; an attested start event; FX-10, FX-14, FX-15, FX-16 reasons; every fixture's status and base; an unknown 002 balance gives a labelled subtotal; deterministic for repeats and shuffles.
- **T008 anniversary review**: FX-03 with a later 300,000.00 expense still gives base 40,000,000 and amount 1,000,000 (provisional); FX-07 875,001 rounded from `1750001/2`; per-account owned balance, selection, freshness, contribution, conversion (`fx:` evidence), last valuation date, confirmation and unresolved items (undecided, stale, missing FX); `anniversaryValueUnconfirmed` without a valuation on the date, cleared by a 002 valuation or a user confirmation (user-attested); an investment-inclusive base gives an illustrative 1,025,000 (`declaredInvestment`); later records never change a past review.
- **T009 snapshots**: every data-model field (persistence-only `command_id` and `recorded_at_utc` belong to T012); RCP-01 receipts with operation IDs (FX-08); the encoding equals `canonicalEncode` of the canonical inputs and decodes losslessly; the digest is SHA-256 of its UTF-8 bytes and stable across runs and shuffles; instants, FX and assertions round-trip; every fixture reproduces from its stored encoding; a tampered encoding gives `DigestMismatch` or `Diverged`; amount kinds provisional, illustrative, none; causes `ledgerCorrection`, `benchmarkChange`, `selectionChange`, `fxChange`, `assertionChange`, `policyVersion`, none for identical or later-dated inputs; an unknown policy ID gives `notReevaluable(policyUnknownToBuild)`.
- **T010 payments**: 002 amount, precision and date rules; `existingExpense` only for a confirmed same-currency expense not linked to another confirmed payment (free again after a void); count once (one `payment` fact, no issue); revise and void keep history; a voided linked expense gives `linkedExpenseVoided` and the payment stays; same-currency allocation, no over-allocation, none for `amountKind none`; advance payments need confirmation and carry `advancePayment`; remaining 0, negative −200,000 (not clamped), restored after withdrawal, null without an amount; voided payments' allocations listed, not counted; no outstanding-obligation wording in `payments.dart`.
- **SHA-256** (`test/core/sha256_test.dart`, 004 T009 and 005 T002): FIPS 180-4 examples (empty, `abc`, 448-bit, 896-bit, one million `a` streamed), every length 0–130 against digests generated once with Python `hashlib` and committed, random chunk splits equal one-shot, length fields above 2³² bits by arithmetic, input byte checks, no imports.

## Design decisions where the specification was silent

Recorded for review; each is the more conservative reading.

1. **Command kinds.** 002 revisions store an entry type, not an `OperationKind`. The read model joins each revision's command receipt (`command_receipts.kind`, same transaction) and maps by the kind of the command that created the operation; `reviseOperation`/`voidOperation` defer to it.
2. **Balance consistency check.** The assembler replays its 003 facts like the evaluator and compares every touched account's closing balance with the 002 replay of that date: an unknown 002 balance raises `ledgerReviewOpen`; a different known balance (for example coverage that excludes same-day movements, or an omitted unsupported operation) raises `unmappedOperation` with the account and date.
3. **Openings and before-opening history.** A 002 movement dated before its account's opening is already included in the opening. It is still mapped, so 003 would count it on top of the opening; the consistency check reports the mismatch as `unmappedOperation`, and the unknown 002 balance before the opening as `ledgerReviewOpen`. Nothing is silently dropped or double counted in a displayed result.
4. **Representations as synthetic selections.** An account of a group that is not counted on a date gets a synthetic `excluded` selection (`rep:` ID) for that period; its user selection resumes when it counts again. Conflicting same-date selections become `undecided` plus `ledgerReviewOpen`.
5. **Sales.** The 003 target is the investment's end-of-day value after the sale's own movements (pre-sale observation plus the sale's movements), so the closing balance equals the 002 replay.
6. **One target per account and day.** 003 admits one; the last in chronology is kept and the others are reported as `unmappedOperation`.
7. **Duplicate benchmark dates** are rejected (`priceDate`, `invalidDate`); a second price for a date must replace the first.
8. **Payments.** Field errors reuse the 002 `FieldErrorCode` values; the payment amount need not equal the linked expense amount; a `createdExpense` link is completed by the combined transaction in T012.
9. **Unknown base at the as-of date.** If an included, counted account's 002 balance is unknown there, the base is a labelled subtotal of the other contributions even when the policy input computed a number. The set of such accounts is part of the inputs encoding, so re-evaluation reproduces it.
10. **SHA-256 test location.** The shared test lives at `test/core/sha256_test.dart` (004's path); 005 T002 names `test/domain/sha256_test.dart`.

## Changes outside the 004 files

- 002: `LedgerRepository.readSnapshotWith` (one read transaction for the snapshot and receipt kinds), `LedgerQueries.historyRows`, `LedgerService.readHistorySnapshot`, new `ledger_history.dart`. No schema change, no write path changed.
- 003: one line in `test/zakat/policy_test.dart` scopes its purity scan to `lib/features/zakat/domain` (gap G4 in [prerequisites.md](prerequisites.md)). No 003 `lib/` file changed.

## Final review fixes (2026-10-18)

Each fix has a test that failed first. Full host suite after the fixes: **1645/1645 passed** (1636 before, 9 new), `flutter analyze` clean.

- **F2, stale specified selection.** A backdated movement could leave a specified amount above the owned balance on the selection's own date. `PolicyInput.validate` then rejected the whole input and the planning view went blank. The assembler now compares the amount with the 002 balance on that date. If the amount is larger or the balance is unknown, the selection is passed on as `undecided` and `ledgerReviewOpen` (`staleSelection`, account, date) is raised, so the view shows Needs review. Test: `planning_input_test.dart` ("a specified amount above the owned balance on its date ...").
- **F5, one replay.** `_checkBalances` now calls the domain `applyMovement` and `compareWithinDay` and no longer keeps its own copies. The existing assembler and fixture tests pass unchanged.
- **F3, fail-closed build.** `ZakatPlanningService` has no default `build`; every caller passes it, with the production default in `AppDependencies.compose`. `flutter analyze` listed the 3 test call sites that relied on the default before they were updated.
- **F6, runner.** A commit that arrives while a read, evaluation or key check fails is no longer dropped. The runner publishes the failure, then runs again. Test: `test/zakat/evaluation_runner_test.dart`, 3 tests.
