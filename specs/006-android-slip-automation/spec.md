# 006 — Android slip automation and identity

**Status** · Android selected-folder scanning and review are implemented. The automatic posting path requires a validated bank layout and a proven account and direction. Production currently sends scanned slips to review because no bank-specific posting route has been validated.
**Authority:** Product-owner decisions of 2026-11-08 and 2026-11-17, synchronized PRD v1.4, constitution v3.0.0.
**Target:** `apps/mobile` (Flutter), Android first and iOS afterward. The retained web/backend stack is not the mobile implementation.

## Confirmed scope

| Area | Approved behavior |
|---|---|
| Financial storage | Encrypted on-device ledger, OCR, calculations and backup/restore; no financial cloud synchronization |
| Supabase | Anonymous Auth when online; optional upgrade to email-code identity; public reference providers (gold price) remain a separate selection outside this Supabase project |
| Offline start | Local guest mode works if anonymous sign-in fails or no network is available; no verified account needed |
| App lock | Device biometrics with device-passcode fallback, enabled by default, separate from Supabase sign-in |
| First milestone | A complete Android daily-money workflow including automatic slip reading, editing, transfers and recovery |
| Inputs | Images only; Thai bank-transfer and fiat e-wallet e-slips saved to the gallery, targeting KBank, SCB, Krungthai, Bangkok Bank, ttb, GSB, TrueMoney and PaoTung. Target names do not establish tested support |
| Discovery | Filename/folder metadata selects candidates from authorized images; broad image access is conditional, with selected-folder and manual gallery/camera import fallback. Support Android image sharing as a platform input where implemented |
| When to scan | Setting **Read slips automatically**, on by default. On: when the unlocked app opens or returns to the foreground and new candidates exist, start local OCR and show a small **Reading N new slips** status. Off: ask **New slips found. Scan now?** with **Scan now / Not now**. No new candidates means no status or prompt. **Scan now** is always available |
| First scan | All matching accessible images, newest first; progress, pause/resume, and a responsive ledger while local OCR runs |
| Later scans | New/changed candidates with durable deduplication; OCR runs only while the app is open, never while it is closed |
| Posting | Validated entries auto-post to the ordinary transaction list and affect balances without per-slip confirmation |
| Categories | Auto-categorize from known merchants and the user's previous choices; use **Unknown** when only category is uncertain. No fabricated amount, date, account or direction |
| Pending entries | Uncertain required fields, suspected duplicates, ambiguous transfers or historical balance overlap remain visible but do not affect balances until resolved |
| Corrections | Retain source images locally and distinguish OCR provenance from user confirmation. Normal editor supports corrections/undo and auditable recomputation |
| Pricing | Everything is free, including automatic and bulk scanning. No paid tier, store billing, scan allowance or entitlement in this feature |
| Religious policy | PRD §3 governs (owner-cited al-Majmūʿ rulings). Auto-import does not by itself certify continuity, eligibility or an obligation |

History: the owner first discussed universal review/batch confirmation, then replaced it with normal-list auto-import and review only for uncertainty (2026-11-08). The owner then required a scan prompt on every app open (2026-11-08), and later replaced that with automatic reading by default plus an ask-first setting (2026-11-17). The latest decision governs. Image access permission is an OS choice; the automatic-reading setting is explained during onboarding.

## User journeys

1. **Start locally:** open, establish the default device lock, create accounts with current balances and use the ledger. When online, establish anonymous identity without uploading local financial information. Auth outages leave local functionality usable.
2. **Manual capture:** select/share/photograph an image, request OCR, and use the normal transaction editor. Apply the same validated posting boundary.
3. **First bulk scan:** during onboarding the user grants image access and chooses/authorizes locations; the newest-first queue starts. Show progress; pause/resume and process interruption never duplicate ledger writes.
4. **Returning user:** after unlock/open or foreground, discovery finds new candidates. With automatic reading on, OCR starts and a **Reading N new slips** status shows while the user keeps working. With it off, **Not now** starts no OCR and makes no ledger changes; **Scan now** starts processing.
5. **Normal transaction list:** show imported/auto-categorized, Unknown-category and pending items with clear source/status cues. Pending items are excluded from balances. Successful entries need no separate review-inbox step. Corrections and void/undo preserve history and recompute affected local projections.
6. **Upgrade:** email code upgrades the current anonymous identity; handle existing-email conflicts explicitly. No automatic merge, delete or cloud upload of the local financial profile.
7. **Offline use and reinstall:** all features work offline. Signing in on another installation recovers identity only, not local financial data; encrypted backup/restore is separate.

