# Tasks: Capture and recovery

**Feature:** 005-capture-recovery  
**Generated:** 2026-10-17  
**Status:** In progress. T001–T010, T012–T017, T019–T022, T028 (image source only) and T029 are complete (host only); 9 tasks are unchecked. `image_picker`, `file_selector` and `share_plus` were approved by the user on 2026-10-22 and installed for T028/T029; this document approves no dependency.

**Inputs:**

- [Specification](spec.md), [plan](plan.md), [data model](data-model.md) and [package proposals](package-proposals.md).
- [002 tasks](../002-core-ledger/tasks.md) and [002 contracts](../002-core-ledger/contracts/ledger.md).
- [Constitution](../../.specify/memory/constitution.md).

This backlog implements the PRD step-4 capabilities that need no new package:

- the slip confirmation inbox with an `OcrPort` and manual/fake adapters;
- duplicate detection;
- encrypted backup and restore;
- on-screen reports and plaintext CSV export through a delivery port.

Real OCR, image picking, share intake, discovery, share/save/import adapters and PDF are **blocked** until the user approves the matching proposal. Zakat payment history and assessment report content depend on **spec 004 (Zakat planning)**, written in parallel at `specs/004-zakat-planning`. These tasks reference 004 only through the `PaymentHistorySource`/`AssessmentReportSource` ports and assume no 004 schema.

Paths are relative to `izakat-thailand/`. FR and ACC IDs refer to this feature's [specification](spec.md), not to 002 or the PRD.

Each task owns the files it lists. A task may also update the shared ARB files, `app/routes.dart` and `app/dependencies.dart` when its UI needs it, with one editor at a time. Generated Drift and localization files follow their generators and are never hand-edited. Run commands from `apps/mobile/` as in the [002 quickstart](../002-core-ledger/quickstart.md).

## Execution and dependency rules

- **Test-first.** Every implementation task writes its listed host tests first and confirms they fail for the intended reason. Only then is behaviour implemented. Crypto, storage, restore and posting tests use real SQLite3MultipleCiphers files through the existing host library, not mocks.
- **Hard gate.** Phase 1 is a hard gate. If T001 cannot demonstrate authenticated, passphrase-keyed backup and re-keyed restore with existing dependencies, mark T012–T018 **blocked**, record the evidence and return to the user. Do not substitute an unreviewed cipher or add a package.
- **Order.** The `Depends` line is the explicit DAG. Default execution is serial. No `[P]` flags are set, because schema, ARB and dependency wiring are shared.
- **Deferred.** Emulator, device, accessibility and usability tasks are **Deferred**. They stay unchecked until their evidence exists. Under the 2026-10-17 policy, emulator/simulator evidence labelled *emulator-substituted* satisfies "device" for this prototype ([002 plan](../002-core-ledger/plan.md) Phase 1). Human gates are unchanged.
- **Blocked.** Tasks marked **Blocked** need an explicit user decision first: package approval, corpus or 004. Approval must be recorded in [package-proposals.md](package-proposals.md) before `pubspec.yaml` changes.
- **Completion.** Mark a task complete only after its Verify/done procedure passes and evidence is recorded under `specs/005-capture-recovery/validation/`. Use synthetic data only; no financial content in fixtures, logs or evidence. Task execution does not authorize commit, push or publication.

## Phase 1 — Feasibility and foundation (hard gate)

- [x] T001 Prove passphrase-keyed backup and re-keyed restore with the bundled SQLite3MultipleCiphers.
  - Files: `apps/mobile/test/data/backup_crypto_spike_test.dart`, `specs/005-capture-recovery/validation/crypto-spike.md`.
  - Depends: none (002 T016 encrypted schema exists). Trace: FR-011, FR-013, FR-014, FR-016, FR-018; ACC-05, ACC-07, ACC-08.
  - Verify / done: write host tests against a synthetic 002 dataset with known marker strings. The tests must show:
    - The `chacha20` live file (`hexkey`, default KDF) copies via `Database.backup` into a new file configured `cipher=chacha20`, `kdf_iter=600000` and `hexkey(utf8(passphrase))`.
    - The new file opens with the right passphrase.
    - It fails with the wrong passphrase, and with the right passphrase at the default `kdf_iter`. This proves the parameter is applied.
    - Its first 16 bytes are not `SQLite format 3\0`, and a byte search finds no marker string.
    - A flipped payload byte fails `integrity_check` or open.
    - Reverse backup into a fresh file under a new random `hexkey` opens through `NativeEncryptedDatabaseOpener(openExisting)` with identical table contents.

    Record page size and reserved-byte compatibility. Measure `kdf_iter` open time on the host, plus on an emulator if available. Optionally measure AEGIS/Argon2id and the ATTACH/`VACUUM INTO` fallbacks for D-05. Record the SQLite3MultipleCiphers documentation checked for the chacha20 KDF and salt.

    Done when every check passes and is recorded. Otherwise mark the recovery tasks blocked with the failing evidence.
  - Evidence (2026-10-17): **host only**; emulator/device runs and emulator KDF timing are deferred per the 2026-10-17 decision. `flutter test test/data/backup_crypto_spike_test.dart` passed 10/10 on SQLite3 Multiple Ciphers 2.5.0 (SQLite 3.53.4). Results:
    - Forward `Database.backup` from the live file to `chacha20`/`kdf_iter=600000`/`hexkey(utf8)` works.
    - The wrong passphrase, the default/`64007`/`599999` iteration counts and the device key all fail.
    - No SQLite magic and no marker appear in the backup bytes, with a positive control.
    - Five single-bit flips fail.
    - A reverse backup under a fresh random key opens via `NativeEncryptedDatabaseOpener(openExisting)` and `verifyOpen` with identical tables.

    Page size is 4096 with 32 reserved bytes in both files. Host `kdf_iter=600000` open takes 305–410 ms (median). Keying finding for T012: passphrases beginning `raw:` or `x'`/`X'` bypass PBKDF2 and must be rejected. Also use `nPage: -1`, because the default step sleeps 250 ms per 5 pages. Details: `validation/crypto-spike.md`.

- [x] T002 Implement streaming SHA-256 without a dependency.
  - Files: `apps/mobile/lib/core/crypto/sha256.dart`, `apps/mobile/test/domain/sha256_test.dart`.
  - Depends: T001. Trace: FR-006, FR-013; ACC-03, ACC-05.
  - Verify / done: write failing tests first, covering:
    - FIPS 180-4 / NIST examples: empty, `abc`, the 448-bit two-block message, and one million `a`;
    - message lengths 0–130 bytes compared with fixed digests generated once by a trusted tool and committed as constants;
    - streaming in random chunk splits equals one-shot;
    - lengths above 2³² bits by arithmetic check.

    Done when all vectors pass, the code has no Flutter, IO or network imports and the code comment says it is for integrity and fingerprints only. If the user approves `crypto` (D-11), replace the code behind the same function and keep the tests.
    - Evidence (2026-10-17, from 004 T009 under D-10): `apps/mobile/lib/core/crypto/sha256.dart` implements this contract (streaming `Sha256`, `sha256`, `sha256Hex`, `sha256Padding`; no imports; documented as for integrity and fingerprints only). `flutter test test/core/sha256_test.dart` 15 passed: NIST empty, `abc`, 448-bit, 896-bit and one million `a`; lengths 0–130 against digests generated once with Python `hashlib` and committed; random chunk splits equal one-shot; length fields above 2³² bits. The shared test lives at `test/core/sha256_test.dart`, not `test/domain/`. See [004 validation/domain.md](../004-zakat-planning/validation/domain.md). Left unchecked here: 005 completion is recorded by the 005 owner (T001 is open).
  - Evidence (2026-10-17): **host only**. Verified by the 005 owner against the criteria above with no code change. `flutter test test/core/sha256_test.dart` passed 15/15. The test stays at `test/core/sha256_test.dart`, shared with 004, rather than `test/domain/sha256_test.dart`. T007 fingerprints and the T012 container digest use it. Details: `validation/backup-domain.md`.

