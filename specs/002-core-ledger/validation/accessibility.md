# T037 / ACC-12: Thai/English accessibility acceptance protocol and evidence

**Prepared:** 2026-10-11. **Status:** protocol only. Nothing here has been run on a physical device, with a screen reader, or by a native Thai reviewer. **T037 stays open.** The `tasks.md` checkbox was not changed.

- Widget regressions for T037 belong in `apps/mobile/test/presentation/accessibility_test.dart`. That file does not exist yet; no code was written while preparing this protocol.
- The string appendix is [thai-string-review.md](thai-string-review.md): 457 keys extracted from the ARB files, ranked P0/P1/P2.
- Synthetic data only. Never install these builds on a phone that holds real financial data, and never type real balances, account numbers or bank names.

## 0. What closes T037

| Source | Requirement |
|---|---|
| ACC-12 (`checklists/acceptance.md`) | VoiceOver/TalkBack core journeys on physical devices in both languages. Maximum supported text scaling. Labelled fields and errors. Review states that do not rely on colour alone. Capture the checklist and redacted screenshots using synthetic data. |
| T037 Verify/done (`tasks.md`) | Walk all five stories, errors, unavailable recovery and deletion, using physical VoiceOver/TalkBack, maximum supported text scaling and both languages. Record devices and redacted screenshots. Done when labels, focus, error announcements, touch targets and non-colour-only states work. Pair every fix with a widget regression. |
| Constitution V; spec SC-5; FR-020 | Core journeys support VoiceOver, TalkBack, enlarged text and non-colour status cues, in Thai and English. |

**Gating checks (G).** These decide T037: screen-reader labels and roles, focus order and focus return, error announcements, touch targets, maximum text scaling without lost content, and non-colour-only states. Each must pass on both platforms in both languages.

**Supplementary checks (S).** These are switch/keyboard access, contrast measurement and reduced motion. ACC-12 does not list them, so they are recorded and triaged, not gating. **Decision D-A11Y-1:** should any S check gate T037? Until someone decides, S failures are logged as defects with a severity and do not block closure on their own.

Device-only evidence is required. Emulator, simulator and widget-test results are useful dry runs. They never substitute for the physical walkthrough (T037 says "physical VoiceOver/TalkBack").

## 1. Prerequisites and current blockers

| # | Prerequisite | State on 2026-10-11 |
|---|---|---|
| 1 | T036 done (T037 depends on it): final release packages frozen and privacy re-validated on physical devices | Open. No physical device has been used yet (`device-runbook.md`). |
| 2 | Story 5 screens: correction preview, audit history, account archive, normal confirmed dataset deletion (T033) | **Not built.** `correction_screen.dart`, `audit_screen.dart` and `dataset_settings_screen.dart` do not exist. Row S27, journey J5 and the normal-deletion part of J8 are **blocked by T033**. |
| 3 | Android: physical Pixel 6a on Android 14 (baseline). iOS: physical iPhone 11 on iOS 17 (baseline). Record exact build and patch level. | Not available, per `performance.md` and `device-runbook.md`. |
| 4 | Thai TTS voice installed. Android: Google Speech Services with the Thai voice downloaded for TalkBack. iOS: the Thai VoiceOver voice (Settings > Accessibility > VoiceOver > Speech > Languages, add Thai). | To be done on the devices. |
| 5 | Screenshot method (§8). FLAG_SECURE blanks every Android screenshot. | **Decision D-A11Y-2 needed.** |
| 6 | Native Thai review of P0 strings ([thai-string-review.md](thai-string-review.md)), so the Thai pass judges reviewed wording | Not started. |
| 7 | Tester: someone who uses TalkBack/VoiceOver fluently. Ideally a daily screen-reader user for at least one platform, plus a Thai speaker for the Thai passes. | **Decision D-A11Y-3:** who runs it? |

Use the same build for the whole walkthrough. If a fix lands, rerun the affected rows on the new build and record both builds.

## 2. Test matrix

Run the passes below on **each** platform. "Max text" means the largest setting the OS offers, not a mid value.

