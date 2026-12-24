# AGENTS.md

This file provides guidance to AI coding agents working with code in this repository. `CLAUDE.md` imports it.

<!-- SPECKIT START -->
Read `specs/PRD.md` for product requirements and `specs/README.md` for the accepted
Flutter architecture and planning status. Follow `.specify/memory/constitution.md`
and `specs/002-core-ledger/spec.md` for the first ledger increment. Its technical
plan is `specs/002-core-ledger/plan.md`; its 40 tasks are in `specs/002-core-ledger/tasks.md`
(only T001–T002 checked). Evidence and the incomplete handoff are indexed in
`specs/002-core-ledger/validation/README.md`. Storage dependencies remain subject to the
plan's device feasibility gate (T003–T005, still open).
Features 003 (provisional Zakat policy), 004 (Zakat planning) and 005 (capture and recovery)
sit on the same branch. Their incomplete, host-only handoffs are in
`specs/003-zakat-policy/validation/README.md`, `specs/004-zakat-planning/validation/README.md` and
`specs/005-capture-recovery/validation/README.md`.
Do not infer the target architecture from the retained legacy application code.
<!-- SPECKIT END -->

## Repository state

JaiZakat (renamed from iZakat on 2026-12-24) is a personal-money ledger and (later) Zakat-planning app for Thailand. This directory (`izakat-thailand/`) is the application Git repo; the parent `izakat/` holds only the root `PRD.md` (must stay byte-identical to `specs/PRD.md`), `AGENTS.md`, and `.omc/`.

The repo is mid-pivot and contains two unrelated generations of code:

- **Target: `apps/mobile/`** — Flutter (iOS + Android) ledger prototype, now committed on branch `002-core-ledger`. On-device encrypted storage; no backend for financial data.
  - **Layout:** `lib/core/{money,time}`, `lib/features/{ledger,zakat,capture,recovery,reports}/` (ledger has `{domain,application,data,presentation}`), `lib/platform/` (bootstrap, key store, deletion, privacy cover), `lib/app/`, `lib/l10n/` (EN/TH ARB).
  - **Tests:** `test/{domain,data,platform,presentation,support,fixtures}`, `integration_test/` (story 1–5, lifecycle, storage, fault-injection and performance suites) and `tool/device/*.sh` (device-evidence scripts).
  - **Status:** all five 002 stories are built, with schema v3 and 1748 host tests (HEAD ffc23e2, 2026-10-24). The 002 suites also pass on the Android API 36/24 emulators and the iOS 18.6 simulator. Features 003–005 have host evidence only.
  - **Gates still open (002):** accessibility, baseline performance and the usability study. The Phase 1 device gate (T003–T005) is still open. Only T001–T002 are checked.
  - **Gates still open (003–005):** all three handoffs are INCOMPLETE. The policy `provisional-2026.1` is unapproved (no scholar approval, no certified obligation). Open items: 003 T001–T003; 004 T002, T025–T029 (T024 signed off 2026-10-22); 005 T011, T018, T023–T027, T030–T031 (OCR spike and a generic label-based Thai slip template are built; real-slip accuracy is unmeasured; PDF unapproved). Device and human gates are deferred under the 2026-10-17 device policy.
  - **Minimum OS (2026-10-22):** iOS 16.0 (raised for the ONNX Runtime OCR spike, which makes the old iOS 15 gate moot); Android API 24.
  - **Packages (2026-10-22):** `image_picker`, `file_selector`, `share_plus` and `flutter_onnxruntime` 1.9.0 (pinned to ONNX Runtime 1.28.0; 1.29+ enables telemetry) are installed by user decision; PaddleOCR Thai models are bundled under `assets/ocr/`. `pdf`, share intake and photo discovery stay unapproved. Decisions: `specs/user-decisions-2026-10-22.md`.
  - **Device policy (2026-10-17):** emulator/simulator evidence, labelled emulator-substituted, replaces physical devices for the prototype (`specs/002-core-ledger/plan.md` Phase 1). A physical run is still required before any distributable build.
- **Legacy: `apps/backend/` (Express + TypeORM + Postgres/Redis) and `apps/frontend/` (Next.js 14 + i18next).** Retained for reference only. Do not extend it, route financial records through it, or treat it as the architecture. Don't migrate or delete it unless asked.

