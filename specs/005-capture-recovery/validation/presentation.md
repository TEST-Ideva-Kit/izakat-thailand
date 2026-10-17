# T010 and T017: inbox, review, backup and restore screens — evidence

**Recorded:** 2026-10-18
**Branch:** `002-core-ledger` (based on `96ff7d4`)
**Scope:** host only, synthetic data only. Widget tests run in English and Thai. Capture screens run over the real `CaptureService` and `LedgerService` on an in-memory ledger database, with `FakeOcr` and `FakeImageSource`. Recovery screens run over real SQLite3MultipleCiphers files (`RecoveryHarness`: production bootstrap, storage lifecycle, `BackupService`, `RestoreService`, fake key store). No Drift schema, package, PRD or constitution change. Emulator, device, screen-reader and usability runs stay deferred (T011, T018, T024–T026).

## Files

| Task | Production | Tests |
|---|---|---|
| T010 | `lib/features/capture/presentation/inbox_screen.dart`, `lib/features/capture/presentation/capture_review_screen.dart` | `test/presentation/capture_test.dart` |
| T017 | `lib/features/recovery/presentation/backup_screen.dart`, `lib/features/recovery/presentation/restore_screen.dart`, `lib/features/ledger/presentation/dataset_settings_screen.dart` | `test/presentation/recovery_test.dart` |
| shared | `lib/l10n/app_en.arb`, `lib/l10n/app_th.arb` (173 new keys, 2 revised), regenerated `app_localizations*.dart`; `lib/app/dependencies.dart`, `lib/app/routes.dart`, `lib/app/app.dart` (wiring); `lib/features/ledger/presentation/overview_screen.dart` (inbox button), `shell_screens.dart` (restore on the unavailable screen), `private_text_field.dart` (`obscureText`) | `test/presentation/private_fields_test.dart` (+1) |
| T017 support | `lib/features/recovery/application/backup_service.dart`: `createBackup(isCancelled:)` for the user's cancel | `test/data/backup_service_test.dart` (+4) |
| Thai review | — | [thai-string-review.md](thai-string-review.md) |

## Commands and results

Run from `apps/mobile` with the vendored Flutter 3.47.7 on `PATH`.

| Command | Result |
|---|---|
| `flutter test test/presentation/capture_test.dart test/presentation/recovery_test.dart` before the screens existed | Both failed to load (missing `inbox_screen.dart`, `capture_review_screen.dart`, `backup_screen.dart`, `restore_screen.dart`). |
| `flutter test test/presentation/capture_test.dart` | 15/15 passed |
| `flutter test test/presentation/recovery_test.dart` | 24/24 passed |
| `flutter test test/data/backup_service_test.dart` | 17/17 passed (13 existing + 4 cancel cases) |
| `flutter test test/presentation/private_fields_test.dart` | 6/6 passed |
| `flutter test test/release_scope_test.dart` | 13/13 passed (new keys use "passphrase"/วลีรหัส; no forbidden wording; no `zakatPlanning` getter outside planning presentation) |
| `flutter gen-l10n` | regenerated; a second run leaves the output byte-identical |
| `flutter analyze` | No issues found |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | Every hand-written file is clean. The one reported change is `lib/features/ledger/data/ledger_database.g.dart`, which is not formatter-clean at `96ff7d4` (Drift output, untouched here). |
| `flutter test` (full host suite) | **1582/1582 passed** (1538 before + 44) |

Mutation checks, each restored afterwards; each made its test fail:

- the review preselecting "spending" (`capture_test`, manual entry);
- the restore ignoring the reset confirmation over an unavailable dataset (`recovery_test`);
- the backup screen not clearing the passphrase field (`recovery_test`).

## T010 done criteria (`capture_test.dart`, each in English and Thai)

