# Implementation plan: Personal money ledger

**Date:** 2026-10-04 | **Finalized:** 2026-10-06 | **Feature:** 002-core-ledger | **Branch:** no new branch created

**Input:** [specification](spec.md), [PRD](../PRD.md), [constitution](../../.specify/memory/constitution.md).
**Status:** Technical planning complete subject to implementation feasibility gates. No Flutter implementation or runtime acceptance claimed. Prepared from the repository's Spec Kit structure; no Spec Kit command execution is implied.

## Summary

Build a private Flutter ledger for manually managed personal accounts and investments. Users record income, expenses and transfers, reconcile dated balances, and choose which amounts to include. Transfers and DCA purchases retain one financial effect; historical corrections preserve an audit trail and expose uncertainty.

The first increment runs entirely on-device without a login or network dependency. It supplies the reliable balances and history needed by later Nisab/Hawl work. It does not decide an asset's religious eligibility, verify tickers, or calculate an obligation. Synthetic data is required for distributed prototypes until the PRD's recovery and release gates are satisfied.

## Technical context

| Concern | Decision |
|---|---|
| Language / SDK | Flutter and Dart; exact stable SDK versions pinned after Phase 1 toolchain verification. Neither executable was available during planning. |
| Platforms | iOS and Android; candidate minimums iOS 15 / Android API 24, subject to the complete pinned dependency matrix. No web target. **Update 2026-10-22:** the iOS minimum moved to iOS 16 (product-owner decision for the 005 OCR spike; ONNX Runtime needs iOS 16), so the iOS 15 gate is moot ([validation/toolchain.md](validation/toolchain.md)). |
| UI | Material widgets, feature view models using SDK `ChangeNotifier`, `ListenableBuilder`, `Navigator`, explicit constructor injection. Thai/English ARB localization. |
| Storage | Drift, native background DB owner, SQLite3MultipleCiphers build hook, random per-dataset key held by platform-protected secure storage. Provisional until device proof. |
| Financial domain | Pure Dart value objects and deterministic validation/replay; integer minor units, rational FX and checked arithmetic. See [data-model.md](data-model.md). |
| Backend | None for this feature. Supabase public-reference integration is deferred. Financial records never use the retained server APIs. |
| Tests | Pure unit tests, real encrypted repository tests, widget tests, device integration plus native lifecycle/backup checks. |
| Scale | One local personal dataset; reference performance fixture: 50 accounts and 10,000 operations with revisions. No company tenant model. |
| Performance acceptance | Spec criterion 6: dashboard usable within 2 s for 10,000 entries; recalculation within 3 s or responsive UI with visible progress. Additional engineering targets: warm overview p95 below 300 ms and ordinary commit p95 below 500 ms. Protocol and reference devices are fixed in [acceptance.md](checklists/acceptance.md). |

Dependency source details, precise supported APIs and alternatives are in [research.md](research.md). Dependency resolution is a distinct change; this plan installs nothing.

## Constitution check

Rechecked against the design, not runtime behavior. No planned constitution exception.

| Principle | Design evidence | Remaining acceptance |
|---|---|---|
| Personal wealth boundary | Current PRD asset scope; user choices carry no religious certification. | Review actual UI wording and excluded categories. |
| On-device privacy | Encrypted DB, device key, no financial endpoints or uploads. | Release binary, network, backup and lifecycle evidence. |
| Explainable and accurate ledger | Atomic paired transfers, receipts, immutable revisions, coverage and explicit incomplete states. | Replay/property and real DB failure tests. |
| Policy approval boundary | No Nisab/Hawl/Zakat result surface here. | Later qualified policy approval remains mandatory. |
| Mobile accessibility | Thai/English, screen readers, scaling and offline error recovery. | Device and user walkthroughs. |
| Evidence-led delivery | All prototype/runtime gaps remain explicit. | Phase acceptance reports; no claim from documents alone. |

## Project structure

Planned source layout; these directories are not created by this planning step:

