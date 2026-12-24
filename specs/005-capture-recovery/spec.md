# Feature specification: Capture and recovery

> **Scope update 2026-11-08:** This document records the earlier prototype baseline. [Feature 006](../006-android-slip-automation/spec.md), PRD v1.2 and constitution v3.0.0 govern upcoming identity/network exceptions, Pro automation, app lock and validated OCR auto-posting. Existing implementation/evidence below is not rewritten or claimed complete by that decision. Reconcile conflicting contracts/tests before implementing 006.

**Feature ID:** 005-capture-recovery  
**Created:** 2026-10-17  
**Status:** Draft for technical planning; not implemented  
**Branch:** No feature branch created; documents prepared on `002-core-ledger`  
**Source:** [PRD v1.1](../PRD.md): FR-07, FR-09, FR-10, §6–§8 and delivery step 4 ("Capture and recovery")  
**Governance:** [Constitution v2.0.0](../../.specify/memory/constitution.md)  
**Depends on:** [002 — Personal money ledger](../002-core-ledger/spec.md) (built; device gate open) and 004 — Zakat planning (`specs/004-zakat-planning`, written in parallel; payment records and assessment snapshots)

**User need:** Turn a bank-transfer slip into a ledger entry without retyping it, never post anything unconfirmed, keep an encrypted copy of my records that I can restore, and review or export my history and payments locally.

## Increment boundary

Deliver the parts of PRD step 4 that work with the dependencies already approved for `apps/mobile` (drift, sqlite3 with SQLite3MultipleCiphers, flutter_secure_storage, path_provider, path, intl):

- A slip **confirmation inbox** whose candidates come through an on-device `OcrPort`. The default adapter is manual entry: the inbox, review, duplicate checks and posting work now, and a real OCR engine plugs in later.
- **Encrypted backup** to a passphrase-protected container, written to app-private storage.
- **Restoration** that replaces the local dataset after confirmation and never partially overwrites it.
- **On-screen reports** and a **plaintext CSV export** with explicit warnings. Delivery out of the app sits behind a port.

Capabilities that need a platform package stay behind ports with test fakes. Each package is listed in [package-proposals.md](package-proposals.md) as **PROPOSED — awaiting user approval**. Nothing is installed by this document. These capabilities are:

- picking an image or receiving an image share;
- optional photo discovery;
- on-device OCR;
- the share sheet, save-to-files and file import;
- PDF rendering.

Until approval, the prototype cannot move a backup off the device. Cross-device recovery remains a production requirement and the backup is a same-install restore point, and the plan states this limitation in the UI.

Out of scope: cloud OCR or any network fallback; cloud backup/sync; merging datasets; continuous background monitoring; supported-template accuracy claims (no slip corpus exists); production Zakat results in reports. Payment history and assessment exports depend on 004; this feature consumes them through a read-only port and does not define their schema.

Use synthetic data only. The prototype rule of 002 still applies.

## User scenarios and testing

### Story 1 — Review a slip before it becomes an entry (P1)

As a user, I can add a slip to an inbox, check or fill in its fields, choose the account and the direction, and confirm it. Only then does it become a ledger entry.

**Independent test:** With a fake OCR adapter and seeded accounts, import synthetic slips, review, correct, confirm, dismiss and delete them. Kill the app mid-confirmation and relaunch. Verify balances change only for confirmed candidates, exactly once.

1. Given a candidate where the template read 1,250.00 THB and the date 17 ต.ค. 69, when I open it, then the amount shows as read from the slip. The date shows candidate interpretations (2569 BE → 2026-10-17) and needs my confirmation. No account and no direction is preselected.
2. Given I choose cash, "spending" and category "Food", then confirm, then the cash balance falls by 1,250.00 once. The entry's source is "slip" and links to the candidate. The candidate shows as posted.
3. Given the fake OCR read 1,520.00 but the slip says 1,250.00 (incorrect OCR), when I correct the amount and confirm, then 1,250.00 is posted and the field is recorded as user-corrected. The wrong value never reaches the ledger.
4. Given the manual-entry adapter (no OCR engine), a slip from an unsupported bank, or an unreadable image, then every field is "not read". It is never a guessed value or zero. I can fill the fields by hand or attach the image to a manual entry.
5. Given the app is terminated after I tap confirm, when I relaunch, then the candidate either shows as posted with exactly one ledger entry or remains awaiting confirmation with none. A retry never creates a second entry.
6. Given a candidate, I can dismiss it (kept as dismissed, image retained until deleted) or delete it (image, recognised text and fingerprint removed). Neither changes the ledger. A posted entry is corrected or voided through the ledger, not the inbox.