| Criterion | Evidence |
|---|---|
| "Not read" distinct from values, by label and icon | A manual candidate shows `captureFieldNotRead` with an icon for every field, and no `0`/`0.00`. Field states are words plus an icon (`FieldState` → text and icon; the five texts are distinct). |
| No preselected account or direction | `RadioGroup<CaptureDirection>` and `RadioGroup<AccountId>` start with no value. Confirming without choices names every missing choice and posts nothing; balance unchanged. |
| Ambiguous dates use the 002 date-confirmation flow | A recognized `17 ต.ค. 69` offers both readings (BE 2026 and CE 2069) and needs a choice. A typed `17/10/2569` goes through the 002 `DateTextField` (BE accepted) and must be confirmed. |
| Possible-duplicate banner with links and "This is a separate payment" | A second image of the same slip shows the banner; confirming is refused with `captureDuplicateDecide` and nothing posts; "Open the other slip" opens it; after "This is a separate payment" on each flag, it posts once. |
| Dismiss and delete use distinct wording | Different dialog bodies; dismiss keeps the item as dismissed, delete removes it; the ledger balance is unchanged. |
| Posted items link to the ledger entry | After posting, "Open the entry" passes the posted `OperationId`; the inbox lists the item as posted. Routes send it to the 002 operation details. |
| Each image-source outcome has a Thai/English message; "Enter manually" stays available | All seven `ImageSourceOutcome`s give distinct messages and the manual button stays enabled. |
| "Add slip from photo" says it is not available while `UnavailableImageSource` is wired | `captureImageUnavailable` is shown; manual entry then opens the review. |
| Semantics and large text | Text scale 2.0 with no exception on inbox and review; field labels found by semantics; Android, labelled and iOS tap-target guidelines pass. |
| Manual entry end to end; no auto-posting | Manual candidate → amount, currency, BE date, spending, cash → one `slip` operation and cash −1,250.00. A recognized slip corrected from 1,250.00 to 1,200.00 posts 1,200.00 and is labelled "Corrected by you" with the read value kept. |

Launch recovery (`recoverOnLaunch`) runs when the inbox first loads, before the list is shown.

## T017 done criteria (`recovery_test.dart`, each in English and Thai)

| Criterion | Evidence |
|---|---|
| Passphrase twice; policy errors; "cannot be recovered"; "independent of biometrics" | Both texts shown before creation. Too short, mismatch, `x'` raw-key prefix and emoji each show their own message; nothing is written. |
| Obscured fields, cleared after use | Both fields are `PrivateTextField(obscureText: true)`: obscured, no suggestions, no autocorrect, no IME learning, no length counter. The controllers are empty after every attempt (also after a restore check). Key bytes are zero-filled by `PassphraseKey.dispose` in `finally`. |
| Progress and cancel | The progress bar and stage text appear; cancel gives `backupOutcomeCancelled`, lists nothing and leaves no `.part` file; the session stays open. |
| "Created and verified" with date and counts only | Date and record counts shown; no marker, account name, note or amount appears. `LedgerBackupHistoryLog` records `verified` with the outbox name. |
| Same-install limitation; "Save or share — not available in this build" | `backupSameInstallLimitation` on the backup and settings screens; "Save or share" goes through `AppPrivateDelivery` and shows `deliveryNotAvailable`. |
| Retention | With three backups kept, creating needs "Replace the oldest backup"; three remain and the oldest is gone. |
| Restore from an outbox entry, with each outcome message | Wrong passphrase → `restoreOutcomeWrongPassphrase`, live dump unchanged, staging empty. `raw:` → raw-key message. A foreign file → "damaged or not an iZakat backup", live dump unchanged. Every `RecoveryOutcome`, `RestoreRefusal`, `BackupOutcome` and `PassphraseIssue` has a distinct text (damaged and not-a-backup share one, per spec Story 4). |
| Manifest summary, explicit replace confirmation, "back up first" | Summary shows date, app version, data format and counts; "Back up current records first" calls its callback; replace stays disabled until "I understand my current records will be replaced"; the restore completes under a new identity with staging empty. Unknown policy IDs are listed as restored for viewing only (`RestoreSummary`). |
| Unavailable dataset requires reset confirmation | Over a dataset with a wrong key, the reset warning and a second confirmation are required; the restore then completes and the dataset opens. |
| Thai/English, semantics, large text | Text scale 2.0 with no exception on backup and restore; passphrase labels found by semantics; tap-target guidelines pass. |
| Carried from T016: deletion text | `deletionSeparateCopies` now names exported files, shared copies and original photos (EN/TH checked by term), shown on settings and in the delete dialog. `deleteDataExplanation` now says inbox slips and in-app backups are deleted too, and no longer says "there is no backup to restore from". |

