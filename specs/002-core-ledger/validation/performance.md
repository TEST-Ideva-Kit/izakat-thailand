# T038 / ACC-14 performance: EARLY PROBE — not baseline-device evidence

**Recorded:** 2026-10-11
**Status:** Early engineering probe only. ACC-14 and T038 require release builds on the declared baseline devices (Pixel 6a / Android 14 and iPhone 11 / iOS 17) or a predeclared comparable-or-slower substitute. Neither baseline device was available, and no substitute was declared. **Nothing here closes ACC-14 or T038, and nothing here claims they pass.** The `tasks.md` checkbox was not changed. Synthetic data only; nothing was committed.

## What was measured

- **Fixture** (`apps/mobile/test/fixtures/performance_seed.dart`, the path T038 lists): deterministic seed `20261011`.
  - 50 accounts: 40 THB and 10 USD; cash, bank, e-wallet and investment types.
  - 10,000 logical operations, giving 10,922 revisions and 13,980 movements.
  - 3,135 transfers, of which 802 are cross-currency with implied FX on their dates; 677 carry fees.
  - 754 valuation observations, 922 corrections (127 of them voids). Openings are included.
  - Valid by construction: a full replay reports 0 review issues. The probe database file is 7.26 MB.
- **Harness:**
  - `apps/mobile/test/support/performance_probe.dart` bulk-loads the fixture into a real SQLite3MultipleCiphers file. It uses the production row mapping, with one receipt and one revision bump per command, as the schema triggers require.
  - It then times the operations below through the production repository, queries and `LedgerService`.
  - The same harness runs on the host (`apps/mobile/test/data/performance_probe_test.dart`) and on a device (`apps/mobile/integration_test/ledger_performance_test.dart`, the T038 path). Output is `PERF` lines with timings and counts only.
- **Operations timed:**
  - `coldOpen_openerAndSchema`: the production opener (background isolate, cipher guard, key, `PRAGMA quick_check`, `temp_store`), then the schema/migration and integrity checks. 10 runs.
  - `coldOpen_firstOverview`: the first overview after open — full read and decode of the ledger, replay and aggregation. `coldOpen_dashboardTotal` is the two together. This is a **proxy** for the ACC-14 dashboard criterion. It excludes process launch, Flutter engine start-up, the platform key-store read and widget build, so a real cold launch is longer.
  - `recalc_full_fromDisk`: a full recalculation as after a cold start — a fresh repository reads, decodes, replays and aggregates. `recalc_full_cachedSnapshot`: the same from the in-session decoded snapshot. `recalc_replayOnly`: the domain replay alone. 5 runs each after a warm-up.
  - `warm_overviewRead` (30 runs) and `commit_entry` (30 ordinary expense commits through `LedgerService.submit`): ACC-14's supplementary targets of p95 300 ms and 500 ms respectively.
  - `projection_rebuildAfterCommit` (5 runs): from submit until the overview runner has published the current, non-pending view.
  - `history_firstPage`, `history_secondPage` and `history_accountFilter`: 50-row pages, 30 runs each.
  - `correction_preview`: `previewCorrection` of a void of the earliest expense, which affects later history. 5 runs.

## Environment

- **Host:** macOS (Apple Silicon), Dart VM in JIT mode under `flutter test`. Another agent was running tests on the same machine, so timings are noisy.
- **Device:** Android emulator `Pixel_Fold` AVD (`sdk_gphone64_arm64`, Android 16 / API 36, build `BE2A.250530.026.D1`). Headless (`-no-window -gpu swiftshader_indirect`), **profile** build (AOT, asserts off) run through `flutter drive`.
- The emulator runs on the Apple Silicon host and is **not** comparable to, or slower than, a Pixel 6a. Its numbers say nothing about the baseline device.
- No release build, no thermal or battery control, no iOS.

## Results (milliseconds, p50 / p95)