- [x] T003 Add schema v2 with capture, attachment, history and provenance tables. Landed as **schema v3**, because 004 landed v2 first (004 data-model "Schema version ordering").
  - Files: `apps/mobile/lib/features/ledger/data/ledger_database.dart`, `apps/mobile/lib/features/ledger/data/migrations.dart`, `apps/mobile/lib/features/ledger/domain/ledger_models.dart`, `apps/mobile/test/fixtures/schema_v1_fixture.dart`, `apps/mobile/test/data/migrations_v2_test.dart`.
  - Depends: T002. Trace: FR-004, FR-010, FR-011; ACC-01, ACC-09.
  - Verify / done: fix a real v1 database fixture first, created with the current v1 code and synthetic rows. Then test:
    - fresh v2 creation;
    - v1→v2 upgrade preserving every row, trigger and constraint, with `foreign_key_check` clean;
    - the rebuilt `operation_revisions.source` CHECK accepting `slip`;
    - CHECK constraints in [data-model.md](data-model.md);
    - injected failure mid-migration rolling back to an openable v1.

    Done with no destructive fallback, regenerated Drift code and all 002 host suites still green.
  - Evidence (2026-10-18): **host only**. The step is v3 and upgrades a real **v2** fixture (`test/fixtures/schema_v2_fixture.dart`): the captured v2 DDL (38 tables, 4 indexes, 78 triggers at `c689e25`), seeded with 002 rows and 004 planning rows of every single kind through the services. It also upgrades the real v1 fixture through every step. `flutter test test/data/migrations_capture_test.dart` passed 21/21:
    - fresh v3 creation;
    - v2→v3 preserving every row in rowid order and all 78 triggers and 4 indexes byte for byte (002 and 004, including the triggers that read `operation_revisions`), with `foreign_key_check` clean and the result equal to a fresh v3 schema;
    - v1→v3 equal to fresh v3;
    - the rebuilt `operation_revisions` accepting and decoding `slip` (`EntrySource.slip`), and `settings` accepting its two new keys;
    - every capture CHECK and trigger, and `beforeOpen` failing closed for each missing capture trigger;
    - injected failures inside the rebuild and after the step rolling back to an openable v2;
    - a dangling reference refused before commit.

    `payment_attachments` (004) is created here. Upgrades now run with foreign-key enforcement off and `foreign_key_check` before commit, which SQLite requires for the rebuild. `ledger_database.g.dart` is regenerated, and the 004 suite runs its v1→v2 tests under the v2 plan (19/19). Full host suite: 1450/1450. The T003 suite was written right after the schema code, not before it. Details and deviations: `validation/capture-persistence.md`.

- [x] T004 Define ports, production placeholder adapters and test fakes.
  - Files: `apps/mobile/lib/features/capture/application/ports.dart`, `apps/mobile/lib/features/capture/adapters/manual_entry_ocr.dart`, `apps/mobile/lib/features/capture/adapters/unavailable_image_source.dart`, `apps/mobile/lib/features/recovery/application/ports.dart`, `apps/mobile/lib/features/recovery/adapters/app_private_delivery.dart`, `apps/mobile/lib/features/reports/application/ports.dart`, `apps/mobile/test/support/fake_capture_ports.dart`, `apps/mobile/test/support/fake_recovery_ports.dart`, `apps/mobile/test/domain/ports_contract_test.dart`.
  - Depends: T003. Trace: FR-002, FR-008, FR-015, FR-027; ACC-04.
  - Verify / done: write the contract tests first. They cover:
    - each port result variant is typed and carries no platform message text;
    - `ManualEntryOcr` returns `unavailable`;
    - `UnavailableImageSource` returns `unavailable`;
    - `AppPrivateDelivery` returns `notAvailableInThisBuild`;
    - a release-active guard rejects an `OcrPort` whose `info.onDevice` is false;
    - fakes can script each outcome, including permission limited, denied, revoked and cancelled.

    Done with no package import beyond current dependencies and no adapter that opens a socket.
  - Evidence (2026-10-17): **host only**. Built ahead of T003 by user direction; the ports need nothing from schema v2. Test-first: `flutter test test/domain/ports_contract_test.dart` first failed to load, then passed 20/20. Every listed case passes:
    - sealed, exhaustively switched results whose refusals hold only an enum code, with no message, error or stack-trace field (source scan) and OCR text never in `toString`;
    - `ManualEntryOcr` → `unavailable` (on-device), `UnavailableImageSource` → `unavailable` for pick, share intake and discovery, `AppPrivateDelivery` → `notAvailableInThisBuild`;
    - `requireOnDeviceOcr` throws for `onDevice: false` and uses no `assert`;
    - `FakeImageSource`, `FakeOcr`, `FakeDelivery` and `FakeDocumentImport` script every outcome, including limited, denied, revoked and cancelled.

    Port and adapter files import only `dart:typed_data` and relative files, with no `Socket`, `HttpClient` or `MethodChannel`. `PaymentHistorySource`/`AssessmentReportSource` are **not** declared: 004 T014 owns them and has not landed, so `reports/application/ports.dart` holds only `PdfRendererPort` and a note. Added beyond the file list: `recovery/adapters/unavailable_document_import.dart`, the production `DocumentImportPort` placeholder. Full host suite: 1170/1170. `flutter analyze` is clean, and `dart format` changed 0 files. Details: `validation/ports-and-csv.md`.

## Phase 2 — Capture inbox

### Story 1 — Review a slip before it becomes an entry (P1)

- [x] T005 [US1] Implement capture item, field states and state machine.
  - Files: `apps/mobile/lib/features/capture/domain/capture_item.dart`, `apps/mobile/lib/features/capture/domain/slip_fields.dart`, `apps/mobile/test/domain/capture_item_test.dart`.
  - Depends: T004. Trace: FR-003, FR-004, FR-007, FR-009; ACC-01, ACC-02.
  - Verify / done: write table-driven tests first. They cover:
    - every allowed and forbidden transition;
    - `notRead` never holds a value, and `userCorrected` keeps the original read value;
    - confirmation is rejected without an account, a direction or a confirmed date;
    - no direction is ever derived from the amount sign or size;
    - balance-like fields cannot be mapped;
    - a posted item cannot be deleted until its operation is voided.

    Done when the domain has no Flutter, DB or network import.
  - Evidence (2026-10-17): **host only**. Built as pure domain code ahead of T002–T004 by user direction; `EntrySource.slip` (T003) and the ports (T004) are untouched. Test-first: `flutter test test/domain/capture_item_test.dart` first failed to load (no domain files), then passed 31/31. The full host suite passed 886/886, and `flutter analyze` is clean. Covered:
    - an 8-action × 4-state transition table;
    - sealed field states, so `notRead` has no value, and persisted-row restore rejects invalid parts;
    - `userCorrected` keeps the original read value;
    - confirmation is refused without a direction, an account or transfer endpoints, or a confirmed date;
    - no direction is derived from the amount;
    - there is no balance field;
    - a posted item cannot be deleted until its operation is voided.

    `confirming` items cannot be deleted; launch recovery settles them first. A source scan shows no Flutter, IO, DB or network import. Details: `validation/capture-domain.md`.

- [x] T006 [US1] Implement the template registry and Thai/Latin slip parsing.
  - Files: `apps/mobile/lib/features/capture/domain/slip_templates.dart`, `apps/mobile/lib/features/capture/domain/slip_parsing.dart`, `apps/mobile/test/fixtures/capture_cases.dart`, `apps/mobile/test/domain/slip_parsing_test.dart`.
  - Depends: T005. Trace: FR-002, FR-003; ACC-02.
  - Verify / done: write synthetic OCR-text fixtures first for templates `SYNTHETIC-A`/`SYNTHETIC-B`. Use no real bank names or numbers. Test:
    - `1,250.00 บาท` → 125000 minor units;
    - Thai digits;
    - excess decimals give `notRead`;
    - `17 ต.ค. 69` gives ambiguous BE/CE candidates including 2026-10-17;
    - `17/10/2569` gives a BE candidate;
    - `03/04/26` gives both day/month orders;
    - unmatched text with digits gives no values;
    - incorrect-OCR fixture (1,520.00 read) is editable to 1,250.00 as `userCorrected`;
    - the production registry is empty.

    Done with no `double` in parsing.
  - Evidence (2026-10-17): **host only**. Test-first: `flutter test test/domain/slip_parsing_test.dart` first failed to load, then passed 21/21. Every listed case passes:
    - `1,250.00 บาท` → 125000;
    - Thai digits;
    - excess decimals and an unknown currency give `notRead`;
    - `17 ต.ค. 69` → 2026-10-17 (BE) or 2069-10-17 (CE), with no suggestion;
    - `17/10/2569` → BE 2026-10-17;
    - `03/04/26` → both orders, never resolved;
    - unmatched text gives no values, and so does a slip matching two templates;
    - a misread 1,520.00 is corrected to 1,250.00 as `userCorrected` and confirms as 125000;
    - `SlipTemplateRegistry.production` is empty.

    Balance-like lines are dropped before rules run (`SYNTHETIC-LOOSE`). The source scan finds no `double`. The fixtures are `SYNTHETIC-A`/`-B`/`-LOOSE` only. Details: `validation/capture-domain.md`.
  - Change (2026-10-24, product-owner decision; D-02 changed): the production registry is no longer empty. It holds the generic label-based Thai template `GENERIC-TH-LABELS` v1 (`capture/domain/generic_slip_template.dart`) as a fallback behind bank-specific templates (none yet). Two matching bank-specific templates still give an unmatched slip.
    - The "production registry is empty" check is replaced by "no bank-specific template, generic fallback".
    - Test-first: `test/domain/generic_slip_template_test.dart` (fixtures `test/fixtures/generic_slip_cases.dart`, six synthetic label layouts) first failed to load, then passed 23/23. The full host suite passed 1748/1748.
    - Field confirmation rules are unchanged. Details: [data-model.md](data-model.md) and `validation/ocr-spike.md`.

