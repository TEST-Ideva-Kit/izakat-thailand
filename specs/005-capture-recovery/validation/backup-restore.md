# T013–T016 backup, restore and lifecycle: evidence

**Recorded:** 2026-10-18
**Branch:** `005-backup-spike` (worktree `izakat-wt-005`, based on `ee9397f`)
**Scope:** host only, synthetic data only. Real SQLite3MultipleCiphers 2.5.0 files through the host library, a fake key store, the production bootstrap, deletion, storage lifecycle and `LedgerService`. No Drift schema, table, migration, UI, ARB, `lib/features/zakat` or `pubspec.yaml` change. Emulator and device force-stop runs stay deferred (T018) under the 2026-10-17 decision.

## Files

| Task | Production | Tests |
|---|---|---|
| T013 | `lib/features/recovery/data/backup_writer.dart`, `lib/features/recovery/data/outbox_store.dart`, `lib/features/recovery/application/backup_service.dart` | `test/data/backup_service_test.dart` |
| T014 | `lib/features/recovery/data/restore_stager.dart` | `test/data/restore_validation_test.dart` |
| T015 | `lib/platform/dataset_bootstrap.dart` (marker format 2, `DatasetMaintenance`, journal resume), `lib/features/recovery/data/restore_swap.dart`, `lib/features/recovery/application/restore_service.dart` | `test/platform/restore_swap_test.dart`, `test/data/restore_roundtrip_test.dart` |
| T016 | `lib/platform/dataset_deletion.dart`, `lib/app/storage_lifecycle.dart` (`replaceDataset`), `lib/app/dependencies.dart` (production wiring of `RestoreSwap` as bootstrap maintenance) | `test/platform/deletion_subdirectories_test.dart` |
| shared | — | `test/support/recovery_harness.dart` |

## Commands and results

Run from `apps/mobile` with the vendored Flutter 3.47.7 on `PATH`.

| Command | Result |
|---|---|
| New suites before implementation | All five failed to load (missing `backup_service.dart`, `restore_stager.dart`, `restore_swap.dart`, …). |
| `flutter test test/data/backup_service_test.dart` | 13/13 passed |
| `flutter test test/data/restore_validation_test.dart` | 41/41 passed |
| `flutter test test/platform/restore_swap_test.dart` | 33/33 passed |
| `flutter test test/data/restore_roundtrip_test.dart` | 6/6 passed |
| `flutter test test/platform/deletion_subdirectories_test.dart` | 12/12 passed |
| Existing 002 platform suites (`dataset_bootstrap_test`, `dataset_deletion_test`, `dataset_deletion_io_test`) | 41/41, 41/41, 13/13, unchanged |
| `flutter test` (full host suite) | 1275/1275 passed (1170 before + 105) |
| `flutter analyze` | No issues found |
| `dart format --set-exit-if-changed lib test` | 0 changed |

Mutation checks, each restored afterwards. Each one made its suite fail:

- rolling back instead of forward after S3 (`restore_swap_test`);
- skipping the V3 digest (`restore_validation_test`);
- deletion ignoring the journal key alias (`deletion_subdirectories_test`);
- giving a container its final name before the backup completed (`backup_service_test`).

## Timing (host)

Apple M1 Pro, Dart VM (JIT) under `flutter test`. The 002 reference fixture has 10,000 operations (`buildPerformanceSeed`, bulk loaded) at `kdf_iter = 600000`.

| Measure | Result |
|---|---|
| Backup, end to end (snapshot, container, verification, rename) | 1.29–1.37 s. Stages: snapshot at 2 ms, container at about 0.6 s, verifying at about 0.75 s, done at 1.3 s. The container is 7,315,536 bytes. |
| Restore staging (copy, V1–V6) | 0.58–0.63 s |
| Restore, stage plus replace (preparation, swap, reopen) | 1.54–1.67 s |

All are well inside the plan target of 10 s, which is set for the emulator. The emulator measurement is deferred.

## T013 done criteria