## Acceptance criteria

- AC01: Airplane-mode first launch and an Auth service failure permit local guest bookkeeping; no verified-email screen blocks use.
- AC02: Anonymous-to-email OTP upgrade keeps the same identity. Existing-email conflict cannot silently transfer ledger ownership.
- AC03: Device authentication gates access by default; passcode fallback, cancellation, background/foreground cover and interruption are tested. The no-device-credential behavior must be settled before real-data use.
- AC04: Network inspection permits only necessary identity and public reference (gold price) requests; no image, OCR text, local financial identifier, amount, date or ledger/assessment payload leaves the device.
- AC05: Image access denial, partial grants, selection changes and revocation do not break manual tracking or read inaccessible locations. The app does not request MANAGE_EXTERNAL_STORAGE for image-slip discovery.
- AC06: Candidate discovery itself writes no financial record. No candidates means no status or prompt. With automatic reading on, OCR starts on open/foreground without a prompt; with it off, **Not now** starts no OCR/posting. OCR never runs while the app is closed.
- AC07: Before enabling bulk discovery, freeze a versioned candidate-rule manifest and fixture library with expected included/excluded image IDs and order. First scan enumerates every matching accessible image under that manifest, processes newest first, remains responsive and resumes its queue after interruption without duplicate entries.
- AC08: Rescans of identical bytes, moved files, edited images, restored datasets and paired transfer slips are evaluated by durable fingerprint/reference logic; uncertain matches remain pending rather than merged or posted twice.
- AC09: A complete validated slip auto-posts exactly once through existing atomic ledger commands. Category-only uncertainty posts as **Unknown**; missing/uncertain required fields or unknown ownership/direction stay pending with no balance change.
- AC10: The supported validation policy is measured per provider/layout against held-out samples, including wrong amount/date and adversarial high-confidence OCR outputs. Filename matches and a raw OCR confidence score alone cannot authorize posting.
- AC11: Historical import overlapping opening balances, manual transactions, or own-account transfer pairs does not double-count wealth/cash flow. Unresolved coverage stays pending and is explained.
- AC12: Source image links, validation/template version, import status and user corrections survive backup/restore and crashes. Undo affects only the imported operation/history and never removes the original gallery photo implicitly.
- AC13: Turning **Read slips automatically** off and on takes effect on the next open/foreground; turning it off mid-scan pauses the queue without duplicate or lost entries.
- AC14: Full Android core journey covers ledger, source/account mapping, automatic reading and the ask-first setting, auto-post/pending correction, lock, backup/restore and offline recovery. iOS has equivalent core acceptance before its release. Native Thai/accessibility, signing, privacy and religious-policy gates remain explicit.

## Implementation boundaries and open decisions

No code, SDK/package installation, Supabase schema, authentication configuration or real-data migration is created by this specification. Existing 002–005 code remains the baseline until implementation reconciles its contracts and tests.

Decisions requiring implementation evidence:

- Concrete Flutter/native adapters for Auth, app lock and image discovery/incoming share; required dependency additions need explicit authorization.
- Consent-based test corpus, actual bank/wallet directory/filename conventions, supported layouts, validated field thresholds and error bounds; generic OCR success is insufficient.
- Account/transfer mapping UX and historical opening-balance boundary behavior before enabling auto-post.
- Identity lifecycle across reinstall, account conflict, upgrade, interruption and restore; no unapproved device fingerprinting or silent analytics.
- Device lock behavior when the device has no passcode/biometrics; re-lock timing and safe recovery.
- Photo permission eligibility on Google Play, selected-folder fallback reach, disclosure of network metadata, and device evidence.

## Official references

- [Supabase anonymous conversion](https://supabase.com/docs/guides/auth/auth-anonymous#convert-an-anonymous-user-to-a-permanent-user): upgrade the active identity; do not accidentally create another user.
- [Passwordless email](https://supabase.com/docs/guides/auth/auth-email-passwordless) and [Flutter OTP verification](https://supabase.com/docs/reference/dart/auth-verifyotp): email upgrade and later email login are distinct flows.
- [Android media access](https://developer.android.com/training/data-storage/shared/media), [partial photo access](https://developer.android.com/about/versions/14/changes/partial-photo-video-access), [Play photo-permission policy](https://support.google.com/googleplay/android-developer/answer/16935362).

References were checked during this session; they are implementation inputs, not proof that integrations or store approvals exist.
