# Core-ledger prototype: validation index and INCOMPLETE handoff (T040)

**Recorded:** 2026-10-11.

**Handoff status:** incomplete. T040 stays unchecked because not every required prototype check passes. Outstanding: physical-device runs, the iOS minimum OS (iOS 16 since the 2026-10-22 decision, which makes the iOS 15 gate moot; [toolchain.md](toolchain.md)), screen-reader and native-Thai acceptance, baseline-device performance and the usability study.

This page indexes the evidence that exists. It labels every result by where it ran:
- **host:** macOS test runner;
- **emulator:** Android API 36 / API 24 AVDs;
- **simulator:** iOS 18.6.

**None of it is physical-device evidence.**

> **Prototype device policy (user decision, 2026-10-17).** Emulator and simulator evidence now replaces physical devices for this prototype. It is labelled **emulator-substituted**; see [plan.md](../plan.md) Phase 1 for the policy and residual risks. The tables below predate the decision. Each task and ACC must be re-assessed against it before it is checked. A physical run is still required before any distributable build. Human gates (T037 testers and Thai review, T039 participants) are unchanged.

> **Scope statement.** Nothing in this handoff, the task list or the evidence implies:
> - store publication or a distributable build (the APK, AAB and iOS app are debug-signed or unsigned);
> - market validation or demand (the usability study has not run, and even when run it does not establish demand or retention);
> - scholar or policy approval of any kind.
>
> **Zakat calculation is not in scope** for this increment. No nisab, hawl, due status or zakatability decision is computed or shown (FR-021, ACC-15).
>
> The remaining PRD requirements and the production policy, recovery and full-PRD gates are separate and still required before any production release.

## Validation documents

| File | What it records |
|---|---|
| [toolchain.md](toolchain.md) | T001/T002: SDK and package pins, allowed dependencies, native privacy decisions, user decisions of 2026-10-10 (debug signing, `integration_test` dev-only) |
| [storage-spike.md](storage-spike.md) | T003–T005 encrypted storage, key lifecycle, backup exclusion, deletion, the security-review fixes, and the 2026-10-11 iOS simulator / API 24 emulator runs |
| [domain.md](domain.md) | T006–T015 pure-domain evidence, invariant suites, three review rounds, design decisions 1–23 |
| [repository.md](repository.md) | T016–T021 schema, migrations, atomic submissions, receipts, queries, lifecycle, crash and concurrency evidence; the service read API and later service additions |
| [automated.md](automated.md) | **T035** final run: host quickstart, all integration suites on the API 36 and API 24 emulators (debug and profile) and the iOS 18.6 simulator (debug), release artifacts with SHA-256, the five story results, what is missing |
| [performance.md](performance.md) | T038 early probe only (host and emulator), labelled as **not** baseline evidence |
| [device-runbook.md](device-runbook.md) | Physical-device procedures for T003–T005, T036 and T038, with the `tool/device/*.sh` scripts |
| [accessibility.md](accessibility.md) | T037 protocol and decisions D-A11Y-1…6. Not run |
| [thai-string-review.md](thai-string-review.md) | Native Thai review sheet for the ARB strings. Not reviewed |
| [usability-protocol.md](usability-protocol.md) / [usability-results.md](usability-results.md) | T039 study pack and decisions D-UX-0…10; the results file is marked NOT RUN |
| [phase5-readiness.md](phase5-readiness.md) | Phase 5 split into what can run now and what needs devices or people. Written before Stories 4–5 and T035 landed; superseded on those points by `automated.md` |

Planning documents: [spec](../spec.md), [plan](../plan.md), [research](../research.md), [data model](../data-model.md), [contracts](../contracts/ledger.md), [quickstart](../quickstart.md), [acceptance matrix](../checklists/acceptance.md), [tasks](../tasks.md).

## Acceptance (ACC-01 … ACC-15)

"Passing" means the automated evidence passes where it ran. **No ACC is closed:** every one still needs at least the physical-device or human evidence in the last column.