| Measurement | Host before | Host after replay fix | Host after all fixes | Emulator (profile), after all fixes | ACC-14 threshold (baseline devices) |
| --- | --- | --- | --- | --- | --- |
| coldOpen_openerAndSchema | 187 / 189 | 192 / 209 | 225 / 348 | 223 / 228 | — |
| coldOpen_firstOverview | 443 / 757 | 379 / 659 | 417 / 689 | 501 / 542 | — |
| **coldOpen_dashboardTotal** (proxy) | 632 / 944 | 571 / 849 | 624 / 998 | 724 / 770 | each of 10 cold launches ≤ 2,000 (full app launch) |
| recalc_replayOnly | 149 / 161 | 51 / 57 | 67 / 115 | 48 / 52 | — |
| **recalc_full_fromDisk** | 597 / 616 (uncached path only existed then) | 410 / 415 | 384 / 658 | 545 / 550 | each of 5 ≤ 3,000, or progress ≤ 300 + navigation ≤ 300 + done ≤ 30,000 |
| recalc_full_cachedSnapshot | — | — | 192 / 235 | 109 / 118 | — |
| **warm_overviewRead** | 435 / **488** | 308 / **364** | 1 / 3 | 2 / 5 | supplementary: p95 < 300 |
| **commit_entry** | 626 / **720** | 357 / 387 | 144 / 197 | 128 / 156 | supplementary: p95 < 500 |
| projection_rebuildAfterCommit | 1,067 / 1,093 | 659 / 685 | 171 / 325 | 238 / 243 | (eventual current publication) |
| history_firstPage | 2.5 / 3.7 | 2.5 / 3.7 | 2.8 / 10 | 6.9 / 9.2 | — |
| history_secondPage | 2.8 / 3.7 | 2.8 / 4.1 | 3.4 / 13 | 7.2 / 9.1 | — |
| history_accountFilter | 9.2 / 11.3 | 9.2 / 9.9 | 9.7 / 42 | 14.1 / 15.6 | — |
| correction_preview | 957 / 990 | 450 / 506 | 194 / 242 | 252 / 327 | — |

Bulk load of the fixture (setup, not a product path): about 10.2–10.6 s on the host and 11.6 s on the emulator.

"Before" was measured on the host only. The emulator was not run before the optimizations.

Reading the table: on the host, the starting code already fit the specification-level proxies (dashboard proxy under 1 s, full recalculation under 0.7 s). It missed both supplementary targets: warm overview p95 488 ms against 300, and commit p95 720 ms against 500. Rebuild after a commit took about 1.1 s and a correction preview about 1 s. The cost was in the code, not in the environment, so it was fixed (below).

## Changes made, and why

The known risk was that replay recomputes the full history on every call. Profiling the 10,000-operation fixture showed that most of the time went to two things:

1. Building sorted contributor lists inside replay, which was quadratic per account.
2. Re-reading and decoding the whole ledger for every submission, overview read and preview (about 300 ms per call on the host).

No public service API used by the presentation layer changed.

1. **Replay contributor lists (domain, internal)** — `lib/features/ledger/domain/replay.dart`.
   - Contributor tokens since the last anchor are now kept in an append-only list shared along the replay; each state sees its own prefix. Before, every date copied the whole growing set.
   - Each checkpoint builds its `KnownBalance` (with its sorted contributor list) only when it is queried.
   - `balanceAt` builds only the checkpoint it returns.
   - Revisions are also indexed by account once, instead of each account scanning all of history.
   - Results are identical. All 214 domain tests pass, including the seeded permutation, conservation and idempotency invariants and the same-day order oracle.
   - Replay went from 149 to about 50 ms (host).
2. **Decoded-snapshot cache (data, internal)** — `lib/features/ledger/data/ledger_repository.dart`.
   - The repository is the only writer, so it keeps the decoded ledger for the current revision. After each commit it advances that cache from the committed change set, in the same order a full load produces.
   - Every read still checks the stored ledger revision first.
   - The cache is dropped by any `exclusive()` call (which may write anything), on a fatal failure and on `quiesce()`, which runs on background/lock. That keeps the financial-cache clearing behaviour.
   - Work known not to write ledger tables uses the new `exclusiveLocal()`: drafts, settings, history reads and projection publication.
   - A test checks that, after mixed commits, the cached snapshot equals a fresh decode. The commits cover accounts, ownership evidence, selections, an archive and a correction.
3. **Overview memo (data, internal)** — `lib/features/ledger/data/ledger_queries.dart`. `LedgerQueries.overview` returns the last computed view for the same query when the ledger revision is unchanged. An overview depends only on the confirmed ledger at that revision and the query.

**Trade-off, recorded:** with the cache, a change made to the ledger tables *behind the repository's back* while the session is open is detected on the next full load, not on the next read. A full load happens after any `exclusive()` write, after a fatal failure, or on reopen, which also runs `quick_check` and every schema check. In production nothing else writes the database; the repository is the single owner.