```text
apps/mobile/
  lib/
    app/                     # bootstrap, routes, lifecycle and dependency wiring
    l10n/                    # Thai/English ARB and generated localization
    core/money/              # checked amounts, currency scale, rational FX
    core/time/               # effective-date precision and audit clock
    features/ledger/
      domain/                # immutable models, validation and replay
      application/           # commands, correction preview, query composition
      data/                  # Drift tables, migrations, repository, projections
      presentation/          # views and view models
    platform/                # key storage, private paths, privacy and deletion
  test/{domain,data,presentation}/
  integration_test/
  android/
  ios/
specs/002-core-ledger/
  spec.md
  plan.md
  research.md
  data-model.md
  contracts/ledger.md
  quickstart.md
  checklists/requirements.md
```

Keep `apps/mobile` independent of the legacy npm scripts and application directories. Do not migrate or delete legacy code as part of creating it. [tasks.md](tasks.md) translates this plan into 40 pending implementation tasks.

## Application and persistence design

Views render immutable, revision-stamped results. View models manage input and loading states; `LedgerService` validates commands and delegates one transaction to `LedgerRepository`. Infrastructure provides keys, files, clock and random IDs through explicit interfaces. [Contracts](contracts/ledger.md) define failure results and mutation semantics.

Use one database owner to serialize ledger writes. In a transaction, look up the command receipt first: an identical retry returns it even after the dataset revision advances; reusing an ID with another payload is an error. For a new command, validate the expected dataset revision and constraints, append revisions, write every paired leg and fee, invalidate dependent projections, persist the receipt, and increment the revision.

Rebuild affected views from dated operations, valuation anchors and coverage. Never publish a projection computed for an obsolete revision. While rebuilding, show pending state instead of presenting stale data as current. Keep the prior committed view readable with its revision explicitly marked pending. Historical views use effective dates, not insertion order.

Absolute observations are targets, not additional money. Corrections change the adjustment needed to reach a target or flag coverage for review. Partial sales and DCA moves preserve both sides; fees are independent cash-flow effects inside the same operation. Do not infer investment gains as salary or count a transfer as spending.

Portfolio totals and underlying holdings share a dated aggregation group with exactly one active representation. Switching requires reconciliation; inconsistent or missing coverage blocks the relevant aggregate. Undecided inclusion, missing FX, stale specified amounts and chronology uncertainty remain distinct explanations. See the data model for negative-balance checks and date-only ordering.

## Key, file and lifecycle design

1. Bootstrap checks the dataset marker, private DB files and secure key state before exposing any financial view. Generate a cryptographically secure 32-byte random key for a genuinely new dataset; never derive it from a device identifier or hard-code it. Encode it safely for the cipher API without logging SQL or keys.
2. Existing DB plus absent, inaccessible or invalid key enters a recoverable unavailable state. Do not create a new DB over it. Distinguish temporarily locked platform storage from actual absence.
3. Key without DB may be a partial deletion, reinstall or failed initialization. Handle through an explicit recovery/reset choice; do not silently reuse an orphaned key. Initialization markers and creation must be retry-safe.

The non-financial bootstrap marker precedes key/DB creation and lives outside the encrypted DB; [recovery contracts](contracts/ledger.md) bind unavailable-state reset to its dataset/generation identity. A missing or inconsistent identity blocks destructive reset. Valid-key database corruption and storage I/O failures also enter unavailable state, never a replacement empty ledger. Phase 1 must inject both failures and verify this behavior.

4. Before schema access, verify the loaded cipher in a release-active guard and apply the key. Failure is terminal for that open attempt. Plaintext SQLite is never a fallback.
5. Store files in private application-support storage. Configure iOS backup exclusion and Android cloud/device-transfer exclusions for the directory, DB, WAL/SHM, temporary files and key storage. Private location alone does not exclude backups.
6. Backgrounding obscures financial content immediately, stops new submissions, safely settles or rolls back an active transaction, closes the DB and clears view/key references. Foreground return checks key availability and reloads committed data. This is not a promise of Dart heap zeroization or an OS-authentication prompt.
7. Dataset deletion uses explicit in-app confirmation. Set a non-financial deletion-pending marker, quiesce the database, remove DB/sidecars/temp files and key, verify absence, then clear the marker. Interrupted deletion resumes before normal opening. A surviving marker cannot cause deletion of a different dataset generation. Do not claim forensic secure erasure of flash storage.