| ACC | Passing evidence that exists (where) | Still required to pass |
|---|---|---|
| ACC-01 Offline profile, supported accounts, TH/EN | `test/presentation/setup_test.dart`, `app_test.dart` (EN/TH ARB key parity) (host). `story_1_setup_test` and `ledger_lifecycle_test` on API 36 debug and profile, API 24 debug and profile, and the iOS simulator ([automated.md](automated.md)) | Both platforms on physical devices; native Thai review (D-A11Y-5 / D-UX-9) |
| ACC-02 Exact arithmetic (469,000; 45,000), precision and overflow, incomplete selection/FX | `test/domain/money_test.dart`, `accounts_selection_test.dart`, `ledger_invariants_test.dart` (host, [domain.md](domain.md)). Story 1 and Story 2 integration tests and the lifecycle journey (emulators and simulator) | Physical-device run of the same journeys |
| ACC-03 Portfolio vs holdings, switch reconciliation | `test/domain/aggregation_test.dart` (host). `story_api_test.dart` (explained adjustment posted, repair) (host). Story 1 portfolio fixtures (emulators and simulator) | Physical devices |
| ACC-04 Drafts and templates never post; explicit types; filters; refund 200/1,000 nets 800 | `test/domain/entries_test.dart`; `test/presentation/entry_test.dart`, `history_test.dart`; `test/data/queries_test.dart`, `read_api_test.dart` (host). `story_2_entries_test` (emulators and simulator) | Physical devices |
| ACC-05 Transfers with fee, cross-currency 3,500 THB / 100 USD, dated FX, sales, untracked resolution | `test/domain/transfers_test.dart`, `sales_test.dart`; `test/presentation/transfer_test.dart`; `stories34_support_test.dart` (fee payer, covered pre-sale balance) (host). `story_3_transfers_test`, `story_4_observations_test` (emulators and simulator) | Physical devices |
| ACC-06 Observation coverage (115,000 / adjustment 5,000 → 7,000), unresolved coverage, future drafts, time zone, Buddhist-era input, pasted `03/04/2026` | `test/domain/replay_test.dart`, `revisions_test.dart`, `effective_date_test.dart`; `test/presentation/observation_test.dart`, `correction_test.dart`; draft date-evidence tests in `story_api_test.dart` (host). Story 4 and Story 5 integration tests (emulators and simulator) | Physical devices |
| ACC-07 Specified 30,000 goes stale and stays stale | `test/domain/accounts_selection_test.dart`, `revisions_test.dart` (host). Story 4 and Story 5 integration tests, lifecycle phase 3 (emulators and simulator) | Physical devices |
| ACC-08 Fault injection at five boundaries; retry and conflict | `test/data/transaction_test.dart`; host SIGKILL crash harness `crash_recovery_test.dart` ([repository.md](repository.md)). `ledger_fault_injection_test` on API 36 debug and profile, API 24 debug and profile, and the simulator | Physical-device kill mid-commit (`tool/device/android_kill_mid_commit.sh`, `ios_kill_mid_commit.sh`) |
| ACC-09 Release cipher, wrong/absent key, file/log/backup inspection, no network payload | API 36 emulator only: backup disallowed, device transfer excludes dataset and key, no `INTERNET`, 0 sockets, logcat clean ([storage-spike.md](storage-spike.md)). Storage suites on API 24 and the simulator. Release APK manifest check and `release_scope_test.dart` ([automated.md](automated.md)) | **Physical Android and iOS release builds:** marker search, plaintext client, real backup/transfer/restore, network capture (T036; [device-runbook.md](device-runbook.md)) |
| ACC-10 Airplane-mode force-stop/relaunch, privacy cover, unavailable keys, orphan recovery, drafts survive | Lifecycle journey with `am force-stop` between phases on API 36 and API 24, debug and profile, airplane mode. `privacy_cover_test.dart`, `recovery_test.dart`, lifecycle scenarios (host, emulators, simulator) | Physical devices on both platforms; iOS OS-level kill; app-switcher snapshot check on devices (T036) |
| ACC-11 Archive keeps balance; interrupted deletion resumes; generation-safe | `test/platform/dataset_deletion_test.dart`, `dataset_deletion_test` (host, API 36, API 24, simulator); Story 5 archive | Physical devices (T036) |
| ACC-12 TalkBack/VoiceOver, both languages, max text, labelled errors | Protocol only ([accessibility.md](accessibility.md)); no `accessibility_test.dart` yet | Physical screen-reader walkthroughs by testers (D-A11Y-3), D-A11Y-1/2/4/5/6 decisions, redacted captures (T037) |
| ACC-13 Usability, two independent 80% thresholds | Study pack only ([usability-protocol.md](usability-protocol.md)); not run | Authorization to recruit (D-UX-0), 10 consenting non-builders (≥ 5 Thai-primary), D-UX-1…10 (T039) |
| ACC-14 Dashboard ≤ 2 s, recalculation ≤ 3 s or progress | Early probe within thresholds on host and emulator ([performance.md](performance.md), labelled not baseline) | Release builds on Pixel 6a / Android 14 and iPhone 11 / iOS 17, or a substitute declared in advance; a release-build seeding path (T038) |
| ACC-15 No nisab/hawl/due/eligibility wording; ledger works without policy | `test/release_scope_test.dart` (ARB values and keys, routes, package closure, manifest, network imports); `app_test.dart` scope tests; lifecycle test checks that no Nisab/Hawl text is visible (host, emulators, simulator) | T039 participants' understanding that eligibility is not verified (usability task 2) |