- Two tests that tampered with raw SQL were changed to tamper through `repository.exclusive()`, which models an unknown write. A new test checks that raw tampering is still refused by a fresh load.

## Interpretation and limits

- These are not acceptance numbers. They come from fast Apple Silicon hardware (the host, and an emulator running on it) in JIT/profile mode, without release builds, real app cold launches, thermal control or iOS.
- A Pixel 6a is expected to be substantially slower than either. The full recalculation from disk (about 0.4–0.55 s here) and the cold first overview are the paths with the least headroom, because the cache does not help a cold start.
- The ACC-14 replay criterion ("each ≤ 3 s or progress ≤ 300 ms with navigation ≤ 300 ms") is unmeasured on any real device.
  - The projection runner computes on the UI isolate after the read. On a slow device, a long replay could stall frames.
  - Moving replay to a background isolate is a candidate if baseline-device runs show that.
- Not measured: real app launch to interactive dashboard, 10 force-stopped cold launches of an installed release build, navigation acknowledgement during replay, memory use.
- To close T038: declare the substitute device (if the baselines stay unavailable) **before** measuring, run `integration_test/ledger_performance_test.dart` and a release-build cold-launch procedure on it, and record raw timings with build, thermal and battery details.

## Commands

- Host: `flutter test test/data/performance_probe_test.dart` (from `apps/mobile`). It prints one `PERF {...}` line and takes about 1 minute, mostly the bulk load.
- Emulator: `flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/ledger_performance_test.dart -d emulator-5554`. It printed the `PERF` lines above and passed (`+2`, about 30 s after install).

## Regression checks after the optimizations

- `dart run build_runner build --delete-conflicting-outputs`: succeeds. `flutter analyze`: no issues.
- `flutter test` (host): 552 passed, 0 failed. This total includes the concurrent UI agent's presentation tests and the two probe tests; `test/domain` is 214/214, including the seeded invariant suites.
- Emulator, debug `flutter test integration_test`: all 60 tests in `dataset_deletion_test`, `encrypted_storage_test`, `ledger_fault_injection_test`, `ledger_performance_test` and `privacy_storage_test` passed.
- Emulator, profile `flutter drive`: `ledger_fault_injection_test` `+18` and `dataset_deletion_test` `+30` passed after the optimizations.
- The UI agent's in-progress `story_1_setup_test.dart` (T025) hung at its first test on the emulator.
  - It still hung with the snapshot cache and the overview memo temporarily disabled, so those are not the cause.
  - The remaining change (replay) is synchronous and covered by the full domain suite.
  - It was reported to the coordinator for the UI agent. That file was not modified.

## Review follow-ups (performance review approved)

- **Cache advance ordering:** the decoded-snapshot cache is now advanced inside the submission's own queued step, right after COMMIT. Before, it was advanced after the queue step finished, so an `exclusive()` write queued behind the commit could run first and then be hidden by the advanced cache.
  - Test: `transaction_test.dart` "a write queued behind a commit is never hidden by the advanced cache". It failed before the fix (the read returned the stale cached snapshot instead of refusing the tampered rows).
- **Overview memo eviction:** `LedgerQueries.overview` keeps memoized results of the current ledger revision only. `LedgerSession.close()` (background, lock, deletion) clears the memo through `clearCache()`, consistent with "financial view caches are dropped on background".
  - Test: `service_contract_test.dart` "the overview memo keeps only the current revision and is cleared when the session closes".
- **Reviewer probes ported into the suite:**
  - `test/data/snapshot_cache_test.dart` deep-compares the advanced cache with a fresh decode after each of 35+ commands. The comparison covers every encoded revision row, account, selection, ownership record, rate, group, aggregation revision, reporting rate, balance and issue. The commands span account create/update/archive, openings, FX transfer with supplied rate and fee, DCA, untracked transfer with resolution and reversal, reconciliation and its correction, entry correction and void, income, full sale, aggregation group and switches, and selections. The test also checks that rejected and stale commands don't advance the cache, and the overview memo.
  - `test/domain/replay_oracle_test.dart` checks that replay results do not depend on input or query order, and equal a fresh replay of the history truncated at each date. It runs over every invariant seed and a sample of the 10,000-operation fixture.
  - These replace the shallower coherence test previously in `service_contract_test.dart`.