| Pass | Screen reader | App language | Text size | Purpose |
|---|---|---|---|---|
| P-EN-SR | On | English | Default | Labels, roles, focus and announcements, journeys J1–J8 |
| P-TH-SR | On | Thai | Default | Same, with Thai speech, in a fresh dataset using Thai account names |
| P-EN-XL | Off | English | Max | Reflow, truncation, overlap and targets, all screens |
| P-TH-XL | Off | Thai | Max | Same. Thai script is taller (stacked vowels and tone marks), so check clipping. |
| P-XL-SR | On | Thai **or** English, the other one from the previous platform | Max | Combined: journey J2 (quick expense) plus the overview |
| S-SW | Switch Access / keyboard | Either | Default | Supplementary: every control reachable and operable |
| S-CON | Off | Either | Default | Supplementary: contrast measurement, plus a grayscale pass for non-colour cues |
| S-MOT | Off | Either | Default | Supplementary: reduced motion |

**Settings to use:**

| Setting | Android 14 (Pixel 6a) | iOS 17 (iPhone 11) |
|---|---|---|
| Screen reader | Settings > Accessibility > TalkBack. Record the TalkBack version. | Settings > Accessibility > VoiceOver. |
| App language | In-app language menu (translate icon, `shell-language-menu`) on the shell screens: Overview and About. Also set the **device** language to match, because screen-reader voice and gesture hints follow the system language. Record both. | Same: in-app menu plus device language. |
| Max text | Settings > Display > Font size at maximum **and** Display size at maximum. Android 14 non-linear scaling goes up to 200%. | Settings > Accessibility > Display & Text Size > Larger Text: on, slider at the largest accessibility size. Also test Bold Text once. |
| Switch / keyboard | Switch Access with a Bluetooth keyboard or switch, or a hardware keyboard with Tab/arrow keys | Full Keyboard Access with a Bluetooth keyboard, or Switch Control |
| Contrast | Measure screenshots with a contrast checker (see §8 for how to capture). Also try Settings > Accessibility > High contrast text. | Increase Contrast; measure screenshots |
| Non-colour check | Settings > Accessibility > Color correction > Grayscale | Settings > Accessibility > Display & Text Size > Color Filters > Grayscale |
| Reduced motion | Settings > Accessibility > Remove animations | Settings > Accessibility > Motion > Reduce Motion |

Airplane mode stays on for the whole walkthrough. The app needs no network.

## 3. Synthetic fixture for the walkthrough

Enter it through the app's own UI; doing so is journey J1. English names in the English passes, Thai names in the Thai passes, so Thai TTS also reads user-entered Thai. All amounts are in THB.

| Account | Thai name | Type | Opening owned value | Selection |
|---|---|---|---|---|
| Test cash | เงินสดทดสอบ | Cash | 40,000 | Full balance |
| Test fund | กองทุนทดสอบ | Investment, kind "retirement fund" | 120,000 | Full, then Undecided (Story 1.2) |
| Test stocks | หุ้นทดสอบ | Investment | 9,000 | Full, then Undecided |
| Test joint savings | ออมทรัพย์ร่วมทดสอบ | Bank, shared: whole 100,000, share 50% | 50,000 (derived) | Excluded |

Expected overview values are taken from the spec stories and must be visible and spoken. After J1, recorded wealth is 219,000 (169,000 + 50,000 joint share). With fund and stocks undecided, the known selected subtotal is 40,000 and marked incomplete; the joint account is excluded by choice. The exact figures are not what this pass tests. It tests that the screen reader announces them with their labels and incompleteness reasons.

## 4. Generic checks (apply to every screen row in §5)