### Story 2 — Avoid importing the same slip twice (P1)

- [x] T007 [US2] Implement fingerprint and probable-duplicate rules.
  - Files: `apps/mobile/lib/features/capture/domain/duplicates.dart`, `apps/mobile/test/domain/duplicates_test.dart`.
  - Depends: T006. Trace: FR-006, FR-007; ACC-03.
  - Verify / done: write tests first. They cover:
    - identical bytes give `exactDuplicate`, while a single changed byte does not;
    - amount+currency with date ±1 day matches, ±2 days does not, and a different currency does not;
    - identical non-empty references match and empty references never match;
    - flags are evidence only, with no merge or dismissal;
    - two intentional identical purchases can both be confirmed after explicit `confirmedDistinct`;
    - a dismissed fingerprint still matches, while a deleted one does not.
  - Evidence (2026-10-17): **host only**. Test-first: `flutter test test/domain/duplicates_test.dart` first failed to load, then passed 22/22. Every listed case passes:
    - an exact byte match reopens the item, and a change to the first, middle or last byte does not;
    - ±1 day matches across month, year and leap-day ends, ±2 does not, and a different currency or amount does not;
    - amounts compare in minor units;
    - identical non-empty references match (candidates and operations), while blank or different ones do not;
    - flags start `open` and change no item, and only an explicit decision resolves one, once;
    - two identical purchases both reach `confirming` after `confirmedDistinct`;
    - a dismissed fingerprint matches, and a deleted one does not.

    Ambiguous dates match on any offered reading. Posted items are represented by their active operation (data-model note). The source scan finds no Flutter, IO, DB or network import and no `double`. Details: `validation/capture-domain.md`.

- [x] T008 [US1] Implement the capture repository on the encrypted DB.
  - Files: `apps/mobile/lib/features/capture/data/capture_repository.dart`, `apps/mobile/test/data/capture_repository_test.dart`.
  - Depends: T007. Trace: FR-001, FR-006, FR-007, FR-010; ACC-01, ACC-03, ACC-12.
  - Verify / done: on real encrypted files, test first:
    - the import transaction (attachment + item) is atomic;
    - exact-duplicate lookup writes nothing;
    - the 15 MiB cap and the media-type allowlist reject before any write;
    - field and flag persistence;
    - dismissal keeps the fingerprint, and deletion removes item, fields, flags, fingerprint and the unlinked attachment;
    - the probable-duplicate query covers both candidates and active operations;
    - a byte search of the DB file finds no OCR marker text.
  - Evidence (2026-10-18): **host only**. Test-first: `flutter test test/data/capture_repository_test.dart` first failed to load, then passed 13/13 on real encrypted files.
    - **Import:** a failure injected between the attachment and the item writes nothing. An exact reimport, also after dismissal, returns the existing item and writes nothing. Oversized, empty and non-allowlisted input is refused before any write, and exactly 15 MiB is accepted.
    - **Persistence:** every field state and the flags round-trip, including a `confirmedDistinct` decision, and a stale row version writes nothing.
    - **Deletion:** it removes the item, its fields, flags in both directions, its fingerprint and the unlinked attachment. A `confirming` item, and a posted item with an active operation, are refused. After the void, the item goes and its link and attachment stay.
    - **Duplicate query:** it covers candidates and active operations, never voided ones.
    - **Privacy:** a byte search finds no OCR or reference marker, and errors are codes only.

    Details: `validation/capture-persistence.md`.

- [x] T009 [US1] Implement the capture service with idempotent posting and launch recovery.
  - Files: `apps/mobile/lib/features/capture/application/capture_service.dart`, `apps/mobile/test/data/capture_service_test.dart`.
  - Depends: T008. Trace: FR-001, FR-002, FR-004, FR-005, FR-008, FR-009, FR-010; ACC-01, ACC-02, ACC-04.
  - Verify / done: test first against the real `LedgerService` and repository with `FakeOcr`/`FakeImageSource`:
    - Import → OCR → review → confirm posts one operation with `EntrySource.slip` and a capture link. Balances are unchanged before confirm.
    - Inject failure before submit, after the ledger commit but before the inbox settles, and after the settle. Relaunch recovery yields exactly one operation and a `posted` item.
    - `validationError`/`needsReview`/`conflict` return the item to review with the command ID cleared.
    - Termination between import and OCR leaves `ocr_status = notRun`, and "Read again" works.
    - Every port outcome leaves manual entry available.
    - `capture_tmp/` is swept at launch.
    - Logs and exceptions carry no OCR text or amounts.
  - Evidence (2026-10-18): **host only**. Test-first: `flutter test test/data/capture_service_test.dart` first failed to load, then passed 27/27 against the real `LedgerService`, repository and storage lifecycle.
    - **Posting:** import → OCR → review → confirm posts one `slip` operation with its date text and reading and one capture link. The ledger revision and balance are unchanged before confirmation.
    - **Crashes:** a crash at `confirmingPersisted`, `ledgerCommitted` or `settled`, then a relaunch, gives exactly one operation and a posted item. Storage closing mid-submit stays `confirming` and posts once on the next launch.
    - **Definitive non-commits:** `validationFailed` (unknown account), `needsReview` (future reading) and `conflict` (stale resubmission) return the item to review with the command cleared.
    - **Termination before OCR:** the item stays `notRun`, and "Read again" recognizes the stored bytes or re-parses stored text.
    - **Ports:** every image-source and OCR outcome keeps manual entry available, and an off-device OCR port is refused.
    - **Sweep and gate:** `capture_tmp/` is swept at launch, and the duplicate gate needs an explicit `confirmedDistinct`.
    - **Privacy:** nothing is printed, and no result or error contains slip text or an amount.

    Own-account transfer slips post with `TransferPayload.entrySource = slip`; existing transfer digests are unchanged. Details: `validation/capture-persistence.md`.

- [x] T010 [US1] Build the inbox and review screens.
  - Files: `apps/mobile/lib/features/capture/presentation/inbox_screen.dart`, `apps/mobile/lib/features/capture/presentation/capture_review_screen.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/capture_test.dart`.
  - Depends: T009. Trace: FR-001, FR-003, FR-004, FR-006, FR-007, FR-008, FR-026; ACC-01, ACC-02, ACC-03, ACC-04.
  - Verify / done: write widget tests first. They cover:
    - "Not read" is shown distinctly from values, with a label rather than colour alone;
    - no preselected account or direction;
    - ambiguous dates use the 002 date-confirmation flow;
    - possible-duplicate banner with links and an explicit "This is a separate payment";
    - dismiss and delete use distinct wording;
    - posted items link to the ledger entry;
    - each image-source outcome has a Thai/English message and keeps "Enter manually" available;
    - "Add slip from photo" says it is not available in this build while `UnavailableImageSource` is wired;
    - semantics labels and large-text layout in both languages.

    Done with no hardcoded strings and no auto-posting.
  - Evidence (2026-10-18): **host only**; emulator runs (T011) and screen-reader/native Thai review (T025) are deferred. Test-first: `test/presentation/capture_test.dart` first failed to load (no screens), then passed 15/15 over the real `CaptureService` and `LedgerService` (in-memory ledger, `FakeOcr`, `FakeImageSource`), each case in English and Thai:
    - every field of a manual candidate reads "Not read" with an icon, never `0`;
    - no direction or account is preselected, and confirming without them names each missing choice and posts nothing;
    - a slip's `17 ต.ค. 69` offers its BE and CE readings for an explicit choice, and a typed `17/10/2569` goes through the 002 date-confirmation flow;
    - a second image of the same payment shows the duplicate banner with a link to the other slip and blocks posting until "This is a separate payment";
    - dismiss and delete have distinct wording and effects, with the ledger unchanged;
    - a posted item links to its ledger entry;
    - all seven image-source outcomes have their own message and keep "Enter manually"; with `UnavailableImageSource`, "Add slip from photo" says it is not available in this build;
    - text scale 2.0, semantics labels and the tap-target guidelines pass.

    Manual entry posts one `slip` operation end to end, and a corrected amount posts the corrected value labelled "Corrected by you". `release_scope_test` passes on the new keys. Full host suite: 1582/1582. `flutter analyze` is clean. Details: `validation/presentation.md`; Thai sheet: `validation/thai-string-review.md`.