### Story 2 — Avoid importing the same slip twice (P1)

As a user, I am warned before posting a slip that is already in the inbox or the ledger.

**Independent test:** Import an identical image twice. Then import a different image with the same amount, date and reference as a posted entry. Then post two intentionally identical purchases.

1. Given an image whose bytes exactly match an existing candidate, when I import it again, then no new candidate is created. I am taken to the existing candidate with its state (pending, posted or dismissed).
2. Given a new image whose amount, currency and date (±1 day) match a posted entry or another candidate, or whose reference number matches, then the candidate is flagged "possible duplicate" with links. Nothing is merged or dismissed automatically.
3. Given I confirm that it is a separate purchase, then it posts normally. Two intentional identical purchases remain possible, as in 002 Story 2.

### Story 3 — Keep an encrypted backup I can trust (P1)

As a user, I can create a password-protected backup of all my local records and know that it was verified.

**Independent test:** Seed a synthetic dataset with entries, revisions, templates, settings, captured attachments and (when 004 exists) assessments and payments. Create a backup, then inspect the file bytes. Kill the app at each backup step.

1. Given I choose "Create encrypted backup", then I must enter a backup password twice. I am told that it is separate from biometrics and the device lock, and that nobody, including iZakat, can recover a forgotten password.
2. Given a valid password, then the app writes the backup. It reopens the backup with the password, checks it and only then reports "Backup created and verified". The report gives the date and the number of records, not amounts.
3. Given the backup file, a byte search for synthetic markers (account names, notes, amounts) finds nothing. The file does not start with the plaintext SQLite header.
4. Given the app is terminated at any backup step, then the live ledger is unchanged. No partial file is listed as a backup, and leftover temporary files are removed on the next launch.
5. Given no approved share/save component is installed, then the backup stays in app-private storage. The screen says that it does not protect against losing or resetting the phone until a save/share option is available.

### Story 4 — Restore my records safely (P1)

As a user, I can restore a backup, which replaces my current local records only after I confirm. A failed restore leaves my current records exactly as they were.

**Independent test:** Against a seeded live dataset, attempt these restores:

- a wrong password;
- a corrupted file;
- a truncated file;
- a file that is not a backup;
- a newer-format or newer-schema backup;
- an older-schema backup;
- a valid backup.

Interrupt the valid restore at every step. Compare the live dataset to its pre-test state (logical dump and file hash) after every failure.

1. Given a wrong password, then the restore stops with "Password incorrect". Nothing changed, and I can try again.
2. Given a corrupted, truncated or non-iZakat file, then the restore stops with "This file is damaged or is not an iZakat backup" before asking for a password where possible. Nothing changes.
3. Given a backup from a newer app version, then the restore stops with "Update the app to restore this backup". Given a supported older schema, it is upgraded on the staged copy, never on the live dataset.
4. Given a valid backup and the correct password, then I see the backup date, app version and record counts. I must explicitly confirm that the current local records will be replaced (no merge). I may first create a backup of the current records.
5. Given I confirm, then the restored dataset becomes active under a new device key, the previous dataset and its key are removed, and the restored history matches the backup exactly.
6. Given the app is terminated at any restore step, then on relaunch the app completes or rolls back the restore. I have exactly the previous dataset or exactly the restored one, never a mix, never an empty ledger and never an orphan key.

### Story 5 — Review reports and payment history and export them deliberately (P2)

As a user, I can see a summary of balances and selections, my transaction history and my recorded Zakat payments, and export them as CSV with a clear warning.

**Independent test:** Seed the 002 fixtures and (when available) 004 payment fixtures. Open each report, export CSV through a fake delivery port and parse the output.

1. Given recorded wealth 469,000 THB with investments undecided, then the summary shows recorded wealth and the known selected subtotal 340,000 THB, marked incomplete. It carries the label "Based on the assets and amounts you selected." and lists exclusions, undecided accounts and valuation dates.
2. Given recorded payments (004), then the payment history shows amount, currency, effective date, linked assessment and whether a receipt is attached. It shows no outstanding balance unless 004's approved allocation rules are available. A payment also recorded as spending is not counted twice.
3. Given I choose "Export CSV", then I must acknowledge that the file is not encrypted and may be readable by any app or service I send it to. Without acknowledgement nothing is generated.
4. Given acknowledgement and an available delivery port, then the CSV is generated in memory and handed to the port. It is never left as plaintext in app storage. Given no approved delivery component, then export is shown as unavailable with the reason; the on-screen reports remain usable.