## Tasks T001–T040

Only **T001** and **T002** are checked in `tasks.md`; the coordinator owns that file.

| Tasks | Status | Evidence level | Blocking gate |
|---|---|---|---|
| T001–T002 Toolchain, shell, release builds | **Checked** | Host builds ([toolchain.md](toolchain.md)) | — |
| T003–T005 Encrypted storage, privacy, deletion (Phase 1 hard gate) | Open | Host + API 36 emulator (debug and profile); 2026-10-11 runs on API 24 and the iOS simulator | **Physical Pixel 6a / iPhone 11 (or declared substitutes)**, iOS 15, real backup/transfer, locked-key state, release-mode runs |
| T006–T015 Pure domain | Open | Host; 214 domain tests; review approved | The Phase 1 gate (T005) |
| T016–T021 Repository | Open | Host + emulators; review approved | T005 |
| T022–T024, T026–T027, T029, T031, T033 Screens | Open | Host widget tests (704 total); UI review approved | T005; physical devices; TalkBack/VoiceOver (T037) |
| T025, T028, T030, T032, T034 Story verification | Open | Integration tests pass on API 36 / API 24 (debug and profile, airplane mode) and the iOS 18.6 simulator | T005; physical devices; iOS 15 |
| T035 Automated suites and offline journeys | Open | Everything automated passes ([automated.md](automated.md)) | Physical devices, iOS 15, iOS profile/release, installed-artifact journeys |
| T036 Final-package privacy on devices | Not run | — (scripts ready) | Physical release-build devices |
| T037 Accessibility | Not run | Protocol ready | Testers, devices, D-A11Y decisions, Thai review |
| T038 Baseline performance | Not run | Early probe only | Baseline devices; release seeding path |
| T039 Usability study | Not run | Study pack ready | D-UX-0 authorization; participants |
| T040 Handoff | **Incomplete** (this page) | — | Everything above |

## Limitations

- **No physical device has been used.** Emulators and simulators do not prove:
  - ACC-09/10 privacy and lifecycle behaviour;
  - Keystore/Keychain locked states or data-protection classes;
  - real backup and transfer;
  - screen-reader use;
  - performance.
- **iOS:**
  - only the 18.6 simulator (debug) has run anything;
  - the iOS 15.5 runtime is unsupported on this macOS host;
  - simulators cannot run profile or release builds, have no airplane mode, and the iOS cold reopen was in-process.