- [ ] T011 [US1] **Deferred** — Verify the capture stories on emulators.
  - Files: `apps/mobile/integration_test/capture_inbox_test.dart`, `specs/005-capture-recovery/validation/capture.md`.
  - Depends: T010. Trace: FR-001–FR-010; ACC-01, ACC-02, ACC-03, ACC-04.
  - Verify / done: with fake adapters injected in a test build, run Stories 1–2 on Android API 36/24 emulators and the iOS simulator in airplane mode, with force-stop during confirmation. Done with evidence labelled *emulator-substituted*. Physical devices remain required before any distributable build.

## Phase 3 — Encrypted backup and restore

### Story 3 — Keep an encrypted backup I can trust (P1)

- [x] T012 [US3] Implement the container codec, manifest model and passphrase policy.
  - Files: `apps/mobile/lib/features/recovery/domain/backup_container.dart`, `apps/mobile/lib/features/recovery/domain/backup_manifest.dart`, `apps/mobile/lib/features/recovery/domain/passphrase_policy.dart`, `apps/mobile/lib/features/recovery/domain/recovery_outcomes.dart`, `apps/mobile/test/domain/backup_container_test.dart`, `apps/mobile/test/domain/passphrase_policy_test.dart`.
  - Depends: T001, T002. Trace: FR-012, FR-013, FR-016; ACC-05, ACC-07.
  - Verify / done: test first.
    - **Header:** encode/decode against the [data-model](data-model.md#backup-container) table; reject bad magic, nonzero reserved bits, out-of-range `kdf_iter`, a length mismatch and newer versions with distinct outcomes.
    - **Digest:** covers header and payload.
    - **Manifest:** rejects any key outside the allowlist and any value that is an amount, name or note.
    - **Passphrase:** 11 characters are rejected and 12 accepted; ASCII and Thai are accepted; emoji and Latin combining marks are rejected; U+0E4D U+0E32 is canonicalised to U+0E33; the confirmation mismatch is rejected; key bytes are UTF-8 of the canonical form; the buffer is zero-filled after use.
  - Evidence (2026-10-17): **host only**. Test-first: both suites first failed to load. Then `backup_container_test.dart` passed 50/50 and `passphrase_policy_test.dart` passed 19/19.
    - **Header:** every field is checked at its offset.
    - **Malformed containers:** 27 cases give typed `ContainerError`s, covering every error. Each maps to a V1–V3 outcome (`notABackup`, `damaged`, `incompatibleNewer` or `incompatibleFormat`).
    - **Digest:** it covers bytes 0–47 and the payload, a single bit flip at 13 positions is detected, and streaming equals one-shot.
    - **Manifest:** keys outside the allowlist, missing keys and amount/name/note values are rejected, including inside the JSON values. `policy_ids` is a plain list with no 004 dependency.
    - **Passphrase:** every listed case passes.
    - **Raw-key syntax (T001 finding):** a passphrase beginning `raw:`, `x'` or `X'` is rejected at creation and at restore.
    - **`PRAGMA kdf_iter`:** its text value is parsed.

    D-06 stays **OPEN**. The rule is recorded in the plan and data-model. Full host suite: 1130/1130. `flutter analyze` is clean, and `dart format` changed 0 files. Details: `validation/backup-domain.md`.

- [x] T013 [US3] Implement the backup writer and service with verification and termination safety.
  - Files: `apps/mobile/lib/features/recovery/data/backup_writer.dart`, `apps/mobile/lib/features/recovery/data/outbox_store.dart`, `apps/mobile/lib/features/recovery/application/backup_service.dart`, `apps/mobile/test/data/backup_service_test.dart`.
  - Depends: T012. Trace: FR-011, FR-013, FR-014, FR-015; ACC-05, ACC-06.
  - Verify / done: on a full synthetic fixture (002 stories, templates, drafts, settings, capture items and attachments), test first:
    - the snapshot is taken under the `LedgerService` write gate, and a concurrent write waits;
    - the manifest records the revision and counts;
    - the container is renamed only after `flush`;
    - post-write verification re-runs restore validation V1–V7;
    - `backup_history` holds outcome codes only;
    - retention allows at most 3, and a 4th requires confirmation;
    - a byte scan of the container finds no synthetic markers.

    Inject termination after each procedure step. The live DB logical dump and file hash are unchanged, no `.part` is listed, and the launch sweep removes leftovers. Report progress for the 10,000-operation fixture and record its timing.
  - Evidence (2026-10-18): **host only**. Test-first: the suite first failed to load, then `flutter test test/data/backup_service_test.dart` passed 13/13. Results:
    - The snapshot runs under the repository write gate; a concurrent write waits and is not in the backup.
    - The manifest holds the revision and counts.
    - The container is flushed and verified (V1–V7, manifest equal) *before* its rename (decision 1).
    - Retention allows 3; the 4th needs confirmation and replaces the oldest only after verification.
    - A byte scan finds no marker.
    - Kills after each of the six steps leave the live dump and hash unchanged and list no work file; the launch sweep removes leftovers.
    - Backgrounding cancels the backup, and an outbox write failure leaves the session open.

    Timing for 10,000 operations at `kdf_iter` 600,000: 1.3 s on the host. Not covered:
    - capture items and attachments in the fixture (schema v2 not landed);
    - persistent `backup_history`: only the `BackupHistoryLog` port and code-only entries exist, because the table arrives with T003.

    Details: `validation/backup-restore.md`.
  - Evidence (2026-10-18, schema v2 integration): **host only**. This follows the merge onto 004's planning schema v2.
    - The manifest's `policy_ids` are now read under the snapshot's write gate from 004's `referencedPolicyIdsOf`, sorted. A session below v2 gives `[]`.
    - `record_counts` now counts `assessments` (`assessment_snapshots`) and `payments` (`zakat_payments`) through `manifestCountTables`. Before, these keys were looked up as table names that do not exist.
    - Tests expect `LedgerMigrationPlan.current` instead of a hard-coded v1. `backup_service_test` passed 13/13.
    - `restore_planning_test` backs up a v2 dataset with prices, a saved snapshot and a payment: `policy_ids = [provisional-2026.1]`, one assessment, one payment.

    Details: `validation/backup-restore.md`, "Schema v2 integration".
  - Evidence (2026-10-18, schema v3 carry-overs): **host only**. The two items "not covered" above are now covered. In `test/data/restore_capture_test.dart`, passing 4/4:
    - the fixture holds capture items, attachments and a posted slip, and the manifest counts `attachments` 2, `capture_items` 3 and `templates` 1, with the header's attachments flag set;
    - `backup_history` is persisted by `LedgerBackupHistoryLog` with codes, versions and the outbox name only, and earlier rows travel with later backups.

    Production wiring of the history log is T017. Details: `validation/capture-persistence.md`.

### Story 4 — Restore my records safely (P1)

- [x] T014 [US4] Implement restore staging and validation.
  - Files: `apps/mobile/lib/features/recovery/data/restore_stager.dart`, `apps/mobile/test/data/restore_validation_test.dart`.
  - Depends: T013. Trace: FR-016, FR-019; ACC-07.
  - Verify / done: produce corrupted inputs with test helpers, then test first that each yields its exact outcome:
    - wrong password → `wrongPassword`;
    - single-byte flips in header, digest and payload, and truncation at several offsets → `damaged`;
    - a zero-length file, a plain SQLite file and a 002 live DB file → `notABackup`;
    - container v2, an unknown scheme and schema v99 → `incompatibleNewer`/`incompatibleFormat`;
    - below the minimum schema → `incompatibleOlder`;
    - unknown 004 policy IDs → `incompatibleNewer` until 004 defines otherwise;
    - simulated write failure → `storageFull`/`ioFailure`.

    After every case the live dataset dump and file hash are unchanged and `staging/` is empty.
  - Evidence (2026-10-18): **host only**. Test-first: `flutter test test/data/restore_validation_test.dart` first failed to load, then passed 41/41. Every listed case gives its exact outcome:
    - the wrong password;
    - 8 single-byte flips and 7 truncations;
    - zero-length, plain SQLite and live 002 files;
    - container v2, an unknown scheme, schema v99 and a newer manifest format;
    - below the minimum schema;
    - V5 consistency mutations;
    - ENOSPC/other IO at each step (`storageFull`/`ioFailure`).

    The live dump and hash are unchanged and `staging/` is empty after every case. **Unknown 004 policy IDs are restorable**, reported as `unknownPolicyIds` for read-only display, per 004 D-09, which now defines this. Details: `validation/backup-restore.md`.
  - Evidence (2026-10-18, schema v2 integration): **host only**. `flutter test test/data/restore_validation_test.dart` passed 42/42.
    - The schema cases are now derived from `LedgerMigrationPlan.current`: below the minimum (current + 1) and older than the build (current + 1).
    - New: a payload claiming exactly current + 1 gives `incompatibleNewer`.
    - The test harness passes the build's `knownPolicies` as known IDs. The production restore wiring (T017) must do the same.

- [x] T015 [US4] Implement marker format 2, re-keyed preparation, the resumable swap and bootstrap resume.
  - Files: `apps/mobile/lib/platform/dataset_bootstrap.dart`, `apps/mobile/lib/features/recovery/data/restore_swap.dart`, `apps/mobile/lib/features/recovery/application/restore_service.dart`, `apps/mobile/test/platform/restore_swap_test.dart`, `apps/mobile/test/data/restore_roundtrip_test.dart`.
  - Depends: T014. Trace: FR-017, FR-018, FR-019; ACC-08, ACC-09.
  - Verify / done: test first.
    - **Marker:** format 1 reads as 2; strict validation of `restore`/`cleanup`; traversal and foreign aliases rejected.
    - **Preparation:** writes a new key alias, runs the migration on an older staged schema and rewrites `dataset_meta` identity. It reopens through `NativeEncryptedDatabaseOpener`.
    - **Fault injection:** interrupt after S0–S5 and inside each rename, including sidecars, then relaunch. Every row of the resume table is reached. The outcome is exactly the old dataset (dump and hash) or exactly the restored one, never empty, never mixed, with no orphan key or staging.
    - **Inconsistent states:** these enter unavailable/recovery and touch nothing.
    - **Round trip:** restored tables equal the source except the documented identity, provenance and manifest rows. Ledger views, revisions and attachments are equal.
    - **Over an unavailable dataset:** requires reset confirmation.
  - Evidence (2026-10-18): **host only**. Test-first: both suites first failed to load. Then `flutter test test/platform/restore_swap_test.dart` passed 33/33 and `test/data/restore_roundtrip_test.dart` 6/6.
    - **Marker:** format 1 reads as 2 and 17 malformed or foreign journals are refused. Format 1 is still written while no journal is pending (decision 2).
    - **Kills:** a kill after each of the 13 forward boundaries, including the sidecar rename, then a relaunch, gives exactly the old dataset (dump and hash) or exactly the restored one, with no orphan key or staging. Every resume-table row is reached, and a resume that is itself killed still settles.
    - **Inconsistent facts:** six inconsistent states report `markerInvalid` and touch nothing.
    - **Round trip:** tables are equal except the `dataset_meta` identity, under a fresh key and dataset ID.
    - **Migration:** an older staged schema migrates forward through the existing migrations (test v2 plan).
    - **Reset confirmation:** a restore over an unavailable dataset requires it for the matching identity.

    Timing for 10,000 operations: staging takes 0.6 s and the restore 1.6 s. The `restore_provenance` row is deferred to the schema step. Details and the step-order refinements: `validation/backup-restore.md`.
  - Evidence (2026-10-18, schema v2 integration): **host only**. `test/data/restore_roundtrip_test.dart` passed 6/6. Its probe plan was renumbered to current + 1, as in 004's `migrations_test.dart`, and a v2 backup migrates to it. New `test/data/restore_planning_test.dart` passed 4/4:
    - **v2 with planning rows:** every planning row, `planning_meta` and the revision are restored. The sealed snapshot is byte-identical and still reproduces. The trigger map equals the source's, including all 32 planning triggers, so the identity rewrite re-creates only `dataset_meta_identity`. The file reopens through the v2 `beforeOpen`, and `dataset_meta_identity` and `planning_meta_identity` still abort.
    - **v1 backup:** a real v1 fixture backup restored into the v2 build migrates to v2 with every v1 row and trigger unchanged, and accepts planning commands.

    Full host suite: 1385/1385. `flutter analyze` is clean, and `dart format` changed 0 files. Details: `validation/backup-restore.md`, "Schema v2 integration".
  - Evidence (2026-10-18, schema v3 carry-overs): **host only**. The deferred `restore_provenance` row is now written. Preparation appends one row after any migration: restore ID, restore time, origin dataset, backup creation time, container and schema versions. Earlier rows travel with later backups: two restores give two rows. In `test/data/restore_capture_test.dart`, 4/4:
    - the v3 round trip keeps every capture row and attachment byte;
    - a **v2** backup (the real v2 fixture with 002 and 004 rows) restored into the v3 build migrates to v3 with every v2 row and all 78 triggers unchanged, and then posts a slip.

    The existing round-trip comparisons now also exclude `restore_provenance`, a documented difference, and `restore_roundtrip_test` asserts the row. Full host suite: 1450/1450. Details: `validation/capture-persistence.md`.

- [x] T016 Extend deletion and lifecycle to the new directories.
  - Files: `apps/mobile/lib/platform/dataset_deletion.dart`, `apps/mobile/lib/app/storage_lifecycle.dart`, `apps/mobile/test/platform/deletion_subdirectories_test.dart`.
  - Depends: T015. Trace: FR-010, FR-024, FR-025; ACC-12, ACC-13.
  - Verify / done: test first.
    - Deletion removes `capture_tmp/`, `outbox/`, `outbox/tmp/` and `staging/` recursively, and the marker `restore`/`cleanup` keys.
    - Interruption at each boundary resumes and verifies absence.
    - Deletion during a pending restore removes both identities' files and keys.
    - Every new path resolves inside `izakat_dataset/`, the directory covered by the Android exclusion rules and the iOS exclusion. A regression test asserts this.
    - Backgrounding during backup or restore cancels or resumes at a safe point.
    - Deletion text mentions exported files, shared copies and original photos.
  - Evidence (2026-10-18): **host only**. Test-first: `flutter test test/platform/deletion_subdirectories_test.dart` first failed to load, then passed 12/12.
    - **Subdirectories:** deletion removes `capture_tmp/`, `outbox/`, `outbox/tmp/` and `staging/` recursively, and the journal's key.
    - **Resume:** interruption at every destructive boundary resumes and verifies absence, both for a plain deletion and during a pending restore.
    - **Pending restore:** deletion during a restore killed after `prepare:copy`, `s2:main`, `s3` or `s4` removes both identities' files and keys.
    - **Paths:** every new path is inside `izakat_dataset/`. The test also reads the Android `backup_rules.xml`/`data_extraction_rules.xml` and the iOS `AppDelegate.swift` exclusions.
    - **Backgrounding:** backgrounding before S0 cancels; during preparation, the swap completes and then locks.
    - **Launch sweep:** it keeps only verified backups.

    **The deletion wording is carried to T017** (ARB/UI out of scope here). Full host suite: 1275/1275. `flutter analyze` is clean, and `dart format` changed 0 files. Details: `validation/backup-restore.md`.

- [x] T017 [US3] Build the backup and restore screens.
  - Files: `apps/mobile/lib/features/recovery/presentation/backup_screen.dart`, `apps/mobile/lib/features/recovery/presentation/restore_screen.dart`, `apps/mobile/lib/features/ledger/presentation/dataset_settings_screen.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/recovery_test.dart`.
  - Depends: T016. Trace: FR-012, FR-014, FR-015, FR-016, FR-017, FR-019, FR-026; ACC-05, ACC-06, ACC-07, ACC-08.
  - Verify / done: write widget tests first. They cover:
    - the password is entered twice, with the policy errors and the "cannot be recovered" and "independent of biometrics" text;
    - obscured fields that are cleared after use;
    - progress and cancel;
    - "Created and verified" with date and counts only;
    - the same-install limitation and "Save or share — not available in this build";
    - restore from an outbox entry, with each outcome message;
    - the manifest summary, then an explicit replace confirmation and the "back up current records first" offer;
    - the unavailable-dataset path, which requires reset confirmation;
    - Thai/English, semantics and large text;
    - carried from T016: deletion text mentions exported files, shared copies and original photos.
  - Evidence (2026-10-18): **host only**; emulator force-stop runs (T018), screen-reader/native Thai review (T025) and the `FLAG_SECURE` check (T024) are deferred. Test-first: `test/presentation/recovery_test.dart` first failed to load (no screens), then passed 24/24 over real SQLite3MultipleCiphers files, each case in English and Thai:
    - the passphrase is entered twice; too short, mismatch, raw-key prefix and emoji each have a message; "cannot be recovered" and "separate from biometrics" are shown first;
    - both fields are obscured `PrivateTextField`s with no suggestions, autocorrect, learning or counter, and are cleared after every attempt;
    - progress is shown, and cancel gives "cancelled" with nothing listed (new `createBackup(isCancelled:)`, +4 cases in `backup_service_test`, 17/17);
    - "Created and verified" shows the date and counts only, and history records `verified`;
    - the same-install limitation is stated, and "Save or share" reports not available in this build;
    - with three backups kept, a new one needs "Replace the oldest backup";
    - restore from an outbox entry: wrong passphrase, raw-key prefix and a foreign file each give their message with the live dump unchanged; a valid backup shows its summary, offers "Back up current records first" and replaces only after the explicit confirmation;
    - over an unavailable dataset the reset confirmation is required too;
    - text scale 2.0, semantics labels and the tap-target guidelines pass;
    - the T016 deletion wording names exported files, shared copies and original photos.

    Production wiring passes `knownPolicies` keys to `RestoreStager`: a saved estimate under `provisional-2026.1` stages through the composed service with no unknown IDs. Full host suite: 1582/1582. `flutter analyze` is clean. Details: `validation/presentation.md`.

- [ ] T018 [US4] **Deferred** — Verify backup and restore on emulators with force-stop at each step.
  - Files: `apps/mobile/integration_test/backup_restore_test.dart`, `specs/005-capture-recovery/validation/recovery.md`.
  - Depends: T017. Trace: FR-011–FR-019, FR-024; ACC-05, ACC-06, ACC-07, ACC-08, ACC-09, ACC-12.
  - Verify / done: on Android API 36/24 emulators (debug + profile) and the iOS simulator, in airplane mode:
    - back up, then force-stop at each backup step;
    - restore wrong, damaged and valid files;
    - force-stop at each swap step, then relaunch and compare dumps.

    Done with *emulator-substituted* evidence. Keystore/Keychain locked states and physical-device behaviour remain open.

## Phase 4 — Reports and export

### Story 5 — Review reports and payment history and export them deliberately (P2)

- [x] T019 [US5] Implement report models and the report service over 002 queries and 004 ports.
  - Files: `apps/mobile/lib/features/reports/domain/report_models.dart`, `apps/mobile/lib/features/reports/application/report_service.dart`, `apps/mobile/test/support/fake_report_sources.dart`, `apps/mobile/test/data/report_service_test.dart`.
  - Depends: T004, T016. Trace: FR-020, FR-022, FR-023; ACC-10.
  - Verify / done: on the 002 fixtures, test first:
    - recorded wealth 469,000, with the undecided investments case giving 340,000 incomplete and labelled;
    - exclusions and undecided accounts listed;
    - valuation dates shown;
    - history filters reuse `queryHistory`.

    With fake 004 sources:
    - payments are listed with their fields;
    - no outstanding balance is computed without an approved-rules flag;
    - a payment also recorded as spending is flagged, not double-counted;
    - assessment content without approval is labelled provisional or omitted.

    Done with no new money arithmetic outside 002 projections.
  - Evidence (2026-10-18): **host only**. Test-first: `flutter test test/data/report_service_test.dart` first failed to load, then passed 19/19 on a real encrypted DB seeded through `LedgerService`, with fake 004 sources.
    - **Summary:** as of 20 March, recorded wealth is 469,000.00 (complete) and the selected subtotal 340,000.00 (incomplete, `userSelected`). Stocks are listed excluded and the fund undecided, with the fund's valuation date 15 March. CSV cells for undecided or excluded values are empty with a status, never `0`.
    - **History:** every `queryHistory` page is returned in order for six filters.
    - **Payments:** lines have their fields, an `also_recorded_as_spending` flag and no balance field or column. The summary is unchanged by a wired payment source.
    - **Assessments:** lines are provisional, never certified, and carry the policy ID and status. Required label keys are enforced, and there is no remaining amount without approved allocation rules.
    - **Arithmetic:** totals are the 002 `AggregateView` values.
  - Also built here: the service side of export. CSV is built in memory only after an acknowledgement, handed to `ExportDeliveryPort` and zero-filled; no file is written. `export_history` rows hold outcome codes only (`reports/data/export_history_store.dart`, outside the file list). T021 keeps the UI, wiring and widget tests.
  - Mutation checks (labels, remaining amount, zero-fill, acknowledgement) each fail the suite. Full host suite: 1473/1473. `flutter analyze` is clean, and `dart format` changed 0 files. Details and decisions: `validation/ports-and-csv.md`, "T019 report service and T022".

- [x] T020 [US5] Implement the CSV writer.
  - Files: `apps/mobile/lib/features/reports/domain/csv_writer.dart`, `apps/mobile/test/domain/csv_writer_test.dart`.
  - Depends: T019. Trace: FR-021; ACC-11.
  - Verify / done: test first.
    - UTF-8 BOM and CRLF line endings.
    - RFC 4180 quoting of commas, quotes and newlines, checked by round-trip parsing in the test.
    - Stable column IDs and `meta` rows with the scope statement, selection label, prototype flag and "not encrypted".
    - Exact decimal strings for THB and a 0-decimal currency, with no `double`.
    - Unknown values are empty plus a status, never `0`.
    - The formula guard prefixes `=`, `+`, `-`, `@`, TAB and CR.
    - Thai text is preserved.
  - Evidence (2026-10-17): **host only**. Built ahead of T019 by user direction as a generic encoder; T019 chooses the rows. Test-first: `flutter test test/domain/csv_writer_test.dart` first failed to load, then passed 20/20. Every listed case passes:
    - BOM `EF BB BF`, CRLF after every record and no bare LF;
    - comma, quote, LF, CRLF and lone CR round-trip through a strict RFC 4180 parser in the test;
    - stable header IDs (`record_type,key,value` plus the data-model summary/history columns) and `meta` rows first: scope statement, selection label, generated-at, as-of, language, app version, `prototype`, `prototype_notice` and `encryption` ("not an encrypted backup");
    - THB `1250.00`/`0.05` and JPY `1250`, with int64-maximum amounts exact, negatives rejected and no `double` (source scan);
    - unknown values are an empty cell plus a status, never `0`;
    - the guard prefixes `'` to `=`, `+`, `-`, `@`, TAB and CR, including `meta` text;
    - Thai text is preserved byte for byte.

    The writer streams one chunk per record into a `Sink<List<int>>`; `encodeCsv` builds bytes in memory and nothing writes a file. A mutation check (guard without CR, no BOM, CR unquoted) fails the suite. Decisions on the guard, the BOM and `prototype_notice`: `validation/ports-and-csv.md`.

- [x] T021 [US5] Build the reports screens and the export flow with warning and delivery port.
  - Files: `apps/mobile/lib/features/reports/presentation/reports_screen.dart`, `apps/mobile/lib/features/reports/presentation/export_sheet.dart`, `apps/mobile/lib/l10n/app_en.arb`, `apps/mobile/lib/l10n/app_th.arb`, `apps/mobile/test/presentation/reports_test.dart`.
  - Depends: T020. Trace: FR-020, FR-021, FR-022, FR-023, FR-026; ACC-10, ACC-11.
  - Verify / done: write widget and service tests first. They cover:
    - no export without a fresh acknowledgement of the "not encrypted" warning;
    - bytes go to `FakeDelivery`, and no file is created anywhere under app storage (checked by directory scan);
    - delivery cancelled or failed leaves no file;
    - `AppPrivateDelivery` shows "not available in this build";
    - `export_history` stores outcome only;
    - payment and assessment sections show "available after Zakat planning" when no 004 source is wired;
    - Thai/English, semantics and large text.
  - Evidence (2026-10-18): **host only**; emulator, screen-reader, native Thai and privacy runs (T024, T025) are deferred. Test-first: `test/presentation/reports_test.dart` first failed to load (no screens), then passed 19/19 over the real `ReportService` and `LedgerService` (in-memory ledger; 004 port fakes; `FakeDelivery`/`AppPrivateDelivery`), each case in English and Thai:
    - "Export" stays disabled and nothing is delivered or recorded until "I understand this file is not encrypted" is ticked; the tick is consumed by each export, so the next one needs a new tick;
    - the CSV reaches `FakeDelivery` in memory as `izakat-<kind>-<date>.csv` with a BOM; over a real dataset, the recursive file listing of app storage is unchanged after delivered, cancelled, failed and `AppPrivateDelivery` exports;
    - cancelled, failed and "not available in this build" each have their own message, and `export_history` holds kind, outcome and instants only;
    - without a 004 source, payments and saved estimates say "Available after Zakat planning is installed" and offer no export;
    - the summary shows the selection label, 469,000.00 recorded (complete), the known selected subtotal 340,000.00 labelled incomplete, exclusions, undecided accounts and the valuation date, never `0` for a status;
    - history filters by type and voided state and pages with "Show more";
    - payments show 004 records, "counted once" for spending, and no total or remaining amount;
    - saved estimates show a reports-owned provisional banner and, on every line, the policy ID with the selected-scope, provisional and unapproved-policy labels; the remaining amount is hidden while allocation rules are unapproved;
    - every rendered report text passes the shared release-scope matchers; text scale 2.0, semantics labels and the tap-target guidelines pass.

    Wired in `AppDependencies.compose` through `ReportService.withPlanningSources` (no new zakat import, so the policy_test G7 allowlist is unchanged), with routes `/reports/*` and an overview button. `readSummary` now releases the overview subscription without waiting (decision recorded). Four mutation checks each fail the suite. `release_scope_test` passes on 61 new `reports*` keys. Full host suite: 1632/1632. `flutter analyze` is clean, and `dart format` reports only the untouched Drift output. Details and decisions: `validation/presentation.md`, "T021"; Thai sheet: `validation/thai-string-review.md`.

- [x] T022 [US5] (Was blocked on spec 004; unblocked by 004 T014.) Implement the 004 payment-history and assessment-report adapters.
  - Files: `apps/mobile/lib/features/reports/adapters/zakat_payment_history_source.dart`, `apps/mobile/lib/features/reports/adapters/zakat_assessment_report_source.dart`, `apps/mobile/test/data/zakat_report_sources_test.dart`.
  - Depends: T021 and the 004 tasks that deliver payment records, assessment snapshots and policy identifiers (IDs to be taken from `specs/004-zakat-planning/tasks.md` once published). Trace: FR-011, FR-022, FR-023; ACC-09, ACC-10.
  - Verify / done: map 004's actual schema to the port without changing it. Add 004 tables to the backup round-trip (T015 test) and their policy IDs to the manifest. `csvPayments` columns follow 004. Done when payment and assessment reports and their backup round-trip pass with 004 fixtures and respect 004's approval labelling.
  - Progress (2026-10-18, schema v2 integration): the backup half is done, and the task stays unchecked.
    - 004 tables are in the backup round trip (`test/data/restore_planning_test.dart`).
    - Their policy IDs are in the manifest (`referencedPolicyIdsOf` under the snapshot gate).
    - `assessments` and `payments` are in `record_counts`.

    The report adapters and `csvPayments` are still open.
  - Evidence (2026-10-18): **host only**. `flutter test test/data/zakat_report_sources_test.dart` passed 4/4 against 004's real adapters on an FX-03 dataset.
    - **No adapter files:** 004 T014 shipped and owns `LedgerPaymentHistorySource`/`LedgerAssessmentReportSource` in `zakat/data/planning_sources.dart`. 005 consumes them unchanged and adds no `reports/adapters/zakat_*_source.dart` copies (decision recorded).
    - **Payments:** payment lines follow 004 order and fields. `also_recorded_as_spending` is set only for active linked expenses. Payment-only records leave recorded wealth unchanged, and a payment created with a 500.00 expense lowers it by exactly 500.00, so it is counted once.
    - **`csvPayments`:** columns follow 004's `PaymentRecordView` (`csvPaymentsColumns`, data-model).
    - **Assessments:** `provisional-2026.1`, `unapproved`, not certified, 004's three label keys and no remaining amount.
    - **Round trip:** the payments CSV bytes and assessment lines are identical after a backup and a restore over a clone that had a later payment.

    Its `Depends: T021` concerns the UI only, so it is ticked ahead of T021. The suite was written after the T019 service, which holds the mapping. Details: `validation/ports-and-csv.md`, "T019 report service and T022".

## Phase 5 — Validation, blocked adapters and handoff

- [ ] T023 Run the host gate and record results.
  - Files: `specs/005-capture-recovery/validation/host.md`.
  - Depends: T021. Trace: FR-001–FR-027; ACC-01–ACC-12.
  - Verify / done: run `dart format --set-exit-if-changed`, `flutter gen-l10n`, `dart run build_runner build`, `flutter analyze` and the full `flutter test`, and record counts. Grep changed files for TODO, `print`/`debugPrint` with financial values, `.skip` and `.only`. Confirm `pubspec.yaml`/`pubspec.lock` are unchanged since the start of the feature. Done only when all are green; record any failure and leave this task open.

- [ ] T024 **Deferred** — Inspect privacy, network, manifest and logs on emulators.
  - Files: `specs/005-capture-recovery/validation/privacy.md`.
  - Depends: T018, T023. Trace: FR-010, FR-013, FR-021, FR-025; ACC-13.
  - Verify / done: run capture, backup, restore and export (fake delivery) with synthetic markers, then check:
    - the merged Android manifest has no `INTERNET`;
    - there are 0 sockets;
    - logcat and the iOS console are clean;
    - private-file scans find no plaintext markers outside the encrypted DB and containers;
    - backup and device-transfer exclusions cover the new directories;
    - `FLAG_SECURE` and the privacy cover apply on the new screens.

    Evidence is *emulator-substituted*. The physical-device run and the PRD security review remain open.

- [ ] T025 **Deferred** — Thai/English accessibility for the inbox, backup, restore and reports.
  - Files: `specs/005-capture-recovery/validation/accessibility.md`, `apps/mobile/test/presentation/capture_recovery_accessibility_test.dart`.
  - Depends: T024. Trace: FR-026; ACC-14.
  - Verify / done: run TalkBack/VoiceOver walkthroughs at maximum text scale and native Thai review. Human gate; unchecked until testers run it.

- [ ] T026 **Deferred** — Usability: verifying imported slips and restoring one's own backup.
  - Files: `specs/005-capture-recovery/validation/usability.md`.
  - Depends: T025. Trace: ACC-15; PRD §9.
  - Verify / done: extend the 002 consented synthetic-data protocol with the two tasks. Recruitment needs user authorization. Unchecked until observed sessions exist.

- [ ] T027 **Blocked (D-02, D-03)** — Adopt an approved on-device OCR engine and measure the supported-slip matrix.
  - Files: `apps/mobile/pubspec.yaml`, `apps/mobile/lib/features/capture/adapters/<engine>_ocr.dart`, `apps/mobile/test/data/ocr_adapter_contract_test.dart`, `specs/005-capture-recovery/validation/ocr-corpus.md`.
  - Depends: T023, user approval in [package-proposals.md](package-proposals.md) and a consented held-out corpus. Trace: FR-002, FR-003; ACC-16.
  - Verify / done: the adapter passes the T004 contract with no network, and the merged manifest still has no `INTERNET`. Report per template ≥95% exact amount/date and p95 ≤5 s on agreed devices. Publish the supported-slip matrix. Unchecked until approval and corpus exist.
  - Progress (2026-10-22, **spike, still unchecked**): the product owner approved an on-device spike. `flutter_onnxruntime 1.9.0` (ONNX Runtime 1.28.0) and the bundled PaddleOCR PP-OCRv5 mobile detection and Thai recognition models (Apache-2.0) are installed; `PaddleOcr` is the production `OcrPort` and behaves as manual entry when the models do not load. Host tests for the pure-Dart pipeline and the adapter (fake inference and a fake plugin channel) pass (full suite 1720/1720); the release APK merged manifest is unchanged (no `INTERNET`); iOS minimum raised to 16.0. Synthetic-slip results from a Python reference with the real models are **not** slip-matrix evidence, and the production template registry is still empty (D-02), so no field is read yet. Remaining: the owner-run real-slip evaluation on the user's phone (`integration_test/ocr_slip_eval_test.dart`), a consented corpus and the supported-slip matrix. Details: `validation/ocr-spike.md`.
  - Progress (2026-10-24, **still unchecked**): by product-owner decision, the production registry now has a generic, bank-agnostic, label-based Thai template (`GENERIC-TH-LABELS` v1) as its fallback, so recognised slips can get read fields, each still confirmed by the user. Its accuracy on real slips is **unmeasured**; it is not a supported-slip matrix.
    - The ONNX Runtime 1.28.0 licence and `ThirdPartyNotices.txt`, the PaddleOCR Apache-2.0 licence and the thai-slip-ocr MIT notice are now registered with `LicenseRegistry` at startup (`lib/app/third_party_notices.dart`, `test/release_notices_test.dart`).
    - The app has no licence-page entry point yet; one must ship before any distributable build. Details: `validation/ocr-spike.md`, "Generic label-based template".

- [x] T028 (Was blocked on D-04; image source approved 2026-10-22. Share intake and discovery stay unapproved, D-04/D-08.) Adopt approved image-source, share-intake and (optional) discovery adapters.
  - Files: `apps/mobile/pubspec.yaml`, `apps/mobile/lib/features/capture/adapters/`, `apps/mobile/android/app/src/main/AndroidManifest.xml`, `apps/mobile/ios/Runner/Info.plist`, `apps/mobile/test/data/image_source_adapter_test.dart`.
  - Depends: T027 or T023, plus user approval. Trace: FR-001, FR-008, FR-010; ACC-04, ACC-13.
  - Verify / done:
    - The adapter maps every platform state to the port result.
    - It deletes its temporary copies.
    - Discovery stays off by default and runs at app open only.
    - No `INTERNET` or broad media permission is added without a recorded decision.

    Emulator permission-revocation run is deferred.
  - Evidence (2026-10-22): **host only, image source only**. `image_picker 1.2.4` installed under user decision 3 of 2026-10-22; `receive_sharing_intent` and `photo_manager` are not approved, so share intake and discovery keep `UnavailableImageSource` and discovery stays off. The "T027 or T023" dependency is met by neither (T023 has no recorded gate run); the user decision and the per-task host runs below stand in for it. Test-first: `test/data/image_source_adapter_test.dart` first failed to compile (no adapter), then passed 10/10 over a fake `plugins.flutter.io/image_picker` channel:
    - every platform state maps to a port result: `cancelled`, `*_access_denied`/`*_restricted` → `permissionDenied`, `no_available_camera` and a missing plugin → `unavailable`, other codes → `failed`. The pickers report no "limited" or "revoked" state; those outcomes are not produced;
    - the picker's temporary copy is deleted for every result, and copies of a pick the OS interrupted (Android lost data) are deleted before the next pick and never imported;
    - the 15 MiB cap is checked before reading (exactly 15 MiB accepted); the media type comes from the leading bytes (JPEG, PNG, WebP, HEIC/HEIF) and anything else is `failed`; no metadata, resize or re-encode is requested.

    `ImagePickerSource.gallery()`/`.camera()` are wired in `AppDependencies.production()`; the inbox gains "Take a photo of a slip" (`capture_test.dart` +2). Release APK merged manifest: no `INTERNET`, `CAMERA`, `READ_MEDIA_*` or other new permission; the app declares no `CAMERA`, so Android hands capture to the camera app. iOS `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` added (English; the project has no `InfoPlist.strings` localisation). Full host suite: 1675/1675. `flutter analyze` is clean, and `dart format` changed 0 hand-written files. **Remaining for devices:** picker, camera, permission denial and revocation on emulators (T011), lost-data cleanup after process death, HEIC from the iOS picker. Details: `validation/packages.md`.

- [x] T029 (Was blocked on D-04; approved 2026-10-22.) Adopt approved delivery and import adapters to enable cross-device recovery.
  - Files: `apps/mobile/pubspec.yaml`, `apps/mobile/lib/features/recovery/adapters/`, `apps/mobile/test/data/delivery_adapter_test.dart`.
  - Depends: T023 and user approval. Trace: FR-015, FR-016, FR-021; ACC-05, ACC-11, ACC-13.
  - Verify / done:
    - Save/share hands over only verified containers or in-memory CSV.
    - Any temporary plaintext lives in `outbox/tmp/` and is deleted after return.
    - Import copies into `staging/` before validation.
    - The no-`INTERNET` manifest is preserved.

    Cross-device restore emulator run is deferred.
  - Evidence (2026-10-22): **host only**. `share_plus 13.3.1` and `file_selector 1.1.0` installed under user decision 3 of 2026-10-22. The "T023" dependency has no recorded gate run; the user decision and the host runs below stand in for it. Test-first: `test/data/delivery_adapter_test.dart` first failed to compile (no adapters), then passed 13/13 over fake `dev.fluttercommunity.plus/share` and `plugins.flutter.io/file_selector` channels:
    - save/share hands over only a verified container (the backup screen reads the outbox entry) or in-memory CSV (unchanged `ReportService`, after the acknowledgement); refused names write nothing;
    - the hand-off file lives in `outbox/tmp/<name>` and is deleted on return for every outcome, with the copy share_plus makes in `<cache>/share_plus/` on Android; a termination mid-hand-off is covered by the existing launch sweep;
    - import streams the chosen file into `staging/` before validation and deletes the picker's copy after reading or cancelling; staging now enforces `maxBackupContainerBytes` (1 GiB) while copying and cancels the source (a stream size cap requested with this task; staging had none);
    - cross-device restore on the host: a backup shared from one install is imported on another install, staged from the stream and restored with equal tables except identity, leaving no temporary file.

    Wired in `AppDependencies.production()`; `compose` now gives reports and backups the same delivery port. The restore screen offers "Import a backup file" (passphrase first, then the file); the same-install warning became "keep a copy elsewhere" (`recovery_test.dart` +2, `reports_test.dart` +1). Release APK merged manifest: no `INTERNET` or other new permission; share_plus adds a non-exported FileProvider and receiver; file_selector adds nothing. `release_scope_test.dart` allows the three packages and, by exact dependents, the transitive `http` and `url_launcher_*` names (+2 tests). Full host suite: 1675/1675. **Remaining for devices:** share sheet and document picker on emulators, whether share targets read the file before it is deleted, force-stop during import, cross-device restore between two emulators (T018, T024). Details: `validation/packages.md`.

- [ ] T030 **Blocked (D-09)** — Adopt an approved PDF renderer with verified Thai output.
  - Files: `apps/mobile/pubspec.yaml`, `apps/mobile/lib/features/reports/adapters/pdf_renderer.dart`, `apps/mobile/test/data/pdf_renderer_test.dart`.
  - Depends: T021 and user approval. Trace: FR-021; ACC-11.
  - Verify / done: PDF carries the same meta statements as CSV. Thai shaping is reviewed by a native reader. Generation is in memory only, through the delivery port.

- [ ] T031 Publish the evidence-backed handoff and outstanding gates.
  - Files: `specs/005-capture-recovery/validation/README.md`.
  - Depends: T023 (host), and records the state of T011, T018, T022 and T024–T030. Trace: FR-001–FR-027; ACC-01–ACC-16.
  - Verify / done: link evidence per ACC ID, list deferred and blocked tasks with reasons, list open decisions D-01–D-12 and state the same-install backup limitation. If any required host check fails, record an incomplete handoff and leave this task unchecked. No production, distribution or security-review claim.
  - Status (2026-10-18): **incomplete handoff recorded** in [validation/README.md](validation/README.md) (T023 host gate, T011, T018, T024–T030 and ACC-13 to ACC-16 open). Left unchecked.

## Story delivery and coverage

| Story | Domain / data tasks | UI and verification | Observable result |
|---|---|---|---|
| US1 (P1) | T005, T006, T008, T009 | T010, T011 (deferred) | Slip candidates reviewed, corrected and posted once; nothing posts unconfirmed. |
| US2 (P1) | T007, T008 | T010, T011 (deferred) | Exact reimports reopen existing items; probable duplicates are flagged, never merged. |
| US3 (P1) | T012, T013 | T017, T018 (deferred) | Verified passphrase-encrypted backup; termination-safe. |
| US4 (P1) | T014, T015, T016 | T017, T018 (deferred) | Validated, confirmed, resumable replace-only restore under a fresh key. |
| US5 (P2) | T019, T020, T022 | T021 | Local reports; plaintext CSV only by warned explicit action. |
| US6 (P3) | — | T028, T029 (host); T027, T030 (blocked) | Pick, camera, share and import adopted (host); OCR, share intake, discovery and PDF after approval. |

| Acceptance | Primary implementation | Final evidence |
|---|---|---|
| ACC-01 | T003, T005, T009 | T009, T011, T023 |
| ACC-02 | T005, T006, T009 | T006, T010, T023 |
| ACC-03 | T002, T007, T008 | T007, T008, T023 |
| ACC-04 | T004, T009, T010 | T010, T011, T028 |
| ACC-05 | T001, T012, T013 | T013, T018, T023 |
| ACC-06 | T013 | T013, T018 |
| ACC-07 | T012, T014 | T014, T018 |
| ACC-08 | T015 | T015, T018 |
| ACC-09 | T003, T015, T022 | T015, T018 |
| ACC-10 | T019, T021, T022 | T021, T022 |
| ACC-11 | T020, T021, T029, T030 | T021, T023 |
| ACC-12 | T008, T016 | T016, T018 |
| ACC-13 | T004, T016 | T024 (deferred) |
| ACC-14 | T010, T017, T021 | T025 (deferred) |
| ACC-15 | T010, T017 | T026 (deferred) |
| ACC-16 | T027 | T027 (blocked) |

## Task-generation validation

Generation checks document structure only:

- 31 unique sequential IDs;
- acyclic `Depends` lines;
- every FR-001–FR-027 and ACC-01–ACC-16 traced;
- Files, Depends, Trace and Verify/done present on every task;
- no checked task.

No Flutter command, build or test was run to produce this document, and no dependency was added.
