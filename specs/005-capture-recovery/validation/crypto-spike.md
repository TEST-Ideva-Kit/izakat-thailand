# T001 backup-crypto spike: evidence

**Recorded:** 2026-10-17
**Branch:** `005-backup-spike` (worktree `izakat-wt-005`, based on `d99af5c`)
**Scope:** host only, synthetic data only. No production code, package or `pubspec.yaml` change. Emulator and device runs are deferred under the 2026-10-17 decision (host tests required, device tests deferred).
**Conclusion:** **FEASIBLE** on the host. The selected D-05 design works as planned with the online backup API in both directions. One hazard must be handled by the T012 passphrase policy (see [Keying semantics](#keying-semantics)).

## Test under evidence

`apps/mobile/test/data/backup_crypto_spike_test.dart` (10 tests). It uses the real SQLite3MultipleCiphers host library (`.dart_tool/lib/libsqlite3mc.dylib`, fetched by the `sqlite3` 3.7.0 build hook with `source: sqlite3mc`) and real files in temporary directories.

**Fixture.** A 002 schema-v1 ledger created through `NativeEncryptedDatabaseOpener` and `LedgerDatabase` (test harness `TempDataset`, key `testKey()`), with 2 accounts and 120 income/expense entries. The account name holds `SYNTHETIC-T001-ACCOUNT-9c41` and every note holds `SYNTHETIC-T001-NOTE-5be2`. The file is 376,832 bytes (92 pages).

**Backup settings (D-05).** On a fresh connection to the new target file:

1. `PRAGMA cipher = 'chacha20'`
2. `PRAGMA kdf_iter = 600000`
3. `PRAGMA hexkey = '<hex of utf8(passphrase)>'`

Then `source.backup(target, nPage: -1)` copies the whole database. The source is the live file opened read-only with `cipher = 'chacha20'` and `hexkey` of the 32-byte device key at the default KDF count.

## Commands and results

Run from `apps/mobile` with `PATH` including the vendored Flutter SDK (`.tooling/flutter/bin`, Flutter 3.47.7).

| # | Command | Result |
| --- | --- | --- |
| 1 | `flutter pub get`, `flutter gen-l10n` | OK. No generated-file changes. |
| 2 | `flutter test test/data/backup_crypto_spike_test.dart` | `+10: All tests passed!` (3 runs) |
| 3 | `flutter analyze` | `No issues found!` |
| 4 | `dart format --output=none --set-exit-if-changed test/data/backup_crypto_spike_test.dart` | 0 changed |
| 5 | `flutter test` (full suite) | 833 passed, 1 failed. The failure is `crash_recovery_test.dart: journal files left by a kill are rolled back, not trusted`: its precondition did not hold (no `ledger.db-journal` was left by the kill). In isolation it failed once and then passed (`+18: All tests passed!`). This kill-timing test is pre-existing, and T001 changes no production code, so the failure is unrelated. |

Library versions reported at run time: `sqlite3mc_version()` = `SQLite3 Multiple Ciphers 2.5.0`, SQLite `3.53.4`.

Host: Apple M1 Pro (10 cores), macOS 27.0.1, Dart VM (JIT) under `flutter test`.

## T001 checks

| Verify/done criterion (tasks.md T001) | Test | Result |
| --- | --- | --- |
| The live `chacha20` file (`hexkey`, default KDF) copies via `Database.backup` into a new file configured `cipher=chacha20`, `kdf_iter=600000`, `hexkey(utf8(passphrase))` | `forward backup: live chacha20 file -> passphrase-keyed file` | Pass. `PRAGMA kdf_iter` reads back `600000` on the target before the copy. |
| The new file opens with the right passphrase | same | Pass. `application_id = 0x495a4b31`, `integrity_check = ok`, and all 22 `ledgerTables` are row-for-row equal to the source. |
| It fails with the wrong passphrase | `backup fails with a wrong passphrase or the default kdf_iter` | Pass: a one-character change fails. The live device key also fails. |
| It fails with the right passphrase at the default `kdf_iter`, which proves the parameter is applied | same | Pass. It fails with `kdf_iter` unset, with an explicit `64007` (chacha20 default) and with `599999`. A fresh connection reports `kdf_iter = 64007`, so the setting is per connection and not process-global. |
| First 16 bytes are not `SQLite format 3\0`; a byte search finds no marker | `backup bytes: no SQLite magic, no marker; layout recorded` | Pass for the backup and the live file, for both markers and the `SYNTHETIC-T001` prefix. Positive control (`live dataset contains the synthetic markers`): the decrypted dataset contains both markers, and the same byte search finds them in an unkeyed plaintext SQLite file. |
| A flipped payload byte fails `integrity_check` or open | `a flipped byte fails open or integrity_check` | Pass. A single-bit flip fails at each of 5 positions: salt (byte 3), page-1 payload, page-2 payload, last-page payload, last-page tag. The untouched control still opens. |
| Reverse backup into a fresh file under a new random `hexkey` opens through `NativeEncryptedDatabaseOpener(openExisting)` with identical contents | `reverse backup into a fresh random hexkey opens via the production opener with identical contents` | Pass. The payload is opened read-only with the passphrase. The target is a new file with `cipher=chacha20` and `hexkey` of 32 bytes from `Random.secure()` at the default KDF (the same settings as the production `createNew`). After `payload.backup(target)`, the production opener with `openExisting` succeeds (cipher guard, key, `application_id`, `quick_check`, `temp_store`). `LedgerDatabase.verifyOpen()` returns `ready`, and every ledger table equals the original. Neither the passphrase nor the old device key opens the restored file. |

### Page size and reserved bytes

From `T001 LAYOUT` in the test output:

```
{"pageSize":4096,"reservedBytes":32,"backupBytes":376832,"liveBytes":376832,"header16to23":"1000010120402020"}
```

- Both files use page size 4096 with 32 reserved bytes per page (16-byte nonce plus 16-byte Poly1305 tag). Header bytes 16–23 are stored in plaintext and are identical in both files, so the backup API's compatibility guard (`backup is not supported with incompatible source and target databases`) is not triggered in either direction.
- Bytes 0–15 are the per-file random KDF salt and differ between the live and backup files.
- The container header's `page_size = 4096` (data-model) matches.

### KDF timing (host)

From `T001 TIMING`. Each value is one open: `sqlite3.open`, cipher, `kdf_iter`, `hexkey`, then the first read of `sqlite_master`. That first read runs PBKDF2-HMAC-SHA256.

| Run | `kdf_iter = 600000` backup open, 5 samples (ms) | Median | Live open at the default 64007 (median) | Forward backup including target KDF |
| --- | --- | --- | --- | --- |
| 1 | 302.7, 307.5, 307.3, 303.3, 309.5 | 307 ms | 34 ms | 343 ms |
| 2 | 302.0, 304.9, 305.2, 302.2, 442.4 | 305 ms | 34 ms | 338 ms |
| 3 | 303.7, 404.4, 414.6, 410.2, 460.0 | 410 ms | 45 ms | 343 ms |

Run 3 ran under concurrent host load. The host is well inside the plan's ≤2 s target, which is set for the emulator. The emulator measurement is **deferred** (no emulator run in this task). Plan D-05 restore runs at least 2 KDFs (V4 open plus the re-keyed `restored.db` create), and the backup verify step runs another.

## Keying semantics

Documentation checked on 2026-10-17:

- [chacha20 cipher page](https://utelle.github.io/SQLite3MultipleCiphers/docs/ciphers/cipher_chacha20/): "The encryption key is derived from the passphrase using a random salt" with "the standardized PBKDF2 algorithm with an SHA256 hash function". The default `kdf_iter` is 64007 and `legacy` is 0. The salt is "stored in the first 16 bytes of the database file". The scheme has 32 reserved bytes per page (16-byte nonce plus 16-byte Poly1305 tag).
- [SQL pragmas page](https://utelle.github.io/SQLite3MultipleCiphers/docs/configuration/config_sql_pragmas/): `hexkey` is for binary keys. `kdf_iter` "must be set every time the database is opened" if a non-default value was used. Cipher configuration must be set before the key. Raw keys are given as `x'…'` or `'raw:…'`.
- Source at tag `v2.5.0`: `src/cipher_chacha20.c` `GenerateKeyChaCha20Cipher` and `src/codec_algos.c` `sqlite3mcExtractRawKey`. The key material is passed to `fastpbkdf2_hmac_sha256(password, salt[16], m_kdfIter)` **unless** `sqlite3mcExtractRawKey` returns bypass. Bypass applies only when the (hex-decoded) key bytes:
  - start with `raw:` (case-sensitive) and the remainder is 32 bytes (binary key), 48 bytes (binary key plus salt), 64 hex characters, or 96 hex characters; or
  - start with `x'`/`X'` and the total length is 67 (64 hex characters) or 99 (96 hex characters).

Empirical results (group `keying semantics`):

| Claim | Evidence | Result |
| --- | --- | --- |
| `PRAGMA hexkey` is a binary passphrase and runs the KDF. This includes the live 32-byte random device key (32 bytes cannot match either raw form). | A file created with a random 32-byte `hexkey` at the default count fails at `kdf_iter=1` and opens at `64007`. The same bytes as a raw key (`PRAGMA key="x'<hex>'"`) fail. | Pass |
| `hexkey(utf8(text))` is equivalent to `PRAGMA key='text'` | ASCII and Thai passphrases created via `hexkey` at 600000 open with `PRAGMA key='<text>'` at 600000 and fail without `kdf_iter` | Pass |
| A passphrase shaped like raw-key syntax **skips PBKDF2** | Files keyed with `raw:` + 32 chars, `raw:` + 48 chars, `raw:` + 64 hex, `x'` + 64 hex + `'` and `X'` + 64 hex + `'` at `kdf_iter=600000` all open at `kdf_iter=1`. An ordinary passphrase of the same length fails at `kdf_iter=1`. | Pass (hazard confirmed) |

**Consequence for T012 (passphrase policy).** The D-06 allowed set (printable ASCII) admits these shapes. Such a passphrase would get no key stretching at all. With `raw:` + 48 characters, the salt also comes from the passphrase. Before any keying, the policy must reject a canonical passphrase that starts with `raw:` or with `x'`/`X'`. Rejecting the whole prefix is simpler and stricter than matching the exact lengths. The hazard test in the spike pins this library behaviour, so a library update that changes it will be noticed. This is a policy addition for T012, not a blocker for D-05. Record it in the plan/data-model when T012 starts.

## Other findings for later tasks

- **`backup()` step size (T013/T016).** `sqlite3` 3.7.0's `Database.backup(to, nPage: 5)` waits 250 ms after every step (`lib/src/ffi/implementation.dart` `_backupDatabase`). At the default of 5 pages per step, that is about 80 KiB/s. A 10 MiB database would take about 128 s. The spike uses `nPage: -1` (one step). The service should use `-1`, or a large step with progress, to meet the ≤10 s target.
- **`PRAGMA kdf_iter` returns text** (`'600000'`), not an integer. Parse it before comparing.
- **Read-only source.** The backup copies from a source opened `OpenMode.readOnly` with the device key, as plan step 2 requires.
- **Tamper semantics.** A flip in the salt or in page 1 fails at the first read, as a wrong key does. A flip in a later page fails at `integrity_check`. This matches the plan: the container digest (V3) separates damage from a wrong password.

## Not measured (optional per T001)

- AEGIS/Argon2id timing and the ATTACH-and-copy and `VACUUM INTO` fallbacks (D-05 options a and b) were not exercised, because the primary backup-API path passed every check.
- Emulator timing is deferred under the 2026-10-17 decision.
