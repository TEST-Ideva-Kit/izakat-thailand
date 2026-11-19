# Product-owner decisions, 2026-10-22

Decisions on the open items left by the 003, 004 and 005 handoffs. Each feature's `validation/README.md` lists the remaining gates.

| # | Decision | Outcome | Where applied |
|---|---|---|---|
| 1 | Scholar approval of `provisional-2026.1` | **Stay provisional.** No reviewer yet; every result stays labelled provisional and unapproved. D-POL-01 to D-POL-10 remain open for a future qualified Shafi'i reviewer. **Superseded 2026-11-14:** approval is now an owner-recorded al-Majmūʿ citation per ruling (PRD §3, constitution v4.0.0). | 003 T003 stays deferred |
| 2 | Release-scope change (004 T024, deviation from 002 ACC-15) | **Approved** by the product owner, who also confirms G7 as 003 owner. | 004 `tasks.md` T024 checked |
| 3 | Packages | **Approved for installation:** `image_picker`, `file_selector`, `share_plus`, each subject to licence, on-device and no-`INTERNET` checks. **Not approved:** `pdf` (stays proposed). **OCR:** research the user-suggested CPU engine IndraOCR (unverified) before proposing an engine. | 005 `package-proposals.md` |
| 4 | Backup passphrase policy (005 D-06) | **Approved as built:** at least 12 characters (max 128); printable ASCII, space and Thai. The `raw:`/`x'` rejection is a separate safety rule. | 005 `spec.md` D-06 |
| 5 | Constitution vs provisional planning | **Amend the constitution:** labelled provisional estimates are allowed in the synthetic-prototype build behind the availability guard; distributable or non-provisional results need an approved policy. | `.specify/memory/constitution.md` §IV (uncommitted file, edited in place) |
| 6 | Investment scope (AGENTS.md vs PRD) | **Keep user-declared investment accounts.** PRD wins; no code change. | Workspace `AGENTS.md` (outside this repo) |
| 7 | Native Thai review | **The product owner reviews** using each feature's `validation/thai-string-review.md`, starting with the high-priority rows. | 004 T026, 005 T025 stay open until done |
| 8 | Saved-estimate CSV export | **Not now.** Estimates stay on-screen only while the policy is unapproved; no schema v4. | 005 reports (unchanged) |
| 9 | **(2026-10-24)** Slip templates before a consented corpus (005 D-02) | **Add one generic, bank-agnostic, label-based Thai slip template to the production registry** (`GENERIC-TH-LABELS` v1), overriding the "empty production registry" part of D-02. Bank-specific templates, when added, take precedence, and two matching bank-specific templates still leave a slip unmatched. Every field still needs the user's confirmation. Label ideas are adapted from thai-slip-ocr (MIT, Copyright (c) 2026 Wutthiwat), whose notice ships with the ONNX Runtime and PaddleOCR notices. Accuracy on real slips is unmeasured; the per-bank supported-slip matrix stays deferred. | 005 `spec.md` D-02, `data-model.md`, `tasks.md` T006/T027, `validation/ocr-spike.md` |
