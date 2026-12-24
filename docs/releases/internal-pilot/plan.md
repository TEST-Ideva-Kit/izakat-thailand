# Android internal pilot

Date: 2026-11-09. Status: [candidate 1 built and host-verified](candidate-1.md); physical-device acceptance and tester distribution not ready. See [build instructions](build-guide.md) and [tester tasks](tester-guide.md).

## Goal and scope

Learn whether a small group can use JaiZakat for daily money tracking, recover their data, and understand provisional planning. Start with Android and 3–5 invited testers. This is a proposed cohort size, not evidence of demand or a statistical study.

Use the existing Flutter app in `apps/mobile`. Start with accounts, manual income/expenses, transfers, corrections, reconciliation, encrypted backup/restore and clearly labelled sample planning histories. An initial sample-data trial may precede the complete feature 006 milestone; this does not reduce the first production release requirements.

Feature 006 automation, app lock, identity and Pro remain approved requirements, not implemented capabilities. Add them to a later pilot candidate only after their acceptance evidence exists. Test purchases only in the native-store sandbox; this pilot does not charge testers. Do not describe target banks/wallets as supported without held-out slip evidence.

## Build and entry gates

Prepare one versioned, privately distributed Android APK with stable signing for pilot updates. External-key signing is now configured locally; select the distribution channel and signing owner before sharing. Do not publish publicly or send invitations as part of plan preparation.

For each candidate, record the source commit, any working-tree changes, version/build number, APK SHA-256, signing certificate fingerprint, configuration revision, distribution channel and validation date. Candidate 1 is version 1.0.0+2, with its uncommitted source overlay and evidence retained; it is not cleared for tester distribution. A build with undocumented local changes is not a reproducible candidate.

| Gate | Evidence needed before tester installation | Current status |
|---|---|---|
| Candidate checks | Fresh format, analysis, automated tests and release build results tied to the candidate | Passed locally: 1,748 tests, clean analysis/format, verified signed APK; see candidate 1 |
| Physical Android smoke | Install, launch, offline account/entry/transfer/correction/reconciliation journey; no duplicate or lost writes after interruption | Not checked |
| Recovery and update | Backup/export, wrong-password rejection, restore into a separate test installation, interruption recovery and update preserving records | Not checked |
| Privacy and usability | Inspect candidate network/log behavior and permission handling; Thai labels and key controls usable; planning warnings visible and understood | Manifest boundary checked; physical/human checks pending |
| Distribution | Stable signing, private access, install/update instructions, known limitations and a named support contact | Local signing and instructions prepared; custody, private delivery and support owner pending |

Start with synthetic data. Personal-data use additionally requires verified device lock/fallback, storage/export/network security review and physical-device recovery evidence. Until then, testers must not enter real balances or real slips. The current prototype's missing app lock prevents that phase from starting.

Scholarly approval is still outstanding: planning remains provisional and must not guide an actual Zakat obligation. Production gates in the PRD remain open; agreement to this pilot is not a waiver of them.

## Trial and feedback

1. **Maintainer smoke:** run the entry gates on one physical Android phone with synthetic data. Stop on any incorrect balance, duplicate posting, unrecoverable record, unexpected financial-data transmission or misleading obligation claim.
2. **Assisted trial:** invite 3–5 people, ideally including Thai Muslim salaried savers and someone tracking investments. Explain the data boundary and limitations, then observe account setup, an income/expense, a transfer, a correction, reconciliation and backup/restore. Use simulated histories for planning. Collect task completion, time and confusion with consent.
3. **Four-week pilot:** after the assisted trial is safe and usable, ask participants to use the validated workflows and report weekly maintenance time, reconciliation and blockers. Synthetic-data feedback measures usability only; measure real tracking habits only after the personal-data gate passes and participants choose to use their own records.
4. **Review:** fix safety defects first and recurring usability blockers second. Choose whether to repeat the trial, add a validated feature 006 slice, or prepare a broader release. Do not promise a release date before candidate evidence exists.

Use a short weekly check-in; no analytics SDK or financial-record uploads. A participant may stop at any time. Do not request balances, full backups, raw slips or unsanitized screenshots in feedback. Any optional diagnostic sharing needs explicit consent and removal of financial content.

Feedback template:

> Tester alias / build / Android version and device model / date:
> Task attempted and expected result:
> What happened; could you finish without help?
> Approximate time, workaround and one thing to improve:
> Weekly: used this week? reconciled? maintenance minutes? reason for stopping?

Record findings with build, severity, reproduction steps, owner and retest result. Keep participant details and consented research notes in a restricted location chosen before recruitment, outside the repository; record only anonymized findings here. Ask separately about useful workflows, trust in data storage, and comprehension of estimates versus obligations.

## Decision and recovery

Before expanding, require no unresolved critical/high defects, no observed balance corruption or duplicate posting, successful backup/restore by every participant attempting the task, and understood provisional/privacy messaging. Record attempts and failures; a missing attempt is missing evidence, not a pass.

For the four-week real-use phase, use the PRD's proposed threshold: at least 60% of enrolled participants reconcile in three of four weeks. Confirm it at recruitment, keep dropouts in the denominator, and report counts alongside percentages. With 3–5 people this is a directional decision signal, not proof of demand.

On a safety defect, stop distributing the candidate and pause the affected workflow. Preserve records; do not instruct testers to uninstall, clear storage or downgrade over a newer schema. Rehearse recovery using copies before any participant action. Prefer a corrected, signed forward update. No known-good distributable build or measured recovery time exists yet; record both after rehearsal. A restore may lose changes since the backup and requires the participant's specific confirmation.

## Ownership and next step

The project owner coordinates testers and decides scope; a named build/signing owner and feedback/support owner must be recorded before invitations. No individuals are assigned by this document. Maintainer handles candidate validation and defect triage; review new blockers at each weekly check-in and immediately for safety defects.

Next: run physical-phone smoke/recovery and human checks against candidate 1, arrange signing custody and name the coordinator, then close the sample-data entry gates before inviting testers. No build has been distributed, feedback collected, or deployment authorized by this record. Preserve candidate evidence and decisions in dated append-only entries before each expansion.

References: [current scope](../../../specs/006-android-slip-automation/spec.md), [PRD gates and user validation](../../../specs/PRD.md), [mobile build notes](../../../apps/mobile/README.md).
