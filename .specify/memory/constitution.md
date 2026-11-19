# iZakat Constitution

## Core principles

### I. Personal bookkeeping comes first

The current `specs/PRD.md` governs product scope. Support personal cash, bank, fiat e-wallet, and user-managed investment balances, including retirement funds. Account names and tickers are optional; recording an investment must not require issuer verification, eligibility screening, or Shariah certification. Do not introduce an unrestricted other-assets category. Business profiles are future work alongside personal use, with separate requirements and policy.

Keep ordinary bookkeeping usable when reference data, assessment inputs, or religious approval are unavailable. User-selected assessment amounts are declarations, not religious rulings.

### II. Financial records stay on the device

Flutter is the accepted application framework for iOS and Android. An encrypted local database is the financial source of truth. Protect its keys using platform facilities. Financial arithmetic, OCR, calendar processing, assessment generation, reports, and reminders run locally.

Free local use requires no verified account. When online, Supabase Auth may create an anonymous identity, upgrade it using an email verification code, and hold minimal free-scan/store-verified Pro entitlement metadata. Verified email is required before paid Pro; the first free bulk scan is available anonymously. Supabase is limited to identity/allowance/entitlement metadata; benchmark/policy-data provider selection remains separate. Supabase must not receive bank/wallet/investment identifiers, financial transactions, balances, slip images/text, hawl dates, or assessment results. Anonymous identity does not authorize behavioral analytics. Auth/network failure must not block local bookkeeping. Public-data access must not require a financial profile; identity/store metadata disclosures are separate from the local-financial-data promise.

Exclude sensitive app-managed data from automatic OS cloud backups. Do not put financial content in logs, analytics, crash reports, or notification payloads. Explicit user exports are a separate disclosure boundary. Optional future cloud backup/sync needs its own encryption, recovery, conflict, and security specification; it is not implicitly authorized by choosing Supabase.

### III. Financial history is explicit and reproducible

Use decimal-safe arithmetic with explicit currency precision. Store the user's owned amount once; never apply ownership percentages twice. Keep recorded wealth separate from the selected assessment base and retain dated full, specified, excluded, and undecided choices. A changed balance makes a previously specified contribution stale until reconfirmed.

Transfers between owned accounts, including DCA, are linked atomic movements, not aggregate income or spending. Fees are separate expenses. Valuation and reconciliation adjustments are distinct from cash flow. Never count both a portfolio total and its constituent holdings. Confirmed writes must survive tested interruption without partial records or duplicate retries.

Preserve effective dates, timezone, source, time precision, and corrections. Date-only records do not establish intraday order. Valuations must say which same-day movements they include. Missing history, prices, rates, or values remain unknown; never synthesize zero or continuous evidence.

### IV. Reviewed policy governs religious conclusions

No production nisab, hawl transition, or Zakat obligation calculation may run under an unapproved rule. The exact policy requires an owner-recorded citation from Imam al-Nawawi's al-Majmūʿ Sharḥ al-Muhadhdhab (volume and page) for every ruling, marked owner-cited and not independently verified, plus approval date, references, version, and approved fixtures as specified in the PRD. Engineering acceptance is not religious approval.

Keep policy execution separate from bookkeeping. Unsupported transitions and incomplete evidence produce needs review. No automatic hawl reset follows merely from a transfer or inclusion toggle. No anniversary alone establishes liability. User assertions and system inference remain distinguishable. Historical assessments retain their policy and input snapshots; later spending or corrections must not silently erase an assessed obligation or payment history.

Prototype calculations may use clearly labelled synthetic fixtures. In the synthetic-prototype build only, and behind the planning availability guard, the app may compute provisional estimates under an unapproved policy version: every result is labelled provisional and unapproved, shows the policy id, and is never presented or stored as a certified obligation (amended 2026-10-22 by product-owner decision). Any distributable build or non-provisional result requires an approved policy as above. The first ledger increment does not need calculations to demonstrate value.

### V. Simple, accessible, honest interactions

Free manual entry, manual OCR and encrypted backup/restore remain available. The Android-first capture flow discovers candidate images on open/foreground, asks before running a new scan, and auto-posts only validated entries. Unknown category alone does not block posting; ambiguous required fields, duplicates, transfers and balance-history overlap stay pending without balance effects. Preserve OCR provenance, local source images and correction/undo. Templates still require confirmation; automatic OCR posting is not human confirmation. Device biometrics/passcode lock financial records by default. Core recordkeeping works offline, without photo or notification permission, and in Thai and English. Core journeys must support VoiceOver, TalkBack, enlarged text, and non-color status cues.

Expose missing or stale information beside totals. Label selected-scope amounts “Based on the assets and amounts you selected.” Do not imply verified eligibility, uninterrupted hawl, production readiness, or proven market demand from a completed document or prototype.

## Architecture and delivery boundaries

- Separate ledger/history, valuations, capture/review, calendar conversion, policy execution, assessment/explanations, backup/restore, and reminders at their interfaces. Choose concrete packages and database design in the technical plan using current official documentation and platform feasibility evidence.
- Pro automation uses monthly native store subscriptions; Lago is out of scope. The anonymous free bulk scan is not an auto-renewing subscription trial. Restore verified access from authoritative store state; do not trust client entitlement flags. No Pro expiry may remove records or disable free manual/recovery capabilities.
- Retained web/backend code is legacy, not a delivery mandate. Reuse requires compatibility with the mobile, privacy, and policy requirements.
- Deliver feature-sized increments through specification, technical plan, implementation tasks, implementation, and verification. A ledger prototype is not the complete first production release.
- OCR, encrypted backup/restore, reporting, and Zakat planning remain required by the PRD even when deferred from the first increment. No real-data public release bypasses the PRD's recovery and security gates.
- Evaluate usability and repeat use in parallel with implementation; distinguish research targets from measured results.

## Verification and working agreements

Each feature specification defines independently verifiable user scenarios, edge cases, scope exclusions, and measurable acceptance criteria. Each technical plan maps them to implementation and checks this constitution before tasks are generated. Resolve high-impact unknowns with evidence, not implicit defaults.

For ledger changes, cover ownership, decimal precision, atomic transfers and corrections, retry idempotency, valuation ordering, and incomplete data. Validate durability and privacy on both mobile platforms. Run focused tests and applicable analyzer/build checks. Fix failures or record explicit blockers; document checks alone do not prove runtime compliance.

Keep unrelated changes intact and diffs reviewable. Keep the root `PRD.md` and `specs/PRD.md` byte-identical when changing requirements. Do not add dependencies without explicit authorization. Implementation plans must list unresolved provider, device, OS, security, and policy decisions with their acceptance gates.

## Governance

This is the engineering constitution, not an approved religious policy. Explicit newer user decisions take precedence; reconcile conflicting documents before implementation. Feature specifications refine the PRD without silently reducing its production scope. Record deviations and rationale in the relevant plan and obtain a product decision for material scope changes.

Use semantic versioning for amendments: major for incompatible principles, minor for new principles or constraints, patch for clarification. Update affected specifications and plans when principles change. This 2.0.0 replacement supersedes the former web-stack constitution; it does not reinstate removed legacy specifications or tasks.

**Version:** 4.0.0 | **Ratified:** 2026-10-04 | **Last amended:** 2026-11-19 (IV: owner al-Majmūʿ citation replaces named reviewer, owner decision 2026-11-14)

3.0.0 records the product-owner decisions for optional Supabase identity/entitlements, default app lock, native-store monthly Pro automation and consented validated OCR auto-import. It supersedes the incompatible no-network, all-free and universal OCR-confirmation constraints without changing religious-policy approval or on-device financial processing.