Do not add analytics or remote crash collection. Diagnostics allowlist non-financial codes only. Platform error strings and database exceptions must be sanitized before display or logging. In-app drafts remain encrypted; OS state restoration must not serialize financial form fields to unprotected storage.

## Delivery phases

### Phase 0 — Discovery and design (documented)

- **What:** Capture repository constraints, upstream dependency direction, value model, correction rules and application contracts.
- **Documentation:** This plan, [research](research.md), [data model](data-model.md), [contracts](contracts/ledger.md).
- **Verification:** Links and FR traceability checked; independent review reconciles material gaps. No dependency/runtime proof implied.
- **Avoid:** Treating the retained web stack as the target or treating a package README as successful device validation.

### Phase 1 — Toolchain and encrypted storage spike (hard gate)

- **What:** Record Flutter/Dart/package versions and compatible OS minimums. Create the mobile shell once dependency-change requirements are satisfied. Implement a minimal key/open/close/delete experiment using only synthetic records. Capture iOS backup-exclusion API evidence before native implementation.
- **Documentation:** Research API table; upstream native database/encryption, secure-storage and platform backup instructions. Record resolved versions and license audit alongside evidence.
- **Verification:** Android and iOS release builds open with the right key and reject absent/wrong keys. A plaintext client cannot read schema or recognizable synthetic records. Inspect DB/WAL/temp files, device backup/transfer/restore, reinstall/orphan-key states, locked-key behavior, interruption during initialization and deletion. Check release-active cipher guard, not only debug assertions. Test minimum-supported and a current OS, with at least one physical device on each platform.
- **Avoid:** Autoreset on decryption failure, debug-only security checks, logging the key, persisting financial values in preferences, silently switching engine, or claiming simulator backup tests prove physical-device behavior.
- **Exit:** Stop the downstream build if encryption/key/backup safety cannot be demonstrated; document an alternative design before proceeding. No live financial data in the spike.
- **Prototype device policy (user decision, 2026-10-17):** For this synthetic-data prototype, Android emulator and iOS simulator runs replace the physical-device requirement in this plan, the tasks and the acceptance matrix. Such evidence is labelled **emulator-substituted** and never described as physical-device proof. Use the lowest available emulator/simulator OS as the minimum-OS run, and run Android release builds on the emulator where a task calls for release builds. Residual risks the substitution cannot cover: hardware-backed Keystore/Keychain locked-key states and data-protection classes, real cloud backup and device-to-device transfer/restore, vendor OS behaviour, iOS profile/release and OS-level kill, iOS 15, screen-reader use on real hardware, and baseline-device performance. A physical-device run on each platform covering those risks remains mandatory before any distributable or public build. The policy does not replace human gates (accessibility testers, native Thai review, usability participants).

### Phase 2 — Deterministic ledger domain

- **What:** Implement money/date models, commands, selection/ownership rules, aggregation, observation coverage and replay as pure functions. Add focused tests alongside each behavior.
- **Documentation:** [Data model](data-model.md), FR-003–017, [contracts](contracts/ledger.md).
- **Verification:** Table-driven/property tests for conservation, deterministic replay and idempotency; boundary precision and overflow; FX rounding; date-only ambiguity; target observations before/after revisions; no known negative balances. Include the example 169,000 + 300,000 = 469,000 THB as bookkeeping, without a Nisab conclusion.
- **Avoid:** Binary floating point, unit price or religious-eligibility inference, fabricated timestamps, coercing unresolved values to zero, duplicated opening balances.

### Phase 3 — Repository, migration and queries

