# Feature Specification: Daily-use UI rebuild

**Feature Branch**: `009-daily-use-ui`
**Created**: 2026-11-19
**Status**: Draft
**Input**: User description: "Daily-use UI rebuild per PRD v1.4 §2/§2A (MeowJot-style): Home with total money and Hawl status then a day-by-day timeline; calculator-keypad entry with icon categories; onboarding with disclaimer, opening balances, last Zakat payout date, Hijri date check and slip setting; Zakat screen; theme colors from the owner's Figma kit."

**Authority**: PRD v1.4 (§2 decision table, §2A, §3, FR-04 to FR-11), owner decisions 2026-11-17 and 2026-11-18, constitution v4.0.0. Where 002–005 screens disagree with this spec, this spec governs the UI; ledger, capture and Zakat rules stay in their own specs.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See my money and Hawl at a glance (Priority: P1)

The user opens the app and immediately sees total money across all accounts and where the Hawl stands (running, days left, due, or below nisab), then today's and earlier days' movements grouped by day.

**Why this priority**: This is the app's identity (Zakat status of personal money plus a daily tracker). Every other story feeds this screen.

**Independent Test**: Seed accounts and movements; open the app; the top card shows the correct total and Hawl status, and the timeline lists each day with its movements and day total.

**Acceptance Scenarios**:

1. **Given** cash 5,000 and a bank account 120,000, **When** the user opens Home, **Then** total money shows 125,000.00 THB and each account's balance is one tap away.
2. **Given** a running Hawl with 40 days left, **When** Home opens, **Then** the status card says the Hawl is running with 40 days left and the Islamic and Gregorian due dates.
3. **Given** money below nisab, **When** Home opens, **Then** the card says money is below nisab and no Hawl is running, without alarm wording.
4. **Given** movements on three days, **When** the user scrolls, **Then** days appear newest first, each with a date header (Gregorian and Islamic) and the day's in/out totals.
5. **Given** debts or credit-card balances exist, **When** Home opens, **Then** they appear in a separate section and are not subtracted from total money.

---

### User Story 2 - Record a movement in seconds (Priority: P1)

The user taps one add button, types the amount on a large calculator keypad, picks a category icon (or accepts the suggested one), and saves.

**Why this priority**: Daily recording is what keeps balances, and therefore the Hawl, correct. Balances come from recorded movements, with no periodic check-in.

**Independent Test**: From Home, record a 120 THB food expense from cash in at most 3 taps after typing the amount; it appears in today's group and cash drops by 120.

**Acceptance Scenarios**:

1. **Given** the keypad, **When** the user types `100+20`, **Then** the amount shows 120.00 before saving.
2. **Given** the user has saved "Food" for a merchant before, **When** a new entry for the same merchant opens, **Then** "Food" is preselected and can be changed.
3. **Given** an entry, **When** the user adds tags, **Then** tags are saved and shown on the timeline row.
4. **Given** a transfer between own accounts, **When** saved, **Then** total money is unchanged and both accounts update.
5. **Given** a saved entry, **When** the user edits or deletes it, **Then** balances and Hawl status update and history keeps the correction.

---

### User Story 3 - Set up once, correctly (Priority: P1)

A new user goes through a short onboarding: one-time disclaimer, accounts with opening balances, the date of their last Zakat payout (or none), an Islamic-date check, and the slip-reading setting.

**Why this priority**: Hawl and balances are only meaningful if the starting point is right.

**Independent Test**: Fresh install; complete onboarding in under 3 minutes; Home shows the entered balances and a Hawl starting on the entered payout date (or today).

**Acceptance Scenarios**:

1. **Given** first launch, **When** onboarding starts, **Then** the disclaimer is shown once and needs one acknowledgement; it is not shown again.
2. **Given** the payout question, **When** the user enters a date, **Then** the Hawl starts from that date; **When** the user picks "I haven't paid before / don't remember", **Then** the Hawl starts today if money is at or above nisab.
3. **Given** any onboarding or Zakat text, **Then** no text says or implies "Zakat every Ramadan".
4. **Given** the Islamic-date step, **When** it shows "Today in the Islamic calendar: …", **Then** the user can choose One day earlier, Matches, or One day later (up to two days either way), and the effect on the due date shows immediately.
5. **Given** the slip step, **Then** "Read slips automatically" is on by default and can be turned off, with a one-line explanation of each choice.
6. **Given** onboarding is interrupted, **When** the app reopens, **Then** it resumes at the same step without losing entered data.

