# Product requirements and planning

[PRD.md](PRD.md) is the current product requirements document. Keep it synchronized with the workspace-root PRD.

## Accepted architecture

- Flutter for iOS and Android.
- An encrypted on-device database holds financial records and history.
- OCR, financial calculations, reminders, and reports run on-device.
- Supabase is limited to optional anonymous/email-code identity and minimal free-scan/verified subscription entitlement metadata; public reference providers remain a separate decision. No personal financial records or slip content are uploaded.
- Android-first validated slip auto-import, default device lock and monthly native-store Pro automation are approved requirements; implementation is not yet complete.
- Cloud backup and synchronization remain future, opt-in work requiring a separate encryption and recovery design.

## Current product decision (2026-11-08)

[006 — Android slip automation, identity and Pro](006-android-slip-automation/spec.md) records the confirmed next milestone under PRD v1.2 and constitution v3.0.0. It supersedes older all-free, no-network and universal OCR-confirmation constraints. Financial processing remains local and religious approval remains unchanged. Sections below describe the earlier prototype/evidence history; their old scope decisions do not override feature 006.

## Planning status

The superseded web constitution, specifications, plan, tasks, deployment recommendation, and generated agent guide have been removed in the working tree (these deletions and the replacement constitution are not yet committed as of 2026-10-18). Existing application code is retained as legacy implementation, not the target architecture.

The replacement [engineering constitution](../.specify/memory/constitution.md) defines the Flutter, on-device privacy, ledger integrity, and policy boundaries.

The first feature is [002 — Personal money ledger](002-core-ledger/spec.md): accounts, money-in/out, templates, DCA transfers, dated inclusion choices, valuation/reconciliation, corrections, and offline persistence. Its [requirements review](002-core-ledger/checklists/requirements.md) records document checks separately from implementation acceptance.

The [technical plan](002-core-ledger/plan.md), [research](002-core-ledger/research.md), [data model](002-core-ledger/data-model.md), [contracts](002-core-ledger/contracts/ledger.md) and [validation quickstart](002-core-ledger/quickstart.md) now define the implementation approach. Drift with SQLite3MultipleCiphers and platform-protected keys is the preferred storage candidate, subject to the plan's device feasibility gate.

The [acceptance matrix](002-core-ledger/checklists/acceptance.md) defines requirement coverage, failure injection, reference devices, performance and usability protocols. No acceptance check is closed.

The [implementation task list](002-core-ledger/tasks.md) has 40 tasks mapped to the five stories and all acceptance checks; only T001 and T002 are checked. As of 2026-10-11:

- **Built:** the prototype in `apps/mobile` — domain, encrypted repository, service, and the screens for all five stories.
- **Passing:** every automated check on the host, on Android API 36 and API 24 emulators (debug and profile, airplane mode) and on an iOS 18.6 simulator (debug).
- **Open:**
  - the Phase 1 device gate (T003–T005), which has no physical-device evidence and no minimum-iOS run (the minimum moved from iOS 15 to iOS 16 on 2026-10-22, making the iOS 15 gate moot);
  - device privacy (T036), accessibility (T037), baseline performance (T038) and the usability study (T039).

The handoff is recorded as **incomplete** in [validation/README.md](002-core-ledger/validation/README.md), with per-ACC evidence, limitations, commands and open decisions. Device policy amendment (2026-10-17): emulator and simulator evidence, labelled emulator-substituted, replaces physical devices for this prototype. A physical run is still required before any distributable build, and human gates are unchanged. `apps/mobile` is now committed on branch `002-core-ledger`; features 003 to 005 were built on the same branch.

### Features 003 to 005 (2026-10-18)

All three run under the **unapproved** policy `provisional-2026.1`. None has scholar approval, produces a certified obligation, or has a distributable build or store publication. Everything below is **host evidence only**; device and human gates are deferred under the 2026-10-17 prototype device policy (emulator-substituted evidence later). Each handoff is recorded as **incomplete**.

| Feature | What exists | Status | Handoff |
|---|---|---|---|
| [003 — Provisional Zakat policy and domain](003-zakat-policy/spec.md) | Policy document and 16 synthetic fixtures; pure-Dart domain in `apps/mobile/lib/features/zakat/domain/` (tabular Hijri calendar, nisab threshold, selected base, hawl state machine, 2.5% estimate) | 9 of 13 tasks checked (T004–T012). T001 open; T002 and T003 deferred. ACC-09 (Shafi'i approval) open | [validation/README.md](003-zakat-policy/validation/README.md) |
| [004 — Zakat planning (provisional)](004-zakat-planning/spec.md) | Ledger-to-policy adapter, benchmark prices, start assertions, anniversary review, immutable snapshots, payments and allocations, schema v2, planning screens with the provisional banner, ports for 005 | 22 of 29 tasks checked. T024 (release-scope review and sign-off) and T029 open; T002, T025–T027 deferred; T028 blocked on 005 attachments. ACC-15 to ACC-18 open | [validation/README.md](004-zakat-planning/validation/README.md) |
| [005 — Capture and recovery](005-capture-recovery/spec.md) | Slip inbox with manual entry (no real OCR), passphrase-encrypted backup and replace-only restore (schema v3), local reports and plaintext CSV export | 20 of 31 tasks checked. T023 and T031 open; T011, T018, T024–T026 deferred; T027–T030 blocked on OCR, picker, delivery and PDF package approval. ACC-13 to ACC-16 open | [validation/README.md](005-capture-recovery/validation/README.md) |

Open across all three: the policy decisions D-POL-01 to D-POL-10, the 004 decisions D-01 to D-16, the 005 decisions D-01 to D-12 (including OCR engine, image picker, share and delivery, PDF, passphrase policy and cipher choice), the independent review and product-owner sign-off of the 004 release-scope change, and native Thai review.

**Unresolved scope conflict:** workspace-root `AGENTS.md` limits the product to cash, personal bank balances and spendable fiat e-wallets, while PRD v1.1, the constitution and the 002 to 005 specs include user-managed investment accounts. It remains open (003 D-SCOPE-01, 004 D-01, 005 D-01, 002 phase5-readiness). PRD v1.1 is itself an uncommitted working-tree change.

This first increment is a ledger prototype. Its builds are debug-signed or unsigned and are not for distribution. The remaining PRD requirements, including Zakat planning, on-device capture, encrypted backup/restore, and reports, remain required before the first production release.

Production Zakat conclusions remain subject to the PRD §3 policy approval requirements (owner-recorded al-Majmūʿ citation for every ruling). This architecture decision does not establish policy approval or market validation.