**Wiring:** `AppDependencies.compose` builds `CaptureService` (`ManualEntryOcr`, empty production template registry), `BackupService` (with `LedgerBackupHistoryLog` and `appBuildVersion`), `RestoreService` (with the bootstrap's `RestoreSwap` and a `RestoreStager` given `knownPolicies` keys), `OutboxStore`, `UnavailableImageSource`, `AppPrivateDelivery` and `UnavailableDocumentImport`. Recovery is wired only when the dataset directory and key store are passed (as `production()` does); otherwise its entry points are hidden. A host test backs up a saved estimate under `provisional-2026.1` and stages it through the composed service: `unknownPolicyIds` is empty, while a stager without known IDs reports it. A test also checks `appBuildVersion` equals `pubspec.yaml`.

**Routes:** `/inbox`, `/inbox/review` (`CaptureItemId`), `/settings/backup`, `/settings/restore`. The overview has a "Slip inbox" button; settings has "Create encrypted backup" and "Restore from a backup"; the unavailable screen offers "Restore from a backup" when a reset is offered.

## Decisions

1. **"Passphrase", never "password".** Release-scope rule 1 forbids "password"/รหัสผ่าน in every non-planning string, so the UI says "backup passphrase" / วลีรหัสสำรองข้อมูล, and "Passphrase incorrect" replaces the spec's "Password incorrect".
2. **User cancel.** `BackupService.createBackup` gained `isCancelled`, checked at the same step boundaries as backgrounding (before the rename), so a cancelled backup never lists a container. Leaving the backup screen also cancels.
3. **Restore result after the swap.** Replacing an open dataset closes the session, and the app pops every route. The restore screen captures the app's `ScaffoldMessenger` first and announces "Records restored" if it was already gone.
4. **Date choice.** The slip's readings are offered as their own radio list. A typed date (002 flow) replaces them and is written to the field as `userEntered` before confirming. A read date also needs an explicit tap, never a default.
5. **Amount input** is stored at the currency's precision when it parses (`1,250.00` → `1250.00`); otherwise as typed, and confirmation names the problem.
6. **Obscured input** is a new `PrivateTextField.obscureText` option, so the 002 rule "every text field goes through PrivateTextField" still holds. An obscured field shows no length counter.
7. **Generated Drift file.** An early `dart format lib test` reformatted `ledger_database.g.dart`. That was reverted to `96ff7d4`; it is not part of this change.

## Not covered (open)

- Emulator runs of both stories with force-stop (T011, T018), screen-reader walkthroughs and native Thai review (T025, [thai-string-review.md](thai-string-review.md)), usability (T026) and the privacy inspection, including `FLAG_SECURE` on the new screens (T024).
- Real OCR, image picking, share intake, delivery and import adapters (T027–T029, blocked on package approval). Until then, backups stay in the app on this phone, and restore offers only those.
- "Read again" has no button: no recognizer is wired in this build.

# T021: reports screens and the CSV export flow — evidence

**Recorded:** 2026-10-18
**Branch:** `002-core-ledger` (based on `9a8809f`)
**Scope:** host only, synthetic data only. Widget tests run in English and Thai over the real `ReportService` and `LedgerService` on an in-memory ledger database, with the 004 report-port fakes (`test/support/fake_report_sources.dart`) and `FakeDelivery`/`AppPrivateDelivery`. One case runs over real SQLite3MultipleCiphers files (`RecoveryHarness`) to scan app storage. No Drift schema, package, PRD, constitution or `AGENTS.md` change. Emulator, screen-reader, native Thai and privacy runs stay deferred (T024, T025).

## Files

| Kind | Files |
|---|---|
| Screens | `lib/features/reports/presentation/reports_screen.dart` (hub, ledger summary, transaction history, recorded Zakat payments, saved planning estimates), `lib/features/reports/presentation/export_sheet.dart` |
| Tests | `test/presentation/reports_test.dart` (19 cases) |
| Shared | `lib/l10n/app_en.arb`, `lib/l10n/app_th.arb` (61 new `reports*` keys, none revised) and the regenerated `app_localizations*.dart`; `lib/app/dependencies.dart`, `lib/app/routes.dart`, `lib/app/app.dart` (wiring); `lib/features/ledger/presentation/overview_screen.dart` ("Reports and CSV export" button) |
| Service support | `lib/features/reports/application/report_service.dart`: `ReportService.withPlanningSources` (production wiring) and a non-blocking first overview read (decision 4); `lib/features/reports/domain/report_models.dart`: `AssessmentLabel` and `AssessmentReportLine.labels` |
| Guard | `test/presentation/app_test.dart`: the presentation scan now names `lib/features/reports/presentation` too (stricter, not weaker) |
| Thai review | [thai-string-review.md](thai-string-review.md), "Reports and CSV export (T021)" |

## Commands and results

Run from `apps/mobile` with the vendored Flutter 3.47.7 on `PATH`.

| Command | Result |
|---|---|
| `flutter test test/presentation/reports_test.dart` before the screens existed | Failed to load (missing `reports_screen.dart`, `export_sheet.dart`). |
| `flutter test test/presentation/reports_test.dart` | 19/19 passed |
| `flutter test test/data/report_service_test.dart` | 19/19 passed (unchanged suite, after decision 4) |
| `flutter test test/release_scope_test.dart test/zakat/policy_test.dart test/presentation/app_test.dart test/presentation/zakat_planning_test.dart test/presentation/overview_test.dart test/presentation/recovery_test.dart` | 177/177 passed |
| `flutter gen-l10n` | regenerated |
| `flutter analyze` | No issues found |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | Every hand-written file is clean. The one reported file is `lib/features/ledger/data/ledger_database.g.dart`, Drift output that is not formatter-clean at `9a8809f` (untouched). |
| `flutter test` (full host suite) | **1632/1632 passed** (1613 before + 19) |

Mutation checks, each restored afterwards; each made `reports_test` fail (English and Thai):

- the export sheet keeping the acknowledgement after an export (no fresh acknowledgement);
- the export button enabled without the acknowledgement;
- an estimate line rendering only its first label;
- an estimate line rendering a "remaining after your allocations" line from another amount.

## T021 done criteria (`reports_test.dart`, each in English and Thai unless noted)

| Criterion | Evidence |
|---|---|
| No export without a fresh acknowledgement of the "not encrypted" warning | The sheet shows "This file is not encrypted" and the plain-text warning first. "Export" is disabled and a tap delivers and records nothing until "I understand this file is not encrypted" is ticked. The tick is consumed by each export: afterwards the box is clear and "Export" disabled again, and the second export needs a new tick. Each `export_history` acknowledgement instant is UTC. |
| Bytes go to `FakeDelivery`; no file under app storage (directory scan) | The summary CSV reaches `FakeDelivery` as `izakat-summary-2026-03-31.csv` (`ExportMediaType.csv`, UTF-8 BOM first). History and payments use `izakat-history-…` and `izakat-payments-…`. Over a real dataset (not per language), the recursive file listing of the app root is identical before and after exports delivered, cancelled, failed and through `AppPrivateDelivery`. |
| Delivery cancelled or failed leaves no file | Cancelled shows "Nothing was saved or shared."; failed shows "Saving or sharing failed. iZakat kept no copy."; the storage scan above covers both. |
| `AppPrivateDelivery` shows "not available in this build" | "Save or share is not available in this build. No file was written."; `export_history` records `notAvailableInThisBuild`. |
| `export_history` stores the outcome only | Rows read back as kind, outcome and instants only (`csvSummary`/`csvHistory`/`csvPayments` with `delivered`, `cancelled`, `failed`, `notAvailableInThisBuild`); the table has no content column (T019). |
| Payment and estimate sections show "available after Zakat planning" without a 004 source | Both screens show `reportsPlanningNotWired` and no export button; the estimates screen still shows its banner. |
| Ledger summary (FR-020) | As of 31 March: the selection label, recorded wealth 469,000.00 THB marked complete, the "Known selected subtotal (incomplete)" of 340,000.00 THB, "Excluded by your choice …: Synthetic stocks", "Not decided yet: Synthetic fund", the fund's "Last value recorded for 15 March", and undecided/excluded as words, never `0.00`. |
| History filters and paging | Eight lines (three openings, a valuation, four expenses) shown three at a time with "Show more"; the expense filter leaves four "Out" lines; a voided expense appears, marked "Voided", only with "Show voided records". |
| Payments (FR-023) | Each 004 record shows amount and date, "Also recorded as spending in your ledger, so it is counted once.", the voided linked expense, the linked-estimate count, the advance-review note and the receipt state. No total, balance or remaining amount (2,500 + 500 never appears). "Show voided records" passes `includeVoided`. |
| Saved estimates (FR-022) | The banner (title, selected-scope and provisional labels, read-only note). Every line shows the selected-scope label, the provisional label, "Policy {id}: not approved by a qualified Shafi'i reviewer." and "Policy: {id}", including a line whose source omitted the label keys and a `unknownToBuild` line ("This build does not include this policy …"). The source's remaining 8,000.00 and any "remaining after your allocations" line are absent. No export (data-model: no assessment CSV). |
| Release-scope wording on screen | Every rendered text of the summary, history, payments and estimates screens passes `forbiddenWording` and `obligationClaims` after `normalizeWording` (shared `test/support/scope_wording.dart`). |
| Thai/English, semantics and large text | Text scale 2.0 with no exception on all four reports and the sheet; the acknowledgement is found by its semantics label; Android, labelled and iOS tap-target guidelines pass on the hub, and Android and labelled on the sheet. |
| Wiring (not per language) | `AppDependencies.compose` over a real v3 dataset gives a `ReportService` whose payments and estimates read through 004's adapters (`ReportReady`, not `planningNotWired`), and `delivery` is `AppPrivateDelivery`. The overview shows "Reports and CSV export" when reports are wired. |

**Routes:** `/reports`, `/reports/summary`, `/reports/history`, `/reports/payments`, `/reports/estimates` (no planning term; route wording checked by `release_scope_test`). Each falls back home when reports are not wired. Entry point: the overview's "Reports and CSV export" button.

## Decisions (T021)

1. **Reports-owned banner and labels, not 004 presentation.** Code outside `lib/features/zakat/` (other than `routes.dart`) must not import `zakat/presentation` (coordinator constraint from the T024 re-review), and release-scope rule 5 keeps `zakatPlanning` getters in planning presentation. The estimates screen therefore has its own non-dismissible banner and renders each line's labels from reports-namespace keys. Rule 6 (`PlanningScaffold`) governs `lib/features/zakat/presentation` only and is not applied here.
2. **Label wording outside the planning namespace.** Rule 1 forbids "certified", "obligation", ภาระ and ได้รับการรับรอง outside `zakatPlanning`, so the 004 provisional label cannot be copied. `reportsProvisionalLabel` reads "Provisional planning estimate — not a religious ruling and not a confirmed amount."; `reportsUnapprovedPolicyLabel` keeps 004's text with the line's policy ID; the selected-scope label reuses the 002 `selectedLabel` (same English text as 004's). No allowlist or negated disclaimer was added; Thai is queued for T025 (question 7).
3. **004 data through ports and `ReportService` only.** Presentation imports 004's `planning_ports.dart` (query types and enums it re-exports) and nothing else from `zakat/`. The label keys are mapped to the reports-owned `AssessmentLabel` in `report_models.dart` (`AssessmentReportLine.labels`); an unknown key is skipped, while the three required keys are always present (T019).
4. **Non-blocking overview read.** `readSummary` used `watchOverview(...).firstWhere`, which waits on cancel for the shared projection runner to finish any rebuild and close. That never settled in the widget tester's fake async zone (probe: a manual listen returned, `firstWhere` did not) and would delay a report while a rebuild runs. The service now takes the first non-pending state and releases the subscription without waiting, as the 002 screens do. The T019 suite (19/19, including the consistent-revision retries) is unchanged.
5. **Wiring without a new zakat import (G7).** `ReportService.withPlanningSources` (reports application layer) builds 004's `LedgerPaymentHistorySource`/`LedgerAssessmentReportSource`, so `dependencies.dart` and `routes.dart` gain only reports imports and the policy_test G7 allowlist is unchanged. `routes.dart` reads `appBuildVersion` from `dependencies.dart` for the CSV `app_version` row.
6. **Export `meta` rows.** Scope "Based only on records and choices entered in iZakat.", the 002 selection label, `prototype: true` with the 002 `prototypeNotice`, the encryption notice "This file is not encrypted", the UI language code and the build version; `as_of` is the summary date, the history "To" date, or today for payments.
7. **History paging** is display paging over one consistent `readHistory` read (all pages at one revision, T019), so "Show more" never mixes revisions.
8. **Acknowledgement instant** is the time the box was ticked (`Clock.nowUtc`), passed as `warningAcknowledgedAtUtc`; the tick is cleared when an export starts.

## Not covered (open)

- Emulator runs, screen-reader walkthroughs and native Thai review of the reports (T024, T025); usability (T026).
- A real save/share adapter (T029, blocked on D-04) and PDF (T030, D-09). Until then every export ends "not available in this build" in the app.
- `receiptAttached` stays false until 004 T028.