---

### User Story 4 - Understand my Zakat (Priority: P2)

The user opens the Zakat screen to see Hawl progress, due date, nisab (85 g gold at the downloaded Thai gold price, with its date), the money base, the estimated Zakat at 2.5%, and a small disclaimer line.

**Why this priority**: Home shows the summary; this screen explains it.

**Independent Test**: With seeded data and a known gold price, every number on the screen matches the Zakat services' output.

**Acceptance Scenarios**:

1. **Given** a gold price downloaded today, **Then** nisab shows the THB value, the gram basis and the price date.
2. **Given** the gold price is stale or missing, **Then** the screen says so plainly and does not show a fresh-looking value.
3. **Given** debts, **Then** they are listed under "Not deducted" and the base is unchanged.
4. **Given** Zakat is due, **Then** the screen offers to record the payout, which starts a new Hawl.
5. **Given** the screen, **Then** exactly one small disclaimer line is visible, and Islamic-date settings are reachable from it.

---

### User Story 5 - Slips appear without effort (Priority: P2)

When the app opens with new slip images and automatic reading on, a small "Reading N new slips" status shows, and validated slips land in the timeline marked as from a slip; uncertain ones show as pending and do not change balances.

**Why this priority**: Depends on feature 006 for discovery and reading; this story is only its UI.

**Independent Test**: With fake discovery returning two slips (one valid, one uncertain), the timeline shows one posted slip row and one pending row; balance changes once.

**Acceptance Scenarios**:

1. **Given** automatic reading off and new slips found, **Then** the app asks "New slips found. Scan now?" with Scan now / Not now.
2. **Given** a pending slip, **When** the user resolves it, **Then** it posts once and balances update.

---

### User Story 6 - Later slices (Priority: P3)

Budgets, reports, streak, home-screen widget and credit-card statement import follow PRD FR-11. Each ships as its own slice after stories 1–5 and gets its own acceptance scenarios in planning.

### Edge Cases

- No accounts yet: Home shows an empty state that leads to adding an account, not a zero total.
- Very large or negative balances (overdrawn account): shown correctly with sign; total money may be below zero.
- Movement dated in the past before the Hawl start: Hawl status recomputes and the user is told if the Hawl changed.
- Gold price download fails for days: Hawl status shows "needs a current gold price" rather than guessing.
- Islamic date shift changed after a Hawl started: due date recomputes and the user is notified.
- Offline: everything except the gold price and Islamic-date download works.
- Thai and English: every screen fits both languages without clipping at large text sizes.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Home MUST show total money (sum of cash, bank, e-wallet and user-valued investment accounts, THB) and the Hawl status card above a day-by-day timeline.
- **FR-002**: The Hawl status card MUST show one of: running (days left and due date in Islamic and Gregorian calendars), due, below nisab, or needs information, each with a plain one-line explanation.
- **FR-003**: Debts and credit-card balances MUST be shown separately and MUST NOT reduce total money or the Zakat base.
- **FR-004**: The timeline MUST group movements by day, newest first, with per-day in/out totals and show source cues (manual, slip, pending).
- **FR-005**: Entry MUST use a calculator keypad supporting + − × ÷, a category icon grid, optional tags, account, date and note, and save in one tap.
- **FR-006**: The app MUST suggest a category from the user's previous choices for the same merchant or description; the user can always change it.
- **FR-007**: Onboarding MUST contain, in order: disclaimer (shown once), accounts with opening balances, last Zakat payout date (or "none"), Islamic-date check, slip-reading setting. It MUST be resumable.
- **FR-008**: No screen, notification or onboarding text MAY state or imply that Zakat is due every Ramadan.
- **FR-009**: The Islamic-date setting MUST show today's Islamic date with One day earlier / Matches / One day later (range −2..+2) and preview the due date change before leaving the screen; it MUST be reachable from onboarding and Zakat settings.
- **FR-010**: The Zakat screen MUST show Hawl progress, due date, nisab (85 g gold, THB value, price date), base, estimated Zakat at 2.5%, debts under "Not deducted", and one small disclaimer line.
- **FR-011**: Recording a Zakat payout MUST start a new Hawl from the payout date.
- **FR-012**: The app MUST show due reminders 30 and 7 days before and on the due day (PRD FR-08); the UI MUST let the user turn them off.
- **FR-013**: The UI MUST use one theme defined by color tokens taken from the owner's chosen Figma kit (see Assumptions) for primary, text, secondary text, border, surface and background, plus semantic income/spending/warning colors that meet WCAG AA contrast.
- **FR-014**: All screens MUST be available in Thai and English, support large text, and have screen-reader labels.
- **FR-015**: Everything is free and THB only; the UI MUST NOT show paid tiers, upgrade prompts or currency pickers.
- **FR-016**: The UI MUST read and write through the existing ledger, capture and Zakat services; it MUST NOT compute balances or Hawl itself.