| ID | Type | Check | Pass when |
|---|---|---|---|
| L1 | G | Accessible name | Every interactive control speaks a meaningful name in the current language: no "button" alone, no "unlabelled", no raw key, no English inside a Thai pass (except user data and `iZakat`). |
| L2 | G | Role and state | Buttons, radio buttons (selected or not), checkboxes and switches (checked or not), text fields (with label and current value) and disabled state are announced correctly. |
| L3 | G | Headings | Section titles (`SectionHeading`, screen headers) are announced as headings and can be reached by heading navigation (TalkBack reading controls "Headings"; VoiceOver rotor "Headings"). |
| L4 | G | Decorative icons | Icons wrapped in `ExcludeSemantics` are not spoken; no meaning is lost because the text beside them carries it. |
| L5 | G | Amounts and dates | Amounts are spoken with their currency, and the speech is intelligible. Record exactly what is said for `40,000.00 THB` in each language: does Thai speech say "ที เอช บี"? Dates are spoken in full. Record whether Thai speech reads the Gregorian year correctly; dates use CE years in both languages (`formatDate`). |
| F1 | G | Focus order | Swipe order matches the visual reading order, top to bottom. Merged rows (`MergeSemantics`) are read as one stop. |
| F2 | G | Focus after change | After opening a screen or dialog, focus lands on its title or first element. After closing a dialog or popping back, focus returns to a sensible place, not to the top of an unrelated screen, and is never lost. |
| F3 | G | No trap | Every screen and dialog can be left with the standard back gesture or the Back/Cancel control. |
| E1 | G | Error announced | A validation or storage error is spoken when it appears, without the user having to hunt for it (live region), and again when the field is focused. |
| E2 | G | Error not colour-only | Every error has an icon and text, not just red colour. Check in grayscale. |
| T1 | G | Touch targets | Interactive elements are at least 48×48 dp (Android) or 44×44 pt (iOS). Spot-check with Accessibility Scanner (Android) and Accessibility Inspector (Xcode, iOS). |
| T2 | G | Max text reflow | At max text nothing is clipped, overlapped or truncated with an ellipsis that hides meaning. Long Thai labels wrap. Everything is reachable by vertical scrolling. Dialogs scroll. |
| C1 | G | Status not colour-only | Complete, incomplete, stale, excluded, undecided, unknown, pending and conflict states are all stated in words. Check in grayscale. |
| P1 | G | Privacy cover | When the app goes to the background and comes back, the screen reader speaks only the cover label (`privacyCoverLabel`), never balances, until content is shown again. |
| K1 | S | Switch/keyboard | Every control is reachable and operable, focus is visible, and the order is logical. |
| C2 | S | Contrast | Text at least 4.5:1 (large text 3:1). Icons, borders and focus indicators at least 3:1. Check error text on `errorContainer`, tertiary prototype notice text, disabled controls. |
| M1 | S | Motion | With reduced motion on, no essential information depends on an animation. Note whether page transitions still animate; that alone is a finding, not a failure. |

## 5. Per-screen checklist

Mark each cell: `P` pass, `F` fail (open a defect, §7), `NA` not applicable, `B` blocked. Use one copy of this table per platform. The column groups are EN-SR, TH-SR, EN-XL, TH-XL.

Screen-specific expectations come from the current code. They are **things to verify**, not claimed results. Items marked ⚠ are risks spotted while reading the code that the walkthrough must confirm or rule out.