### Story 6 — Capture slips from photos, shares and discovery; send files out (P3, blocked on package approval)

As a user, I can pick a slip image, share one into the app, optionally let the app find new slips when it opens, and save or share backups and exports.

**Independent test:** Deferred until the relevant adapters are approved. Host tests already exercise every port state with fakes: granted, limited, denied, revoked, cancelled and unavailable.

1. Given photo permission is denied, limited or revoked, then the inbox, manual entry and existing candidates stay usable. The app explains what is unavailable, without repeated prompts.
2. Discovery is off by default, runs only when the app opens and never promises continuous monitoring.

## Functional requirements

| ID | Requirement | PRD trace |
|---|---|---|
| FR-001 | Provide a confirmation inbox. Candidates can be created from an image delivered through an `ImageSourcePort`, from an image share, from optional discovery, or as an image-less manual candidate. In this increment only the manual candidate and the fake/test adapters are active. | FR-07 (1–2, 4) |
| FR-002 | Extract text only through an on-device `OcrPort`. Record engine ID and version for each recognition. The default adapter is manual entry (no recognition). No adapter may use the network; there is no cloud fallback. | FR-07 (3), §6 |
| FR-003 | Map recognised text to fields only through an explicit, versioned supported-template registry. Each field is `read`, `notRead`, `ambiguous(candidates)`, `userEntered` or `userCorrected`. An unmatched template yields no extracted field values. Never fabricate a field or default a missing amount to zero. | FR-07 capture rules |
| FR-004 | Posting requires explicit user choices: owned account (or transfer endpoints), direction (income, spending or own-account transfer, with none preselected and none inferred from the amount), amount, confirmed date interpretation (including Buddhist Era/two-digit years) and optional category/note. Post only via the 002 `LedgerService` with source `slip`. | FR-07 (5), capture rules |
| FR-005 | Confirmation is idempotent and crash-safe. Persist a stable command ID and command snapshot on the candidate before submission. On relaunch, resubmit that identical command and settle the candidate from the receipt. Never post twice. | §6 import retries, FR-02 |
| FR-006 | Detect exact reimports by a SHA-256 fingerprint of the image bytes. Flag probable duplicates by amount+currency with date within ±1 day, or by identical reference text, against candidates and posted operations. Never auto-merge, auto-dismiss or block an intentional duplicate post. | FR-07 capture rules |
| FR-007 | Allow field correction, dismissal and deletion. Deletion removes image, recognised text and fingerprint; dismissal retains the fingerprint for duplicate detection. Posted entries change only through ledger revisions. | FR-07 capture rules |
| FR-008 | Handle permission granted/limited/denied/revoked, picker cancellation and adapter unavailability as typed results. Manual entry is always available. Discovery is optional, off by default and runs only at app open. | FR-07 capture rules |
| FR-009 | A slip is never proof of complete history or available balance. Balance text on a slip is not posted as a valuation or reconciliation. | FR-07 capture rules |
| FR-010 | Store slip images and recognised text only inside the encrypted database. Enforce an input size limit. Delete any adapter temporary copy after ingest and sweep capture temporary files at launch. | §6, FR-10 |
| FR-011 | An encrypted backup contains the whole local dataset in one consistent snapshot. That includes ledger and revisions, valuations, inclusion and ownership history, date corrections, templates, drafts, settings, attachments, inbox items and, when present, 004 assessments, payments and policy identifiers. | FR-10 |
| FR-012 | The backup password is independent of biometrics and the device key. It is entered twice and must meet the passphrase policy in the plan. State before creation that a forgotten password cannot be recovered. Passwords are never stored, logged or included in error text. | FR-10 |
| FR-013 | The backup container uses authenticated encryption from an established library: SQLite3MultipleCiphers via the approved sqlite3 build. The plaintext header holds only format, cryptographic parameters and an integrity digest. The manifest is inside the encrypted payload and contains no financial values. | FR-10, §6 |
| FR-014 | Create backups from a single ledger revision, finalise atomically and verify by reopening with the password before reporting success. Termination at any step leaves the live dataset unchanged and no partial backup visible. | FR-10, §8 |
| FR-015 | Deliver backups and exports out of the app only through an `ExportDeliveryPort` after explicit user action. Until an adapter is approved, keep backups in an app-private outbox (excluded from OS backup, bounded retention) and explain the limitation. | FR-10, FR-09 |
| FR-016 | Validate a restore candidate before any change, in a fixed order. Each failure has a distinct outcome: not a backup, damaged/truncated, wrong password, incompatible newer, unsupported older, storage failure. | FR-10, §8 |
| FR-017 | Restoration replaces the local dataset after explicit confirmation showing the manifest summary, and never merges. Offer a backup of the current dataset first. | FR-10 |
| FR-018 | Restore through a staged copy and a resumable swap. Upgrade older schemas on the staged copy only. The restored dataset gets a new identity and a fresh random device key. Remove the previous dataset and key only after the swap commits. No partial overwrite at any interruption point. | FR-10, §8 |
| FR-019 | Restoring over an unavailable (unreadable) dataset requires the same explicit confirmation as the 002 unavailable-dataset reset. | FR-10, 002 FR-018 |
| FR-020 | Provide on-screen reports: ledger summary as of a date, filtered transaction history and payment history (from 004). Show the user-selection label, exclusions, undecided items, valuation timestamps and incomplete states. | FR-09 |
| FR-021 | Plaintext CSV export only after an explicit action and warning acknowledgement. Use the CSV rules in the plan (UTF-8, record types, decimal strings, formula-injection guard). Generate in memory and do not persist plaintext. PDF is a package proposal. | FR-09 |
| FR-022 | Assessment content in reports (scope, nisab/valuation evidence, hawl dates, rule version, result, limitations) comes only from 004 through a read-only port. Without an approved policy it is labelled as provisional synthetic output or omitted. | FR-09, §3 |
| FR-023 | Payment history shows 004 payment records (amount, currency, effective date, linked assessment, optional local receipt). Never derive an outstanding balance without 004's approved conversion and allocation rules, and never double-count a payment also recorded as spending. | FR-09 |
| FR-024 | Whole-dataset deletion also removes inbox items, attachments, restore staging, outbox files and capture temporary files. The explanation distinguishes deleting app data from deleting exported files, shared copies and original photos. | FR-10 |
| FR-025 | No financial content in logs, diagnostics, notifications or network traffic. The Android manifest keeps no `INTERNET` permission, `FLAG_SECURE` stays on, and new app-managed directories remain excluded from OS backup and device transfer. | §6, §7 |
| FR-026 | All new journeys are offline, in Thai and English, usable with screen readers and large text, with non-colour status cues. | §7 |
| FR-027 | Every platform-dependent capability (image source, share intake, discovery, OCR engine, file import, delivery, PDF) sits behind an in-repo port with typed outcomes and a fake. Adding a concrete package requires explicit user approval recorded in [package-proposals.md](package-proposals.md). | Constitution: dependencies |