| Criterion | Evidence (`backup_service_test.dart`) |
|---|---|
| Full synthetic fixture | `RecoveryHarness.seed` writes accounts (marker in a name), an opening, 24 entries (marker in notes), a category, a template, a draft and a setting through `LedgerService`. 004 planning rows are covered in `restore_planning_test` (see "Schema v2 integration"). **Not covered:** capture items and attachments. They need the 005 schema step (T003, now v3, then T008), which has not landed. The manifest counts only tables present in the payload. |
| Snapshot under the write gate; a concurrent write waits | The copy runs inside `LedgerRepository.exclusiveLocal`. A write submitted from outside during the snapshot is still pending 150 ms later. The manifest records the pre-write revision, and the write commits afterwards (revision + 1). |
| Manifest records the revision and counts | `ledger_revision` equals `currentRevision`. `schema_version`, `origin_dataset_id`, `app_version`, `created_at_utc` and `prototype` are checked. `record_counts` equals the live row counts of every count table present. |
| Renamed only after flush | `writeContainer` writes the header with a zero digest, then the payload, then the final header, then `flush`. The work file is then verified, and only after that renamed. A kill after `container` or `verify` lists nothing. A kill after `rename` lists one container that stages OK. |
| Post-write verification re-runs V1–V7 | `_verify` stages the exact work file through `RestoreStager` and requires its manifest to equal the one written. |
| `backup_history` holds outcome codes only | `BackupHistoryEntry` carries the data-model columns: kind, outcome code, container and schema versions, revision, instants and outbox name. Its `toString` and `BackupResult.toString` contain no marker, passphrase or path. A failure records only the code. **Deviation:** the `backup_history` table arrives with the schema step, so this task defines the `BackupHistoryLog` port. No persistent adapter is wired. |
| Retention at most 3; a 4th requires confirmation | The 4th backup without confirmation returns `retentionLimit` and writes nothing. With `replaceOldest` the oldest is removed only after the new container is verified. Three same-minute backups get distinct names, ordered oldest first. |
| No synthetic marker in the container | A byte scan of the container finds none of the markers. The payload does not start with the SQLite magic. |
| Termination after each step | Kills after `snapshot`, `payload`, `container`, `verify`, `rename` and `history` all pass the same checks: the live logical dump and SHA-256 are unchanged; no work file is listed; after relaunch the launch sweep leaves only verified containers and an empty `staging/`. |
| Default `kdf_iter` | The first test writes at 600,000 and reads it back from the header. Procedure-boundary tests use 100,000, the minimum the decoder accepts, to stay fast. |
| Progress and 10,000-operation timing | `BackupStage` reports `snapshot`, `container`, `verifying` and `done`. Timing is above. |
| Also | Backgrounding during a backup cancels it at the next step and removes its work files. A locked dataset gives `storageUnavailable`. An unwritable outbox gives `ioFailure`, and the live session stays open and accepts the next write. |

## T014 done criteria

| Criterion | Evidence (`restore_validation_test.dart`) |
|---|---|
| Wrong password | `wrongPassword` |
| Single-byte flips in header, digest and payload | `damaged`. Eight cases: `kdf_iter`, `payload_length`, reserved, digest, payload salt, page 1, middle and last byte. |
| Truncation at several offsets | `damaged` at 8, 40, 79, 80, 81, 4,176 and length − 1 bytes |
| Zero-length file, plain SQLite file, the 002 live DB file | `notABackup` |
| Container v2, unknown scheme, schema v99 | `incompatibleNewer`, `incompatibleFormat` and `incompatibleNewer`. A newer manifest format also gives `incompatibleNewer`. |
| Below the minimum schema | `incompatibleOlder` (stager minimum one above the current schema; was 2 before the v2 integration) |
| An older schema than the build | Staged, then migrated forward during preparation (T015) |
| Unknown 004 policy IDs | Restorable and reported in `unknownPolicyIds` for read-only display, per 004 D-09 ("005 may treat unknown policy IDs as compatible"). This supersedes the task line "`incompatibleNewer` until 004 defines otherwise", because 004 has now defined it. |
| Decrypted-content checks (V5) | Missing manifest, an extra `note` key, manifest schema ≠ `user_version`, counts ≠ payload, origin ≠ `dataset_meta` and a foreign `application_id` each give `damaged`. |
| Simulated write failure | ENOSPC at `copy`, `extract` or `validate` gives `storageFull`. Another errno at those steps, or an unreadable source stream, gives `ioFailure`. `SQLITE_FULL` also maps to `storageFull`. |
| After every case | The `tearDown` asserts that the live dataset dump and SHA-256 are unchanged and that `staging/` is empty. A staged payload contains no marker. |