| ID | Screen (file / route) | Reached in | Screen-specific expectations | EN-SR | TH-SR | EN-XL | TH-XL |
|---|---|---|---|---|---|---|---|
| S01 | Startup progress (`shell_screens.dart` `_Progress`) | Cold launch | The progress indicator speaks the status text ("Opening your local data…"). The visible duplicate text is excluded, so it is spoken once. | | | | |
| S02 | Welcome (`_WelcomeView`) | Fresh install | Heading "Welcome". Subtitle, local-storage notice and body are read in order. The "Start a new local ledger" button is labelled. The prototype notice card above is read as one merged block. | | | | |
| S03 | Closed (`_ClosedView`) | Background long enough to close, then return | Heading, body and "Reopen" button. | | | | |
| S04 | Unavailable / recovery (`_UnavailableView`) plus confirm dialog (`_confirmRecovery`) | J7 | Heading "Your data can't be opened right now", the reason text, and "Your existing data has not been deleted or replaced". Primary "Try again" or "Resume setup"; reset button labelled "Delete local data and start over" or "Remove leftover keys". The dialog title and the body ("permanently removes… can't be undone") are spoken before the buttons. Cancel is reachable first. **No amount or zero is ever shown or spoken.** | | | | |
| S05 | Deletion pending (`_DeletionPendingView`) | J8 (only if it can be induced; §6) | Heading "Deletion not finished", body, "Finish deleting" button, then confirm dialog. | | | | |
| S06 | Outcome notice (`_Notice`, live region) | After J7/J8 actions | "Local data was deleted." or a failure message is announced automatically. | | | | |
| S07 | Privacy cover (`PrivacyCoverView`) and reopen failure (`ForegroundFailureView`) | Background or foreground in any journey | Check P1. If reopening fails: heading "Couldn't reopen safely", body, retry and "Show recovery options". | | | | |
| S08 | About (`AboutScreen`, `/about`) | Info icon | The "About this prototype" tooltip button is labelled. Three headings; storage and scope text. | | | | |
| S09 | App bar language menu (`ShellScaffold`) | Overview or About | The translate icon speaks "Language"/"ภาษา". Menu items are announced as checked or unchecked. After switching, the screen re-reads in the new language. ⚠ The menu exists only on shell screens (Overview, About, startup states), not on editor screens; record whether that is acceptable. | | | | |
| S10 | **Overview** (`overview_screen.dart`, home) | Every journey | Heading "Overview", then "As of {date}". The wealth and selected cards each start with a heading. Amounts are spoken with currency. The complete/incomplete status is spoken in words (icon excluded). Each issue bullet is read as text. "Excluded by your choice (not an exemption ruling): …" is read. Each account row (`overview-account-*`) is **one** stop with name, balance, counted/alternative text and selection status. The exact label "Based on the assets and amounts you selected." and its Thai equivalent are spoken. ⚠ The "Updating after your latest change…" row (`overview-pending`) is not a live region, so check whether a screen-reader user learns that figures are pending. ⚠ About 11 stacked action buttons follow the cards; record how long it takes to reach "New entry" by swiping, and whether heading navigation helps. | | | | |
| S11 | Your accounts (`setup_screen.dart`, `/accounts`) | J1 | Heading. The no-verification notice is read. Each account row is labelled; the chevron icon is excluded. "Add account" button. | | | | |
| S12 | New account (`account_screen.dart`, `/accounts/new`) | J1 | Fields: name, type radio group, currency, optional kind/ticker for investments, owned amount, "Value as of" date tile (speaks "change date" hint), shared-account switch, whole value, share, "I confirm my owned amount is…" checkbox, selection mode radios, specified amount, note, Save. Errors in the live region (`account_screen.dart` line ~490) are spoken. The partial-save message is announced. | | | | |
| S13 | Selection editor (`selection_editor.dart`, `/accounts/selection`) | J1 | Title "Choice for {account}", current choice, mode radios, bounds hint "From 0 up to …", date, Save. The explanation "This is your own choice. It is not a ruling…" is read. | | | | |
| S14 | Portfolio groups (`aggregation_editor.dart`, `/groups`) | J1 (optional group) | Intro text, group rows, representation radios, mismatch message with figures, adjustment fields, Save. | | | | |
| S15 | **New entry** (`entry_screen.dart`, `/entry`) | J2 | Draft note, then type radio group (Expense selected by default), amount field with currency suffix spoken, account radio group (recent account preselected), date tile (today) with "change date" hint, optional typed-date field, category radios, note, then "Save entry", "Keep as draft", "Discard draft". ⚠ The amount error uses the field's `errorText`, while account/date errors use `ErrorLine` live regions. Check that an amount error is **announced** when it appears, not only on refocus. ⚠ "Save entry" pops back to the overview with no explicit confirmation. Record what a screen-reader user hears and whether they can tell the entry was saved. | | | | |
| S16 | Date picker (Material `showDatePicker`) | J2, J3 | Opens with the field label as help text. Day cells are labelled. Year/month switch works. In Thai, record whether the picker shows CE or BE years and whether that conflicts with the app's CE display. Cancel/OK are reachable. Focus returns to the date tile after closing. | | | | |
| S17 | Typed/pasted date and candidates (`date_confirmation.dart`) | J6 (`03/04/2026`) | "Which date do you mean?" heading. Each candidate reads its date, order and calendar (CE/BE). The "Suggested… not chosen until you pick it" text is read. "Choose the date you mean before saving" is announced if the user tries to save. | | | | |
| S18 | Drafts and templates (`templates_screen.dart`, `/templates`), template editor (`/templates/edit`) | J2 | Intro "Drafts and templates never change a balance". Draft rows with Continue/Discard. Arrived occurrences with Create draft/Dismiss. Template rows with Edit/Archive (Thai "เก็บแม่แบบ" ambiguity is in the string review). Editor: name, type, account, amount, monthly switch, day, start date, Save. | | | | |
| S19 | History (`history_screen.dart`, `/history`) | J2 | Filter headings; from/to dates; account, type and category filter chips announced as selected or not; clear filters. The income/expense summary (`history-summary`) is read with the "not included" explanation. Entry rows are merged (type · date, movements, category). "Refund or reverse" button per row. The "list was reloaded" live region is announced. ⚠ Check how "·" and ":" in `historyEntryTitle`/`historyMovement` are spoken. | | | | |
| S20 | Refund or reversal (`refund_editor.dart`, `/history/offset`) | J2 | Original summary, remaining amount, kind radios with hints, amount, account, note, Save. Error when the amount exceeds what remains. | | | | |
| S21 | Transfer (`transfer_screen.dart`, `/transfer`) | J3 | Explanation, From/To radio groups including "An account I own that is not tracked here", amount(s), fee section, paid-from account, optional rate, "Review changes", then the preview card (`transfer-preview-card`) and "Confirm transfer". ⚠ Preview lines use "→" (`previewBalance`, `previewWealth`, `previewSelected`); record how they are spoken. The same-account error is announced (J6). | | | | |
| S22 | Exchange rates (`fx_editor.dart`, `/fx`) | J3 (optional) | Intro, rate rows (in use / replaced / retired stated in words), Replace/Retire buttons, retire dialog, add-rate form. | | | | |
| S23 | Incomplete transfers (`untracked_transfer_review.dart`, `/transfers/untracked`) | J3 | Intro, row "{from} → {to}: {amount}", link-to radios, counterpart amount, rebase checkbox, reason, "Link account". | | | | |
| S24 | Update a value (`observation_screen.dart`, `/observation`) | J4 | Explanation ("not added as new money and is not income"), kind radios, account, date, recorded balance, target field, "Adjustment the app will record: +3,000.00 THB" (live region ~line 576), coverage include/exclude radios per same-day record, preview, Save. | | | | |
| S25 | Record a sale (`sale_screen.dart`, `/sale`) | J4 | Explanation, investment and proceeds-account radios, full/partial, removed value, gross/net, fee with confirm checkbox, gain note, preview, Save. | | | | |
| S26 | Review choices (`selection_review.dart`, `/selections/review`) | J4 | Intro, rows with "Not counted in the current selected subtotal", Confirm/Use full/Choose something else. | | | | |
| S27 | Correction preview, audit history, archive, dataset settings / normal deletion (T033) | J5 | **Blocked by T033: screens not built.** | B | B | B | B |