- **Signing:** all builds use debug signing (Android template key) or none (iOS `--no-codesign`). There is no distributable artifact.
- **Source identity:** `apps/mobile` has never been committed (HEAD `9759e6e`, dirty tree). Artifact identity is by SHA-256 in [automated.md](automated.md).
- **Watch item:** a host crash-harness flake ("journal files left by a kill…") was seen once under full-suite load. It has not recurred, and its cause is not identified.
- **Untested release journeys:** integration tests run debug and profile builds; the journeys were not exercised on installed release artifacts.
- **Seeding in tests:** story tests seed balances through the service (a test fixture). Screens are driven only for each story's own steps.

## Reproducing the final commands

From `izakat-thailand/apps/mobile` (details in [quickstart.md](../quickstart.md)):

```sh
export PATH="$PWD/../../.tooling/flutter/bin:$PATH"   # vendored Flutter 3.47.7 / Dart 3.13.5
export JAVA_HOME=/path/to/jdk17-or-later              # Gradle needs JDK 17+
flutter pub get
flutter gen-l10n
dart run build_runner build
find lib test integration_test tool -name '*.dart' ! -name '*.g.dart' ! -name 'app_localizations*.dart' -print0 \
  | xargs -0 dart format --output=none --set-exit-if-changed
flutter analyze
flutter test                                            # 704 tests at handoff

# Every integration suite in debug and profile, plus force-stop lifecycle phases, in airplane mode (Android):
tool/device/android_t035_suites.sh <serial> [all|lifecycle]
# Single suites:
flutter test integration_test/ledger_lifecycle_test.dart -d <device>
flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/<suite>.dart -d <device>
# Release artifacts (never alongside a running integration test in the same checkout):
flutter build apk --release && flutter build appbundle --release && flutter build ios --release --no-codesign
```

- **Physical-device procedures:** [device-runbook.md](device-runbook.md) and `tool/device/*.sh` cover storage suites, backup checks, plaintext client, kill mid-commit, cold launch and the iOS scans.
- **Evidence folders:** `${IZK_EVIDENCE_ROOT:-$HOME/izakat-device-evidence}`, outside the repository.

## Open user decisions

| Decision | Where recorded | Blocks |
|---|---|---|
| Release signing beyond the debug key (keystore outside the repository; Apple team and signing) | [toolchain.md](toolchain.md) (prototype keeps debug signing), [device-runbook.md](device-runbook.md) | Any distributable build; iOS device runs |
| Android screenshot method under unconditional `FLAG_SECURE` (D-A11Y-2, D-UX-4) | [accessibility.md](accessibility.md), [usability-protocol.md](usability-protocol.md) | T037 captures, T039 recording |
| Accessibility: D-A11Y-1 (supplementary checks gating), -3 (tester), -4 (screenshot storage), -5 (Thai reviewer, who applies ARB changes), -6 (CE years and `THB` vs `บาท` in Thai) | [accessibility.md](accessibility.md) §10 | T037, T039 Task 2 wording |
| Usability recruitment D-UX-0 … D-UX-10 (authorization, religion screening under PDPA s.26, incentive, moderator, recording, seeding, build mode, screen-reader rule, organizer and retention, Thai review, channels) | [usability-protocol.md](usability-protocol.md) §14 | T039 |
| Currency table v1: THB, USD, JPY only (`lib/core/money/currency_registry.dart`). Confirm or extend the reviewed set | [data-model.md](../data-model.md) ("bundled reviewed currency table") | Any non-listed currency; FX evidence |
| Product scope conflict: `AGENTS.md` lists cash, bank and fiat e-wallets only, while `PRD.md` v1.1, the constitution and this spec include user-managed investment accounts | [phase5-readiness.md](phase5-readiness.md) | The T037/T039 journeys and study seed if investments are out of scope |
| Release-build seeding path for the 10,000-operation T038 fixture (code change, owner, approval) | [device-runbook.md](device-runbook.md) §6, [performance.md](performance.md) | T038 / ACC-14 |
| Baseline devices or declared substitutes (Pixel 6a / Android 14, iPhone 11 / iOS 17) | [checklists/acceptance.md](../checklists/acceptance.md), [performance.md](performance.md) | T003–T005, T036–T039 |
