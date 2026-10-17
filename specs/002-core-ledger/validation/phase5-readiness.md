# Phase 5 readiness (T035–T040): what can run now vs what needs devices or people

**Prepared:** 2026-10-11, from `tasks.md`, `checklists/acceptance.md`, the existing validation files and the current `apps/mobile` tree (read-only). **Status:** every Phase 5 task is open, and this file closes none of them.

Upstream state that affects every row:
- **Phase 1 hard gate (T003–T005) is open.** No physical device has been used, and there is no iOS runtime evidence (`storage-spike.md`, `device-runbook.md`).
- **Phase 4 is incomplete.** There is no `story_4_observations_test.dart` (T032) and no `story_5_corrections_test.dart` (T034). Story 5 screens are not built (T033: `correction_screen.dart`, `audit_screen.dart`, `dataset_settings_screen.dart` are absent).
- `ledger_lifecycle_test.dart` (T035), `validation/automated.md` (T035) and `validation/privacy.md` (T036) do not exist yet.
- **Baseline devices** (Pixel 6a / Android 14, iPhone 11 / iOS 17) are not available, and no substitute is declared (`performance.md`).

| Task | Can be done now on host / emulator / simulator (useful, but **not** closing evidence) | Needs physical devices and/or people | Blocked by | Prepared material |
|---|---|---|---|---|
| **T035** Automated suites and offline lifecycle | Quickstart format/analyze/unit/widget/generated-code checks on host. Write and run `ledger_lifecycle_test.dart` on the Android emulator, plus an iOS simulator run once Xcode signing is set. Run the existing story 1–3 integration tests on the emulator. Scope-wording (ACC-15) grep checks over the ARB files. Draft `validation/automated.md`. | Done needs both platforms on minimum **and** current OS (API 24 / iOS 15 may be emulator/simulator per acceptance), so iOS runtime is required. The airplane-mode force-stop/reopen journey on devices. | T032–T034 (stories 4 and 5 tests and screens) | `device-runbook.md` A8/B9 (offline relaunch) |
| **T036** Final-package privacy, storage and recovery | Nothing closing. Emulator reruns of A1–A3 can rehearse the scripts. | Physical Android and iOS release packages: A1–A4, A7, A8, B1–B9 from the runbook on the **final** builds; real cloud backup/restore and device transfer; background snapshots; interruption cases. T036 forbids simulator-only substitutes. | T035 (frozen packages); Phase 1 devices | `device-runbook.md` §5, `tool/device/*.sh` |
| **T037** Accessibility (ACC-12) | Write `test/presentation/accessibility_test.dart` (tap-target, labelled-target and contrast guidelines; text scale 2.0/3.0 overflow; header and live-region assertions) for screens S01–S26, in EN and TH. Dry-run the protocol with TalkBack on the emulator and VoiceOver on the simulator, to find issues early. Native Thai review of the P0 strings needs a person, not a device. | Physical TalkBack and VoiceOver walkthroughs in both languages at max text (journeys J1–J9); redacted screenshots; an experienced screen-reader tester; a native Thai reviewer | T036; **T033** (S27 / J5, normal deletion); D-A11Y-2 (FLAG_SECURE screenshot method) | [accessibility.md](accessibility.md), [thai-string-review.md](thai-string-review.md) |
| **T038** Baseline performance (ACC-14) | Host and emulator probes already exist (`performance.md`, early probe only). A release-build seeding path for the 10,000-operation fixture is still missing (runbook §6.4.2) and could be built now (code task). | Pixel 6a / Android 14 and iPhone 11 / iOS 17, or a substitute **declared before measuring**; release builds; 10 cold launches and 5 replays each | T037; baseline devices; the release seeding path | `device-runbook.md` §6, `performance.md` |
| **T039** Usability study (ACC-13, ACC-15) | Finish the decisions (D-UX-0…10). Native Thai review of the participant materials. Optional pilot with a non-builder (doesn't count). Freeze the protocol (predeclaration record). | Ten consenting non-builder participants, ≥5 Thai-primary, in person on test devices; a moderator and a note-taker | T038; **user authorization to recruit (D-UX-0)**; frozen build; T033 only for the optional U6 | [usability-protocol.md](usability-protocol.md), [usability-results.md](usability-results.md) |
| **T040** Evidence-backed handoff | A **draft** handoff can be written now as an "incomplete handoff", listing open tasks and gates. T040 allows that but leaves the task unchecked. Link existing evidence per ACC ID (domain, repository and storage-spike evidence is host/emulator only). | Closing needs every required check to pass, which in turn needs all of the device and human work above | T039 and everything upstream | This file; the validation files |

## People and decisions needed

| Needed | For | Decision IDs |
|---|---|---|
| Physical Pixel 6a (Android 14) and iPhone 11 (iOS 17), or declared substitutes; Apple signing team; test Google/Apple IDs for backup tests | T035 (iOS), T036, T037, T038, T039 | — |
| Android screenshot method under FLAG_SECURE (unconditional in `MainActivity.kt`, all build modes) | T037 evidence; T039 recording | D-A11Y-2, D-UX-4 |
| Experienced TalkBack/VoiceOver tester; native Thai reviewer | T037, T039 materials, T024's "reviewed Thai equivalent" | D-A11Y-3, D-A11Y-5, D-UX-9 |
| Authorization to recruit, organizer identity/contact, incentive, moderator, retention, data-protection review, religion screening | T039 | D-UX-0 … D-UX-10 |
| Whether supplementary accessibility checks (switch/keyboard, contrast, reduced motion) gate T037 | T037 | D-A11Y-1 |
| Whether CE years and `THB` (vs `บาท`) are acceptable in the Thai UI | T037, T039 Task 2 wording | D-A11Y-6 |

## Scope note to resolve

`AGENTS.md` describes the product scope as "cash, personal bank balances, and spendable fiat e-wallet balances". But `specs/PRD.md` v1.1, the constitution and this feature's spec include user-managed investment accounts (Stories 1, 3 and 4: fund, stocks, DCA, sales). The T037/T039 materials follow the spec, so they include synthetic investment accounts. If investments are meant to be out of scope, the journeys (J1, J3, J4) and the study seed (retirement fund and stocks as the excluded and undecided items, plus U1–U2) would need revising before the freeze. This file does not resolve the conflict.