Fill in a P-XL-SR column for S10 and S15 (§2), and S checks per screen on the S passes.

## 6. Journeys (walk in this order on each platform)

Each journey lists the screens it covers, so every S-row above is visited at least once.

| ID | Journey (spec story) | Steps (synthetic) | Screens |
|---|---|---|---|
| J1 | Story 1: set up accounts and see what I selected | Fresh install, then Welcome and "Start a new local ledger". Add Test cash 40,000 (Full), Test fund 120,000 (retirement fund), Test stocks 9,000, each Full. The overview should show wealth 169,000 and selected 169,000. Change fund and stocks to "Not decided yet": known selected subtotal 40,000, incomplete. Add Test joint savings: whole 100,000 at a 50% share, confirm the derived 50,000, Excluded. Optional: create a portfolio group. | S01, S02, S10, S11, S12, S13, (S14) |
| J2 | Story 2: record income and expenses quickly | From the overview, New entry: Income 300,000 to Test cash (cash 340,000). New entry: Expense 200 from Test cash (339,800). Open History and filter by type Expense. On a 1,000 expense, refund 200 (net expense 800). Create a monthly template, create a draft from it, discard it. | S10, S15, S16, S18, S19, S20 |
| J3 | Story 3: DCA transfer without duplicate spending | Transfer 5,000 Test cash → Test fund with a 50 fee paid from cash. Review the preview, then confirm. Then transfer 1,000 to "An account I own that is not tracked here" and open Incomplete transfers. Optional: add a dated USD rate. | S21, S22, S23, S10 |
| J4 | Story 4: update values and reconcile | Update a value on Test fund to a target 3,000 above its recorded balance (the spec's 125,000 → 128,000 pattern) and hear "+3,000". Make a same-day transfer so the coverage question appears, and answer it. Record a partial sale. Open Review choices after a balance change makes a specified amount stale (set the fund to a specified 80,000 first). | S24, S25, S26, S10 |
| J5 | Story 5: correct mistakes without losing history | Correct and void an expense, view the audit history, archive an account, and use normal confirmed dataset deletion. | **S27: blocked by T033** |
| J6 | Errors | New entry with an empty amount; with `12.345` (too many decimals for THB); with `0`. Paste `03/04/2026` and try to save without choosing. Pick a future date. Transfer with the same From and To. Specified amount above the owned value. Owned-amount checkbox not ticked. | S12, S13, S15, S17, S21 |
| J7 | Unavailable recovery (release build) | Induce an unavailable state with the device runbook's procedures. **iOS:** B7 (delete the app, reinstall; the Keychain survives, giving an orphan key or unavailable state). **Android:** A6 (reinstall/orphan states) or A5 (locked key before first unlock, giving "Secure storage is locked…"). Walk the screen, retry, then the confirmed reset dialog, cancel once, then confirm. Hear the outcome notice. | S04, S06, S07, S02 |
| J8 | Deletion | **Recovery deletion:** the confirmed reset in J7 is the only deletion UI that exists today. **Deletion pending:** this screen appears only after an interrupted confirmed deletion. Use the deletion probe from the runbook if it can stop between boundaries on device; otherwise record S05 as "not inducible on release build" and cover it with a widget-test regression. **Normal confirmed deletion from settings:** blocked by T033. | S04, S05, S06 |
| J9 | Privacy and lifecycle | In any journey with balances on screen: background the app, open the app switcher, return. With the screen reader on, check what is spoken. | S07 |

## 7. Pass/fail criteria and defect handling

**Per check.** A G check passes on a screen only when it passes in all four of EN-SR, TH-SR, EN-XL and TH-XL on that platform (or NA with a reason).

**T037 passes** only when all of these hold:
1. Every screen row S01–S27 has G checks passing on **both** physical platforms. S27, J5 and the normal deletion part of J8 are currently `B`, so **T037 cannot pass until T033 is built** and its screens are walked.
2. Journeys J1–J9 can be completed end to end with the screen reader alone (no sighted help), in both languages, on both platforms.
3. At max text, every journey completes with no content lost (T2).
4. All P0 Thai strings have a native-review verdict (appendix). Changed strings are re-walked.
5. Every fix made during T037 has a paired widget regression in `test/presentation/accessibility_test.dart`, and the affected rows were rerun on a rebuilt package.
6. Evidence (§9) is recorded, with screenshots per the method chosen in D-A11Y-2.

**Severity** for logging:
- **Blocker:** a journey cannot be completed with the screen reader or at max text; a status or error is unspoken; meaning is wrong (for example, Thai text implying zakat eligibility or that an exclusion is an exemption); content is spoken while the privacy cover is up.
- **Major:** completable but misleading or very slow (wrong role, focus lost after a dialog, unlabelled control with an inferable purpose).
- **Minor:** cosmetic or verbose.

Any G-check failure of any severity keeps T037 open until it is fixed and rerun. S-check defects follow D-A11Y-1.

**Defect log**, copied per finding:

| Defect ID | Screen/journey | Platform / OS | Language | Pass | Check ID | Observed (exact speech or behaviour) | Expected | Severity | Owner task | Fix commit | Regression test | Rerun result |
|---|---|---|---|---|---|---|---|---|---|---|---|---|

**Candidate host regressions** for `accessibility_test.dart`. These can be written now; they do not replace device evidence. For each built screen (S01–S26), in English and Thai:
- `expectLater(tester, meetsGuideline(androidTapTargetGuideline))`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline` and `textContrastGuideline`;
- render at `textScaleFactorTestValue` 2.0 and 3.0 and assert no overflow exceptions;
- headers flagged (`isSemantics(isHeader: true)`);
- live regions on `ErrorLine`/`FeedbackList`/notices.

`app_test.dart` and `overview_test.dart` already cover some of this for shell and overview screens.

## 8. Screenshots under FLAG_SECURE: decision D-A11Y-2

**Fact.** `MainActivity.kt` sets `FLAG_SECURE` unconditionally, before `super.onCreate`, in **every** build mode (debug, profile and release). On Android this makes all of the following black: screenshots, `adb shell screencap`/`screenrecord`, the recents thumbnail, and casting or mirroring to non-secure displays (scrcpy, projectors). TalkBack itself is not affected. `storage-spike.md` already notes the trade-off: "ACC-12 screenshots of a release build will be black". iOS does not block foreground screenshots or screen recording. The iOS cover (`AppDelegate.swift`) appears only when the scene resigns active, so starting a recording from Control Center shows the cover until you return to the app.

ACC-12 requires "redacted screenshots using synthetic data", so a written checklist alone does not meet it.

| Option | How | Pros | Cons |
|---|---|---|---|
| **A. Debug/profile capture build on Android** | Add a build-time switch (for example a debug/profile-only manifest placeholder or `BuildConfig.DEBUG` check) that skips `FLAG_SECURE` only in non-release builds. Capture Android screenshots from that build. Release behaviour is proven separately by T036 (`dumpsys window` shows `SECURE` on the release APK). | Clean, native screenshots; also allows screen recording for T039 | **Code change**, needs approval and an owner (presentation/platform code is outside this task). The accessibility evidence then comes from a non-release build. Semantics are identical, but say so in the evidence. Risk of a misconfigured switch leaking into release, so add a release-APK check. |
| **B. Release build, external camera** | Photograph the phone screen with a second device on a stand; crop to the screen | No code change; exercises the exact release package | Lower quality; glare; the camera roll of the second device must be handled as evidence (synthetic only, no faces) |
| **C. iOS native screenshots** | Side + volume buttons on iPhone 11 | Native and simple | iOS only; Android still needs A or B |
| D. Manual only (no screenshots) | Written verdicts only | Nothing to manage | **Does not satisfy ACC-12** without an acceptance change, which would be a product decision |

**Proposal (for decision, not adopted):** C for iOS. On Android, B with no code change, or A if the team approves a non-release capture switch, which is also useful for T039 session recording.

**Redaction and storage.** The data is synthetic, but before keeping any image:
- crop or blur the status bar (carrier, notifications, time if identifying);
- check that no notification, keyboard suggestion or account avatar of a real person is visible;
- keep the language visible.

Store images under `${IZK_EVIDENCE_ROOT:-$HOME/izakat-device-evidence}/<UTC>-a11y-<platform>/`, outside the repository, as the runbook requires. Record file names and SHA-256 hashes in §9. **Decision D-A11Y-4:** should a curated, redacted set be committed to the repository (for example `validation/evidence/a11y/`)? The device runbook currently forbids committing screenshots that show content.

## 9. Evidence template (one block per platform session)

```
### Session <platform>-<n>
- Date (UTC):
- Tester role (screen-reader experience; Thai speaker yes/no):
- Device role / model / OS build and patch:
- Screen reader + version; TTS engine and voice (EN, TH):
- Device language / app language:
- Text size setting (exact) / display size / bold text:
- Build mode, version, package SHA-256 / IPA build; git commit:
- Screenshot method (D-A11Y-2 option) and evidence folder name:
- Airplane mode: on/off.  Battery / thermal (optional):
- Passes run: P-EN-SR / P-TH-SR / P-EN-XL / P-TH-XL / P-XL-SR / S-SW / S-CON / S-MOT
```

| Screen or journey | Check IDs | Verdict P/F/NA/B | Exact speech or observation (synthetic only) | Screenshot file + SHA-256 | Defect ID |
|---|---|---|---|---|---|

**Speech transcript samples to record verbatim** (one per language per platform):
- the overview wealth card;
- one account row;
- the selected card with the incomplete status;
- the entry amount error for `12.345`;
- the ambiguous-date candidate;
- the transfer preview line containing "→";
- the unavailable screen;
- the privacy cover.

**Summary per platform:** count of P/F/B per check ID; open defects by severity; Thai review status (P0 reviewed: n/83).

## 10. Open decisions (T037)

| ID | Decision | Options | Needed before |
|---|---|---|---|
| D-A11Y-1 | Do switch/keyboard, contrast and reduced-motion checks gate T037? | Gate / record-only (current default) | Walkthrough start |
| D-A11Y-2 | Android screenshot method under FLAG_SECURE | A (debug/profile capture switch: code change + approval) / B (external camera) / D (needs acceptance change) | Walkthrough start |
| D-A11Y-3 | Who performs the walkthrough? | Experienced screen-reader user (recommended), Thai speaker for TH passes | Scheduling |
| D-A11Y-4 | Commit a curated redacted screenshot set, or keep everything outside the repository with hashes? | In repo / outside only (runbook default) | First capture |
| D-A11Y-5 | Thai reviewer (role) and time box; who applies ARB changes, given that another agent owns presentation code | — | Before T039 sessions (P0) |
| D-A11Y-6 | Is CE-year display in Thai, and `THB` instead of `บาท`, acceptable? These are product/localization choices, not ARB fixes. | Keep / change formatting (code) | Thai review |