## Edge cases and required outcomes

- **Incorrect OCR:** a misread amount or date is editable before posting. The ledger receives only the confirmed value, and provenance records which fields the user corrected.
- **Ambiguous slip dates:** a two-digit year ("69") or numeric date ("03/04/26") produces candidates (BE/CE, day/month order). It never auto-resolves from locale.
- **Unsupported slip:** no template match means no extracted values, even if the text contains digits. The image may still be attached to a manually entered entry.
- **Duplicate images:** an exact byte match reopens the existing candidate. A re-screenshot or recompressed image is not an exact match and goes through the probable-duplicate rule.
- **Revoked permissions:** revocation while a candidate is open never loses that candidate, because the image is already in the encrypted DB. Later imports return `permissionRevoked`.
- **Oversized or undecodable image:** rejected with a reason before storage. No partial candidate.
- **App termination during confirmation:** see FR-005. The candidate's `confirming` state is resolved on launch before the inbox is shown.
- **App termination during backup:** the live DB is only read. Temporary `.part` files are swept, and only verified, finalised containers are listed.
- **Wrong password, corrupted, incompatible or interrupted restore:** distinct outcomes (FR-016). Interrupted restore resumes or rolls back from durable state (FR-018).
- **Low storage:** write failures during backup or restore staging map to `storageFull`/`ioFailure`, clean up staging and leave the live dataset intact.
- **Dataset unavailable** (key locked or lost): backup is impossible and is explained. Restore over it requires reset-equivalent confirmation (FR-019).
- **Policy identifiers unknown to this build** (004): restore behaviour follows 004's rules for historical snapshots. Until defined, treat as `incompatibleNewer`.
- **Exports already shared:** they cannot be recalled or deleted by the app. Deletion wording says so.

## Key entities