### Key Entities

- **Account**: name, type (cash, bank, e-wallet, investment, debt, credit card), opening balance and date, current balance.
- **Movement**: amount, direction (in, out, transfer), account(s), date, category, tags, note, source (manual, slip, statement), status (posted, pending).
- **Category**: name, icon, color, user-defined or built-in.
- **Hawl**: start date, source of start (payout date, today, reset after below nisab), status, due date, Islamic-date source and shift.
- **Zakat payout**: date, amount, linked Hawl.
- **App settings**: language, read slips automatically, Islamic-date shift, reminders on/off, disclaimer acknowledged.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A new user finishes onboarding in under 3 minutes in moderated tests (5 users, median).
- **SC-002**: Recording a manual expense takes under 10 seconds from Home for 4 of 5 test users.
- **SC-003**: Home shows total money and Hawl status within 1 second of unlock on the reference Android device.
- **SC-004**: Every number on Home and the Zakat screen matches the underlying services in automated checks (0 mismatches across seeded scenarios).
- **SC-005**: 0 occurrences of "every Ramadan" wording in any shipped string (automated string check).
- **SC-006**: All text/background pairs meet WCAG AA contrast; no clipping at 200% text size in Thai and English screenshots.
- **SC-007**: Side-by-side review with the MeowJot reference screens: owner agrees Home, entry and timeline are "on the same page" before release.

## Assumptions

- **Theme**: the owner chose colors from the Figma Community file "Online Groceries App UI" (file `o5BSzSNhEbMLNh0Moj3yIL`, node `1:2`). The Figma connection had no access on 2026-11-19; the owner supplied a screenshot of the kit the same day, which confirms the palette below by eye. Exact hex values still need a check against the file (duplicate to drafts or export styles). Palette: primary green `#53B175` (buttons, active tab, add buttons, splash), text `#181725`, secondary text `#7C7C7C`, border `#E2E2E2`, input/search fill `#F2F3F2`, background `#FFFFFF`, and pastel category tints with matching borders (green, orange, red, purple, yellow, blue; kit values approximately `#53B175`, `#F8A44C`, `#F7A593`, `#D3B0E0`, `#FDE598`, `#B7DFF5` at about 10–25% opacity) for the category icon grid. Style cues taken with the colors: rounded cards and full-width rounded primary buttons. Only colors and these cues are taken from the kit, not its layout, icons, imagery or brand.
- Layout and flow follow the MeowJot reference screens in `meawjot-screens/` and PRD §2A; no MeowJot assets, names or artwork are copied.
- Ledger, capture, Zakat policy and planning services from 002–005 are reused; missing service capabilities (tags, category suggestion, payout-starts-Hawl, Hijri download/shift) are added in those layers during planning.
- Slip discovery and reading come from feature 006; this spec covers only their on-screen presence.
- Android first; iOS gets the same screens later.
- Religious rulings remain owner-cited per PRD §3; amounts stay labelled as estimates until every ruling is cited.