## T015 done criteria

| Criterion | Evidence |
|---|---|
| Marker: format 1 reads as 2 | The 002 JSON decodes with no journal and re-encodes byte-identical. |
| Strict validation of `restore`/`cleanup` | 17 refusals (`restore_swap_test`): format 2 without a journal, format 1 with one, format 3, both journals, a journal while `initializing`, a traversal or uppercase restore ID, a new ID equal to the current one, generation 2, a foreign or mismatched new alias, an unknown phase, extra fields, a foreign or traversal retired alias, and a retired alias equal to the current one. |
| Preparation | A new 32-byte key is written under `(newId, 1)`. `restored.db` is built from the payload by the backup API under that key at the default KDF. In one transaction, the identity trigger is dropped and re-created from its stored SQL, `dataset_meta` gets the new ID and generation 1, and `backup_manifest` is dropped. The file is then opened through `NativeEncryptedDatabaseOpener(openExisting)` and `LedgerDatabase.verifyOpen` under the new identity. An older staged schema runs the existing migrations: a backup of the current schema restored with a test plan one version above it gets `upgrade_probe` and that version (since the v2 integration: a v2 backup under a test v3 plan). A real v1 backup restored into the v2 build is in "Schema v2 integration" below. |
| Fault injection: S0–S5 and inside each rename, including sidecars | A real restore reports 13 boundaries: `s0`, `prepare:key`, `prepare:copy`, `prepare:verify`, `s1`, `swapping`, `s2:-journal`, `s2:main`, `s3`, `s4`, `s5:key`, `s5:staging` and `s5:marker`. An empty `ledger.db-journal` is created after S1 so that the sidecar rename is exercised. The run is killed after each boundary and relaunched. A kill before `s3` gives exactly the old dataset (dump and hash); from `s3` on it gives exactly the restored one (tables equal except `dataset_meta`). Neither is ever empty or mixed. Only the marker's key remains, `staging/` is empty and the outbox is intact. |
| Every resume-table row reached | `prepared` (kills from `s0` to `s1`), `swapping` with only the live file plus `restored.db` (`swapping`, `s2:-journal`), `swapping` with `previous.db` plus `restored.db` (`s2:main`), `swapping` swapped (`s3`, verified with the new key, then rolled forward), and `cleanup` (`s4` to `s5:staging`). |
| Interrupted resume | For kills after `s1`, `s2:main`, `s3` and `s5:key`, the resume itself is killed after each of its steps, then relaunched; it still settles. |
| Inconsistent states | Six cases enter `unavailable/markerInvalid` with the marker text, the file listing and the key aliases untouched: `prepared` without the live file; `swapping` with only `previous.db`; all three files present; swapped but not opening with the new key; `cleanup` without the live file; and `cleanup` with `restored.db` still staged. A bootstrap with no maintenance never guesses. |
| Round trip | Tables equal the source except the documented `dataset_meta` identity; `backup_manifest` is gone. The revision equals the backed-up revision, and changes made after the backup are replaced. The ledger view reads back, only the new key remains (distinct from the old one), and neither the passphrase nor the old key opens the file. |
| Over an unavailable dataset | Without a reset confirmation the result is `resetConfirmationRequired`, and a confirmation for another identity gives `identityConflict`; neither changes anything. The matching confirmation completes the restore and opens the dataset. |
| Also | A preparation failure (payload damaged after staging) gives `damaged` and rolls back to exactly the old dataset. A confirmation for another staged restore gives `notConfirmed`. Paths are fixed inside the dataset directory, and an invalid restore ID throws. |

## T016 done criteria

