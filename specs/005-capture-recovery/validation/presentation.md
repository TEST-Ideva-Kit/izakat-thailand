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