- **Capture item:** inbox candidate with source, state (`awaitingReview`, `confirming`, `posted`, `dismissed`), image fingerprint, optional attachment, OCR engine identity, template match, fields with per-field state, duplicate flags, pending command and posted operation link.
- **Attachment:** encrypted image bytes with media type, size and fingerprint. Linked to capture items, ledger operations or (004) payment records.
- **Backup container:** plaintext header (format version, cipher/KDF parameters, payload length, digest) plus an encrypted SQLite3MultipleCiphers payload containing the dataset and an encrypted manifest.
- **Backup manifest:** format and schema versions, app version, created-at, ledger revision, origin dataset ID, policy identifiers, record counts. No amounts, names or notes.
- **Restore session:** staged import, validation outcome, confirmation, new identity and key alias, and swap progress recorded in the bootstrap marker.
- **Report / export request:** report kind, filters, as-of date, language, warning acknowledgement and delivery outcome. Exports are never stored as plaintext.

These are domain concepts. Tables, marker format and container layout are in [data-model.md](data-model.md).

## Acceptance checks

| ID | Requirement | Required evidence and passing outcome |
|---|---|---|
| ACC-01 | FR-001, FR-004, FR-005 | Candidates never change balances before confirmation. Confirming posts exactly one operation through `LedgerService`. Fault injection before submit, after commit before inbox update, and after inbox update leaves one operation and a settled candidate. |
| ACC-02 | FR-002, FR-003, FR-009 | Fake-OCR fixtures: incorrect read corrected before posting; unsupported template yields no values; manual adapter yields all `notRead`; BE/two-digit dates need confirmation; slip balance text never posts an observation. |
| ACC-03 | FR-006, FR-007 | Exact reimport opens the existing item. Probable duplicate is flagged with links. An intentional duplicate posts after explicit confirmation. Deletion removes the fingerprint; dismissal keeps it. |
| ACC-04 | FR-008, FR-027 | Every port outcome (granted, limited, denied, revoked, cancelled, unavailable) leaves inbox and manual entry usable with localized explanations. |
| ACC-05 | FR-011–FR-013 | Round-trip backup of the full fixture. Plaintext header parsed and limited to allowed fields; no synthetic financial marker in file bytes. Opening with a wrong password or wrong KDF iterations fails. Digest and integrity checks pass. |
| ACC-06 | FR-014 | Termination injected at each backup step: live dataset logical dump unchanged, no partial container listed, temporary files swept. |
| ACC-07 | FR-016, FR-019 | Wrong password, single-byte corruption (header, payload, digest), truncation, non-backup file, newer container/schema, unsupported older schema: each yields its outcome. Live dataset dump and file hash unchanged. |
| ACC-08 | FR-017, FR-018 | Restore interrupted at every swap step resumes to exactly old or exactly new. New identity and key alias active; previous key removed; no orphan key or staging left. |
| ACC-09 | FR-011, FR-018 | Restored dataset equals source dataset table-by-table (excluding identity rows rewritten by design). Ledger views, revisions, attachments and settings equal. |
| ACC-10 | FR-020, FR-022, FR-023 | Report fixtures show the selection label, incomplete subtotal, exclusions and timestamps. Payment history shows 004 records without unapproved outstanding balances or double counting. |
| ACC-11 | FR-021 | No export without acknowledgement. CSV parses per RFC 4180 with UTF-8 BOM, record types, exact decimal strings and formula-injection guard. No plaintext file persists after delivery or failure. |
| ACC-12 | FR-024 | Deletion interrupted at each boundary removes inbox, attachments, staging, outbox and temp files and verifies absence. Wording distinguishes exported files and original photos. |
| ACC-13 | FR-025 | Merged Android manifest has no `INTERNET`. No sockets during capture, backup, restore or export. Logs contain no synthetic financial markers. New directories are excluded from backup and transfer. *Device/emulator evidence deferred.* |
| ACC-14 | FR-026 | TalkBack/VoiceOver, large text, Thai/English walkthrough of inbox, backup, restore and reports. *Human gate, deferred.* |
| ACC-15 | PRD §9 | Usability: participants verify imported slips and restore their own backup. *Human gate, deferred.* |
| ACC-16 | PRD §7, §8 gate 2 | OCR ≥95% exact amount/date on a held-out supported-template corpus; p95 latency ≤5 s per image on reference devices. *Blocked on corpus and OCR package approval.* |