| Criterion | Evidence (`deletion_subdirectories_test.dart`) |
|---|---|
| Deletion removes `capture_tmp/`, `outbox/`, `outbox/tmp/` and `staging/` recursively, plus the marker's `restore`/`cleanup` keys | Nested leftovers in every subdirectory, the key and the marker are removed (`complete`, directory empty). In pending-restore cases, the journal's key alias is removed too. |
| Interruption at each boundary resumes and verifies absence | Every destructive step of a reset with leftovers is interrupted in turn, then a fresh process resumes. The same holds for a deletion during a pending restore. Both loops cover more than 5 boundaries. |
| Deletion during a pending restore removes both identities' files and keys | Restores killed after `prepare:copy`, `s2:main`, `s3` and `s4`. Deletion leaves no marker, no files (including `previous.db*`/`restored.db`) and no key. The token binds the journal alias, so a token issued before a journal appeared is refused (`recoveryConflict`). |
| Every new path resolves inside `izakat_dataset/`, covered by the Android and iOS exclusions | `OutboxStore.path`/`tmpPath`, `RestoreStager.stagingRoot`, `IoDatasetFileSystem.transientDirectoryNames` and every `RestoreSwap.pathsFor` path are normalized and inside the dataset directory. The test also reads the platform files: `backup_rules.xml` excludes `izakat_dataset`, `data_extraction_rules.xml` excludes it twice (cloud and transfer), and `AppDelegate.swift` names the same directory. |
| Backgrounding during backup or restore cancels or resumes at a safe point | Restore backgrounded before S0 gives `cancelled`, with nothing journalled and one key. Backgrounding during preparation completes the swap, then locks; `foreground` opens the restored identity. Backup: see T013. |
| Launch sweep | It removes `capture_tmp/`, `staging/`, outbox work files and `outbox/tmp/`, and keeps verified containers. It runs once per process before the first normal open, only while no journal is pending. |
| Deletion text mentions exported files, shared copies and original photos | **Not done here.** The wording is ARB and UI, which are out of scope for this change. It is carried to T017. |

## Decisions

1. **Verify before rename.** The plan wrote "rename, then verify". The work file `outbox/<id>.izkbak.part` is verified first and renamed afterwards. A listed container is therefore always verified, and a backup interrupted at any point never leaves a file that looks complete.
2. **Marker format.** A marker without a journal is still written as format 1, and format 2 is written exactly when a `restore` or `cleanup` journal is present. A format-2 marker without a journal is refused as non-canonical. This keeps every 002 marker test unchanged and lets a build without restore support read the marker outside a pending restore. It amends the data-model line "the next write upgrades it".
3. **Journals stay in `deletionPending`.** This amends "both absent in `deletionPending`". Deletion needs the journal to know the second key alias. The deletion token binds that alias and rechecks it before every step.
4. **Step order.** The plan's S0–S5 are kept, with three refinements:
   - S0 is written *before* the new key and `restored.db` are created, so an interrupted preparation never leaves an orphan key.
   - Phase `swapping` is written after S1 (quiesce) and before the first rename.
   - A rollback rewrites phase `prepared` after moving the files back, so an interrupted rollback is still a resume-table row.
5. **Sidecars move with the live file.** The plan said to abort on a hot journal and reopen first. Instead, S2 moves every `ledger.db` sidecar (first) and the main file into `previous.db*` as one unit, and a rollback moves them back. This keeps the old dataset exactly as it was and needs no key, so it also works over an unavailable dataset. S3 refuses to run while any live or `restored.db` sidecar exists, so a stale journal can never meet the new file.
6. **No new unavailable reason.** Inconsistent journal facts report the existing `markerInvalid`, which means "needs assistance; nothing is touched". Transient key or IO failures report `keyLocked`, `keyStoreFailure` or `ioFailure`. The presentation layer switches exhaustively over the reasons and is out of scope here; T017 may add a distinct `restoreInterrupted` reason and text.
7. **Schema-dependent rows are deferred.** No Drift change is allowed in this task, so:
   - `backup_history` is a port (`BackupHistoryLog`) with no persistent adapter;
   - no `restore_provenance` row is written.

   The restored dataset differs from the source only in the `dataset_meta` identity; `created_at_utc` is kept. T003/T022 add the tables, their adapter and the provenance row.