- **What:** Implement encrypted tables, revision constraints, durable command receipts, filtered history and revision-safe projections. Use a separate fresh dataset per test.
- **Documentation:** Data-model transaction and coverage sections; Drift transaction/migration docs must be checked at implementation time for the pinned version.
- **Verification:** Actual encrypted DB tests for crash/rollback between transfer legs, duplicate retry after commit, payload conflicts, concurrent revisions, migration failure and restart. Test migrations against supported prior schemas before shipping an update; no prior-schema upgrade is claimed for the initial database. Confirm data survives force-stop/relaunch offline.
- **Avoid:** Separate commits per transfer leg, lost corrections, mixing pending projections with current revision totals, destructive schema fallback.

### Phase 4 — User workflows

- **What:** Build local profile, accounts, overview, quick entry, templates, history, transfer/DCA, observations, selection review and correction preview. Keep errors actionable and history accessible after archival.
- **Documentation:** Spec stories and contracts; Flutter architecture and localization references in research.
- **Verification:** Widget tests for validation and incomplete states; Thai/English devices, screen readers and large text; draft resume, date input, selected subtotal vs wealth totals. Walk through bonus, DCA, fees, partial sale, correction and unresolved transfer journeys.
- **Avoid:** Making policy claims, hiding uncertainty, triggering bank linking/ticker verification, restarting a Hawl, or removing archived balances from totals.

### Phase 5 — Acceptance and prototype handoff

- **What:** Run the full feature acceptance matrix and record exact device/build evidence, performance measurements and remaining product gates.
- **Documentation:** [Quickstart](quickstart.md) defines the future execution sequence. Store dated results under a later `validation/` directory, with no personal financial data.
- **Verification:** Analyzer/tests; release/profile device journeys in airplane mode; network inspection; interrupted writes/deletion; encryption and backup checks after final packaging; performance fixture and every measurable spec success criterion. Usability results require observed sessions, not developer assertions.
- **Avoid:** Declaring production readiness from passing unit tests. Backup/restore, Nisab/Hawl, approved policy, OCR and the remaining PRD scope stay separate production requirements.

## Requirement-to-verification map

| Requirements | Acceptance coverage |
|---|---|
| FR-001–002 | Local bootstrap, supported account types, Thai/English, no authentication or ticker validation. |
| FR-003 | Ownership conversion once, foreign-currency precision, dated/source evidence and overflow boundaries. |
| FR-004–005 | Selection history, full/specified/excluded/undecided, known subtotal plus incomplete reasons. |
| FR-006 | Portfolio/holdings single-count group; dated switch, mismatch and correction tests. |
| FR-007–009 | Distinct operation types, drafts/templates, filters, pagination and correctly classified cash flows. |
| FR-010–013 | Same/cross-currency transfer conservation, explicit FX, fee, sale and untracked-account resolution tests. |
| FR-014–015 | Coverage-based valuation anchors; corrections and stale specified selection even after balance returns to its prior value. |
| FR-016–017 | Date precision, future drafts, timezone conventions, deterministic correction preview and audited replay. |
| FR-018 | Device encryption, offline relaunch, retry/crash atomicity, no financial uploads. |
| FR-019 | Archive balance/history preservation and interrupted confirmed deletion. |
| FR-020 | Localization, accessibility, protected snapshots and privacy checks. |
| FR-021 | UI/domain tests contain no obligation result or automated policy determination. |

## Complexity and open gates

No constitution violations are proposed. Coverage and revisions add necessary domain complexity: a mutable balance alone cannot explain backdated corrections. Start with direct constructors and SDK state tools; defer abstractions until a second real use case requires them.

Exact dependency pins and native backup exclusion implementation remain Phase 1 decisions. Device availability and measured performance remain unverified; the acceptance protocol defines the baseline and substitution rule. The storage direction is selected but unproved. Task generation follows this plan and the [acceptance checklist](checklists/acceptance.md); implementation follows its hard gates. No market demand, scholar approval or production release readiness is established here.
