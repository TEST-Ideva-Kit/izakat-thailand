# T005–T006 capture domain: evidence

**Recorded:** 2026-10-17
**Branch:** `005-backup-spike` (worktree `izakat-wt-005`, based on `535e3cf`)
**Scope:** host only, synthetic data only. Pure Dart domain code; no schema, migration, UI, ARB, port or `pubspec.yaml` change. No SHA-256 or fingerprint computation (T002/T007).

## Order note

The DAG lists T005 after T004 (ports) and T003 (schema v2). T005 and T006 were built first, as pure domain code, by user direction on 2026-10-17. Nothing here depends on T002–T004:

- `EntrySource.slip` (T003) is not added. T009 builds the ledger command from `ConfirmedCapture`.
- `OcrText` is defined in the domain (`slip_templates.dart`), so the T004 `OcrPort` can return it.
- Fingerprints are accepted only as 64 lowercase hex characters. T007 computes them.

## Tests

Test-first: both suites were written first and failed to load because the domain files did not exist. Then the code was added.

| Suite | Result |
|---|---|
| `flutter test test/domain/capture_item_test.dart` | 31/31 passed |
| `flutter test test/domain/slip_parsing_test.dart` | 21/21 passed |
| `flutter test` (full host suite) | 886/886 passed |
| `flutter analyze` | No issues found |
| `dart format` (changed files) | clean |

## T005 done criteria

| Criterion | Evidence (`capture_item_test.dart`) |
|---|---|
| Every allowed and forbidden transition | "every action is allowed or forbidden per state": a table of 8 actions × 4 states, plus the named path tests. |
| `notRead` never holds a value | "notRead never holds a value and restore rejects one". The sealed `FieldNotRead` has no value field. |
| `userCorrected` keeps the original read value | "userCorrected keeps the original read value" and "a corrected amount is posted and recorded as user-corrected". |
| Confirmation rejected without account, direction or confirmed date | Three tests, one per choice. A date that was already read still needs explicit confirmation. |
| No direction derived from amount sign or size | "no direction is ever derived from the amount sign or size". Amounts are positive magnitudes, and a sign gives `amountInvalid`. |
| Balance-like fields cannot be mapped | `SlipField` has no balance member, and `fromStorageName` rejects balance names. In T006, balance lines are dropped before rules run. |
| Posted item not deletable until voided | "a posted item cannot be deleted until its operation is voided". |
| No Flutter, DB or network import | "capture domain is pure Dart and never uses double" source scan (in `slip_parsing_test.dart`). |

## T006 done criteria

| Criterion | Evidence (`slip_parsing_test.dart`) |
|---|---|
| `1,250.00 บาท` → 125000 | "1,250.00 บาท is 125000 minor units" |
| Thai digits | "Thai digits are read as Latin digits" and "Thai-digit slips read the same values". |
| Excess decimals → `notRead` | Parser returns null, and the `SYNTHETIC-A` field stays `notRead`. An unknown currency also gives `notRead`. |
| `17 ต.ค. 69` → ambiguous BE/CE incl. 2026-10-17 | Candidates are 2026-10-17 (BE) and 2069-10-17 (CE). No locale suggestion. |
| `17/10/2569` → BE candidate | 2026-10-17, `buddhistEra`, `dayMonthYear` |
| `03/04/26` → both day/month orders | Requires confirmation even when the template marks its dates unambiguous. |
| Unmatched text with digits → no values | "unmatched text with digits gives no values". Two matching templates also count as unmatched. |
| Incorrect OCR 1,520.00 editable to 1,250.00 as `userCorrected` | An end-to-end test runs extraction, recognition, edit and `validateConfirmation`, which gives 125000. |
| Production registry empty | "the production registry is empty" (2026-10-24: replaced by "the production registry has no bank-specific template" after the D-02 change; see [ocr-spike.md](ocr-spike.md)) |
| No `double` in parsing | Source scan of `lib/features/capture/domain/` |

Fixtures (`test/fixtures/capture_cases.dart`) define `SYNTHETIC-A`, `SYNTHETIC-B` and `SYNTHETIC-LOOSE`. They contain no real bank name, account number or person.

## T007 fingerprint and probable-duplicate rules

**Recorded:** 2026-10-17, host only, synthetic data only. File: `apps/mobile/lib/features/capture/domain/duplicates.dart`. It uses the shared SHA-256 (`lib/core/crypto/sha256.dart`, T002) and changes no T005/T006 file, schema or port.

Test-first: `flutter test test/domain/duplicates_test.dart` first failed to load (no `duplicates.dart`), then passed 22/22. Mutation check: widening ±1 day to ±2 made the suite fail.

| Criterion | Evidence (`duplicates_test.dart`) |
|---|---|
| Identical bytes give `exactDuplicate`; a single changed byte does not | "identical bytes give exactDuplicate of the existing item"; "a single changed byte is not an exact duplicate" (first, middle and last byte) |
| Amount+currency with date ±1 day matches, ±2 does not, different currency does not | "date within ±1 day matches, ±2 days does not"; "±1 day is a calendar day across month and year ends" (year end, leap day); "a different currency or amount does not match"; "amounts compare in minor units, not text" |
| Identical non-empty references match; empty never | "identical non-empty references match regardless of amount" (candidate and operation); "empty or missing references never match"; "different references do not match" |
| Flags are evidence only, with no merge or dismissal | "computing flags changes no item and merges or dismisses nothing"; "resolution is an explicit user decision made once" |
| Two intentional identical purchases both confirm after explicit `confirmedDistinct` | Same-named test: open flags need a decision, and after `confirmedDistinct` both items reach `confirming` |
| Dismissed fingerprint still matches; deleted does not | "a dismissed fingerprint still matches; a deleted one does not" |

Design notes, also recorded in [data-model.md](../data-model.md):

- Ambiguous dates match on any offered reading.
- Posted items are represented by their active operation.
- The amount must be settled.
- `PostedOperationFacts` is the plain input that the T008 repository builds from active confirmed operations.