8. **Unknown 004 policy IDs are restorable** and reported as `unknownPolicyIds` (004 D-09).
9. **Restore over an unavailable dataset** needs the 002 reset confirmation for the marker identity. It also needs a `ready` marker with a live `ledger.db`. With no marker, an invalid marker, a missing live file or a pending journal, the result is `datasetNotReplaceable`, and the 002 reset is the path forward. This build still has the same-install limitation: no import adapter exists.
10. **Identity rewrite.** `dataset_meta_identity` forbids identity updates. Preparation therefore drops the trigger and re-creates it from its stored `sqlite_master` SQL in the same transaction. The schema checks of the verifying open then confirm every trigger.
11. **Backup cancellation.** Backgrounding closes the session. The backup checks the session at each step boundary, so the snapshot itself is atomic under the write gate.
12. **Storage-full detection** uses errno 28 (ENOSPC), which is the same on Android, iOS, macOS and Linux, and `SQLITE_FULL`. It never reads message text.
13. **Production wiring.** `AppDependencies.production` now passes a `RestoreSwap` as the bootstrap's maintenance, so an interrupted restore resumes and transient files are swept on device. No backup or restore entry point is reachable from the UI until T017.

## Schema v2 integration (2026-10-18)

**Branch:** `002-core-ledger`, after merging the 005 backup work (`b044974`, `f7c9617`) onto the 004 planning schema v2 (`f56e909`). Host only, synthetic data only. No Drift schema, migration, UI, ARB or `pubspec.yaml` change.

**Diagnosis.** After the merge, about 45 tests failed with `Expected: <1> Actual: <2>` (count reported by the merge run, not re-measured here). They were not separate defects:

- `restore_validation_test`: the first test asserted `schemaVersion == 1` and failed before discarding its staged copy. Every later `tearDown` then failed `staging/ isEmpty` (about 40 follow-on failures). Two cases also hard-coded 2, which is now the current schema. "Below the minimum schema" (minimum 2) staged the v2 backup instead of refusing it. "An older schema than the build" (build 2) still passed but no longer tested an older schema.
- `backup_service_test` asserted `schema_version` 1 for both the manifest and the history entry.
- `restore_roundtrip_test` used a test-only "v2 plan" that now collides with the real v2. It was renumbered to current + 1, carrying the shipped steps, as 004 did in `migrations_test.dart`.

The production restore path already used `LedgerMigrationPlan.current` (stager, swap, verifying open). No code in `lib/features/recovery/**` or `lib/platform/**` assumed v1, and the identity rewrite touches only `dataset_meta_identity`. `planning_meta` carries no dataset identity, so nothing else needs rewriting.

**Production changes** (`lib/features/recovery/**` only):