Host tests are required for ACC-01 to ACC-12. ACC-13 to ACC-16 need emulator, device or human evidence and stay open in this increment. Under the 2026-10-17 user decision, emulator/simulator runs labelled **emulator-substituted** replace physical devices for this prototype. Human gates are unchanged.

## Success criteria

1. All host suites for ACC-01–12 pass with real SQLite3MultipleCiphers files (no mock for crypto, storage or restore).
2. No fault-injection point loses or duplicates confirmed entries or partially overwrites the live dataset.
3. A backup file and its plaintext header reveal no financial content. Restore under a wrong password reveals nothing beyond "incorrect".
4. Capture, backup, restore and reports work offline with no new package installed. Each blocked capability shows an honest "not available in this build" state.
5. Device, accessibility, usability and OCR-accuracy gates are recorded as open, not claimed.

## Open decisions

| ID | Decision | Current handling |
|---|---|---|
| D-01 | **Scope conflict.** `AGENTS.md` (workspace root) says personal money only: cash, bank and e-wallet. PRD v1.1 and the constitution include user-managed investment accounts. | This spec follows the PRD (backup, reports and capture cover every 002 account type). Capture targets bank/e-wallet slips. The user must reconcile AGENTS.md and PRD. |
| D-02 | **Supported-slip matrix.** PRD §8 gate 2 needs a held-out corpus of real slips per bank template. | Deferred. Needs consented, redacted real-world samples. Synthetic templates exist only in tests. **Changed 2026-10-24 (product-owner decision, [user decisions](../user-decisions-2026-10-22.md) row 9):** the production registry no longer ships empty. It has no bank-specific template, and one generic, bank-agnostic, label-based Thai template (`GENERIC-TH-LABELS` v1) as its fallback; a bank-specific template, when one exists, takes precedence ([data-model.md](data-model.md), "Slip template contract"). Every read field still needs the user's confirmation. Its accuracy on real slips is **unmeasured**, so no slip is "supported" in the PRD §8 gate 2 sense and the per-bank matrix stays deferred. Before 2026-10-24 the registry was empty and every slip was "unsupported" with manual fields. |
| D-03 | OCR engine (Tesseract vs ML Kit vs platform-native). | [package-proposals.md](package-proposals.md). ML Kit text recognition does not support Thai script. Awaiting approval. |
| D-04 | Image source, share intake, file import and delivery: approved packages or in-repo platform channels (Android Storage Access Framework/photo picker, iOS PHPicker/document picker, as the app already does for backup exclusion). | Ports defined now; adapter choice awaits user. |
| D-05 | Backup cipher: ChaCha20-Poly1305 with PBKDF2-HMAC-SHA256 (600,000 iterations), or AEGIS with Argon2id (both present in the bundled SQLite3MultipleCiphers 2.5.0). | Plan selects ChaCha20/PBKDF2 for backup-API compatibility with the live DB. AEGIS is evaluated in the spike. |
| D-06 | **Approved 2026-10-22 as built (≥12 characters, max 128; printable ASCII, space and Thai; `raw:`/`x'` rejection is a separate safety rule).** Passphrase policy (minimum length, allowed characters, Thai SARA AM canonicalisation). | Plan proposes ≥12 characters, printable ASCII, space and Thai block only. Confirm with user. **Still OPEN (2026-10-17):** T012 implements the proposal. Separately, passphrases beginning `raw:`, `x'` or `X'` are always rejected (T001 finding: the KDF is skipped for them). |
| D-07 | Attachment retention (keep slip image after posting? size cap 15 MiB?) and its effect on backup size. | Plan default: keep until the user deletes; cap 15 MiB per image. Confirm. |
| D-08 | Optional photo discovery on Android requires broad media permission, which Google Play restricts. | Deferred; discovery stays off and unbuilt until policy review. |
| D-09 | PDF export with correct Thai shaping. | Proposal (`pdf`); verify Thai rendering before approval. CSV only in this increment. |
| D-10 | Payment record, assessment snapshot and policy-ID schema from 004. | Consumed through `PaymentHistorySource`/`AssessmentReportSource` ports; adapters wait for 004. |
| D-11 | SHA-256 source: in-repo implementation verified against FIPS 180-4 vectors, or approve `crypto` as a direct dependency (already transitive). | In-repo now; proposal recorded. |
| D-12 | Device, accessibility and usability validation. | Deferred per 2026-10-17 decision (emulator substitution; human gates open). |

No religious or calculation-policy question is resolved here. A completed task list or passing host suite does not establish production readiness, the supported-slip matrix or the PRD security review.