`docker-compose.yml`, the root `package.json` npm workspaces, `eslint.config.js`, and `tsconfig.base.json` all serve only the legacy web stack.

## Commands

Flutter 3.47.7 is vendored (git-ignored) at `.tooling/flutter/`. Put `.tooling/flutter/bin` on PATH. Gradle needs `JAVA_HOME` set to a JDK 17+ (the default JDK 11 fails). Run from `apps/mobile/`. Full procedure: `specs/002-core-ledger/quickstart.md` ("Actual environment and commands").

```bash
flutter pub get
flutter gen-l10n
dart run build_runner build      # Drift codegen; never hand-edit generated files
flutter analyze
flutter test                                       # all host tests (1748 at HEAD ffc23e2; 704 at the 002 handoff)
flutter test test/path/to/file_test.dart           # single test file
flutter test --plain-name "substring of test name" # single test by name
flutter test integration_test/ledger_lifecycle_test.dart -d DEVICE_ID   # device test (debug)
flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/<suite>.dart -d DEVICE_ID
tool/device/android_t035_suites.sh SERIAL          # all suites, debug+profile, airplane mode, force-stop phases
```

- **Emulators and simulators:** AVDs `Pixel_Fold` (API 36) and `Izakat_API24` (API 24); iOS 18.6 simulator through Xcode, debug only.
- **Device evidence:** goes to `$HOME/izakat-device-evidence`, never into the repository.
- **Builds:** don't run release builds while an integration test runs in the same checkout.

Legacy web stack (only when explicitly touching it), from the repo root: `npm run dev:backend`, `npm run dev:frontend`, `npm test`, `npm run lint`, `npm run typecheck`; single backend test: `npm test --workspace=apps/backend -- tests/unit/<file>.test.ts`. Do not use these to validate Flutter work.

## Architecture (accepted, from specs)

- **On-device only.** An encrypted local DB (Drift + SQLite3MultipleCiphers, random 32-byte key in platform secure storage — provisional until device proof) is the financial source of truth. OCR, arithmetic, reminders, and reports run locally. Supabase may serve only public reference data (gold prices, approved policy versions, education); no personal financial data leaves the device in v1.
- **Layering** (`apps/mobile/lib/`): `core/money`, `core/time`, `features/ledger/{domain,application,data,presentation}`, `platform/`, `app/`, `l10n/`. Domain is pure Dart (integer minor units, rational FX, checked arithmetic); view models use SDK `ChangeNotifier` with constructor injection — no extra state-management package.
- **Writes** go through `LedgerService` → one `LedgerRepository` transaction: look up command receipt first (idempotent retry), check expected dataset revision, append immutable revisions, write all paired legs and fees, invalidate projections, persist receipt, bump revision. Transfers/DCA are linked atomic movements, never income/spending. Corrections preserve audit trail.
- **Failure behavior:** missing/wrong key, corruption, or I/O error enters a recoverable *unavailable* state; never create a replacement empty DB, never fall back to plaintext SQLite, never reset automatically.
- **Policy boundary:** nisab/hawl/Zakat results may be computed only as labelled provisional estimates under the unapproved policy `provisional-2026.1`, in the synthetic-prototype build behind `PlanningAvailability` (user decision 2026-10-17, PRD §3 "provisional prototype"). Results are never certified (`isCertified` is always false) and always carry the policy id and status. Non-provisional or distributable results need an approved policy version: an owner-recorded al-Majmūʿ citation for every ruling (owner decision 2026-11-14, constitution v4.0.0 §IV, PRD §3). Product direction is PRD v1.4 (2026-11-17): MeowJot-style daily tracker with automatic hawl; it overrides older 003–005 scan, price and banner rules.

## Working rules

- No new dependencies without explicit authorization; pins are recorded in `specs/002-core-ledger/validation/toolchain.md`.
- Mark a task in `tasks.md` complete only after its stated verification procedure passes and evidence is recorded; documents alone never prove runtime compliance. Task execution does not authorize commit/push.
- Financial content must not appear in logs, analytics, crash reports, or notification payloads. Exclude app data from OS cloud backups.
- Core flows must work offline, in Thai and English, and with screen readers/large text.
- Many working-tree changes are uncommitted spec/constitution edits; preserve unrelated changes.