- **`policy_ids`:** `BackupService` now reads the 004 policy IDs that saved assessments reference (`referencedPolicyIdsOf`, the query behind 004's `referencedPolicyIds()` port). It reads them inside the same write gate as the snapshot, so they describe exactly the snapshot, and sorts them. A session below the planning schema has no assessment table and gives `[]`. The constructor's `policyIds` parameter ("empty until 004") is removed.
- **`record_counts`:** the manifest keys now map to their tables (`manifestCountTables`): `assessments` counts `assessment_snapshots` (saved estimates), `payments` counts `zakat_payments` (one row per payment; its revisions are history). Before this, both keys were looked up as table names that do not exist, so they were never counted. A key whose table the payload lacks is still absent, so a v1 payload has neither key. The stager's V5 check uses the same function.

**Tests.**

| Suite | Change |
|---|---|
| `restore_validation_test` | Expects the current schema, derived from `LedgerMigrationPlan.current`. The minimum-schema and newer-build cases use current + 1. New: a payload claiming exactly current + 1 (manifest, `dataset_meta`, `user_version`) gives `incompatibleNewer`, next to the existing v99 case. |
| `backup_service_test` | Expects the current schema for the manifest and the history entry. `record_counts` is checked through `manifestCountTables`, whose keys must equal `BackupManifest.recordCountKeys`. `assessments` and `payments` are 0 in the ledger-only fixture. |
| `restore_roundtrip_test` | The probe plan is current + 1 with the shipped steps. The staged backup is at the current schema and is migrated to current + 1. |
| `restore_planning_test` (new, 4 tests) | **v2 with planning rows:** the FX-03 ledger, three benchmark prices, a saved snapshot and a payment are written through `PlanningRepository` (`PlanningHarness.attached` over the recovery harness's open session). The manifest has `policy_ids = [provisional-2026.1]`, `assessments` 1 and `payments` 1. A clone then records a later price, and the restore replaces it. After the restore: every table, planning included, equals the backup except the identity row. The snapshot tables are byte-identical (raw column values, blobs as bytes, in rowid order). `user_version` is 2. The trigger map (name to stored SQL) equals the source's exactly, so the identity rewrite re-created only `dataset_meta_identity` with its original SQL. All 32 planning triggers match `planningSchemaTriggers`. The planning revision equals the backed-up one. The saved estimate decodes to the same canonical fields and `reevaluateSnapshot` gives `Reproduced`. A new planning command commits at the next revision. A relaunch opens through the production opener and the v2 `beforeOpen`. On the closed file, `dataset_meta_identity`, `planning_meta_identity` and the sealed-child append-only triggers still abort. **v1 backup:** the real v1 fixture (`schema_v1_fixture.dart`, rows in every v1 table) is adopted into a v1-plan installation and backed up. The manifest has `schema_version` 1, `policy_ids []` and no 004 count keys. It is then restored over a v2 dataset. The preparation migrates it to v2: every v1 table equals the source, the planning tables exist with only `planning_meta` (revision 0), and the trigger set equals `schemaTriggersFor(2)` with every v1 trigger's SQL unchanged. A first planning command commits at revision 1. |

Test support: `RecoveryHarness.stager` passes the build's `knownPolicies` as known policy IDs, as the restore wiring (T017) should. `PlanningHarness.attached` runs planning commands over a dataset that another harness owns.

**Mutation checks,** each restored afterwards. Each made `restore_planning_test` fail:

- writing `policy_ids` as `[]`;
- also dropping `planning_meta_identity` during the identity rewrite.

**Commands** (from `apps/mobile`, vendored Flutter 3.47.7):

| Command | Result |
|---|---|
| The four recovery suites after the fix | 65/65 passed (`backup_service_test` 13, `restore_validation_test` 42, `restore_roundtrip_test` 6, `restore_planning_test` 4) |
| `flutter test` (full host suite) | **1385/1385 passed** (the 1380 existing tests + 5 new) |
| `flutter analyze` | No issues found |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | 0 changed |

## Final review fixes (2026-10-18)

Each fix has a test that failed first, except the stager wipe (see below). Full host suite after the fixes: **1645/1645 passed**, `flutter analyze` clean.

- **F7.** If removing the oldest backup fails after the new backup is verified and recorded, the result is still `verified` (with no `removedName`). Before the fix it was `ioFailure` with a second history row. Test: `backup_service_test.dart` ("a failure removing the oldest backup ...").
- **F8.** `BackupService.createBackup` now zero-fills the device key copy in a `finally` that covers the whole procedure, including failures before the snapshot. Test: `backup_service_test.dart` ("the device key copy is zero-filled ..."), using a capturing key store. `RestoreStager` now zero-fills the passphrase copy in a `finally` around `Isolate.run`, as `restore_swap.dart` does. No host seam makes `Isolate.run` throw, so that change has no dedicated test. The existing restore suites pass.
- **F9.** `RestoreFailed` now has a `beforeS0` flag, set when the marker read or the S0 marker write fails. The restore screen discards the staged copy only in that case. After S0 the journal owns staging, which may hold the previous dataset. Widget test: `recovery_test.dart` ("a replace that fails before S0 removes the staged copy ...").

## Not covered (open)

- Device and emulator force-stop at each backup and swap step, and emulator KDF timing (T018, deferred).
- ~~Capture items and attachments in the fixture, persistent `backup_history`, and the `restore_provenance` row.~~ Covered on 2026-10-18 by the schema v3 step: `test/data/restore_capture_test.dart`, 4/4. See [capture-persistence.md](capture-persistence.md#t013t015-carry-overs).
- The 004 payment and assessment report adapters (T022). Their backup half is done above: 004 tables are in the round trip and their policy IDs in the manifest.
- ~~Production restore wiring (T017) must pass the build's known policy IDs to `RestoreStager` (`knownPolicies` keys).~~ Done on 2026-10-18 in `AppDependencies.compose`, with a host test. See [presentation.md](presentation.md).
- ~~The deletion wording (T017).~~ Done on 2026-10-18. See [presentation.md](presentation.md).
