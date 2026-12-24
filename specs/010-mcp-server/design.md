# 010 — iZakat MCP server: design

- **Status:** draft for owner approval (2026-12-19); revised after an internal builder check and a Codex review the same day
- **Decided by owner:** local server first, hosted server later (2026-12-19)
- **Parked by owner (2026-12-19):** plan only, no build. The app reaches production grade first; revisit this document then, and re-check it against the code and PRD of that day.
- **Everything else in this document is a proposal** unless marked "owner decision".

## 1. Intent

Some users keep their money records in Google Sheets, Excel or local files and
work through an AI assistant (Claude, ChatGPT, and others) instead of opening an
app. They should be able to get the same nisab, hawl and Zakat answers the
iZakat app gives, computed by the iZakat engine, without moving their records
into the app.

The assistant reads the user's records through its own, separately authorized
integrations. It then calls an iZakat MCP server, which runs the calculation and
returns a traceable result with policy references. The assistant never does the
Zakat arithmetic itself.

The mobile app and the MCP server use one engine. The MCP server is a thin
integration layer: it translates MCP calls into engine calls and engine results
into MCP responses. It contains no Zakat rules.

## 2. Goals, non-goals, anti-goals

**Goals**

1. One engine package used by the mobile app and by the MCP server.
2. A local MCP server a user can install and use with a desktop AI client, with
   no account and no network traffic.
3. Results that state which policy version, which rules, and which inputs
   produced them.
4. A path to a hosted, metered server that does not require redesigning the
   tools.

**Non-goals**

- Reading Sheets, Excel or bank data. The assistant's own connectors do that.
- Deciding whether an asset is zakatable. The PRD says user selection is not a
  religious ruling and no asset verification is done. The "wealth eligibility
  assessment" in the original request becomes: tell the assistant which account
  types are supported and what is "outside this assessment", and let the user
  choose inclusion per account.
- Fetching gold prices in phase 1. The caller supplies dated prices (see §6).
- Other schools of fiqh, or reporting currencies other than THB.
- Storing any user data in phase 1.
- Reminders and notifications. The server cannot wake the assistant.

**Anti-goals** (a build that does any of these has failed, even if it works)

- A second implementation of any Zakat rule, in any language, including "small
  helper" arithmetic inside the server.
- A result presented as a fatwa, a certified obligation, or "authoritative"
  while the policy is unapproved.
- Floating-point money.
- A hosted server that logs or stores amounts, dates, or account names.

## 3. What exists today

- The engine is Dart, in `apps/mobile/lib/features/zakat/domain/` (about 2,800
  lines): `hawl_evaluator.dart` (`evaluatePolicy(PolicyInput) →
  PolicyEvaluation`), `policy_input.dart`, `policy_result.dart`,
  `policy_version.dart`, `hijri_calendar.dart`, `benchmark.dart`,
  `selected_base.dart`, `zakat_estimate.dart`.
- It depends on `lib/core/money/`, `lib/core/time/effective_date.dart`, and
  `lib/features/ledger/domain/selections.dart` (which imports `accounts.dart`
  and `ledger_models.dart`). None of these import Flutter or `dart:io`.
- The engine does not take "a balance". It replays a dated history: accounts,
  movements, per-account inclusion selections, dated gold prices, FX rates, and
  at most one user assertion about the hawl start. It returns a status
  (`belowNisab`, `hawlRunning`, `dueProvisional`, `needsReview`), evidence
  quality, review reasons, hawl start and anniversary as Gregorian and Hijri
  dates, a timeline, assessments, and the Zakat estimate.
- The only policy version is `provisional-2026.1`, status UNAPPROVED. Its rules
  (NIS-01 … RES-03) are written in
  `specs/003-zakat-policy/policy/provisional-2026.1.md`. PRD §3 says no
  production calculation is enabled until every ruling has an owner-recorded
  al-Majmūʿ citation.
- `specs/003-zakat-policy/policy/fixtures.json` (schema
  `izakat.policy-fixtures/1`) already expresses engine inputs and expected
  results as JSON, except user start assertions: every fixture has
  `"assertions": []`, so that input has no JSON shape yet. The fixture shape
  also has no field for a restricted or disputed account, or for a
  user-specified inclusion amount, both of which `PolicyInput` supports.
  `apps/mobile/test/zakat/support/fixture_loader.dart` (735 lines) parses the
  JSON into `PolicyInput`. It is test-only, uses `flutter_test` and `dart:io`,
  and mixes parsing with `expect` calls, with no error path.
- Nothing encodes a `PolicyResult` as JSON, and the engine does not report
  which rule IDs applied to a result. Rule lists exist only per fixture, written
  by hand.
- `apps/backend/src/services/` holds an older TypeScript calculation (about 480
  lines). The PRD says it is not the target architecture. It is not a source of
  truth and the MCP server must not use it.
- The PRD currently excludes remote financial processing, subscriptions, and
  any financial-record server API, and promises that no financial payload
  leaves the device.

## 4. Approaches considered

| Approach | What it gives | What it costs |
|---|---|---|
| **A. Local first, hosted later** (owner decision) | Ships without breaking the privacy promise. Proves the tool shapes on real assistants before any server, account or billing work. Hosted server reuses the same tools. | No ChatGPT web support and no revenue until phase 2. |
| B. Hosted from the start | ChatGPT and claude.ai support, metering and subscriptions immediately. | User figures pass through our server from day one. Needs a PRD privacy and pricing revision, OAuth, billing and operations before anything is learned. Blocked anyway by the unapproved policy. |
| C. Local only | Smallest build. | Drops metering, subscriptions and web assistants for good. |

A second axis was the server language. A TypeScript or Python server would have
the largest MCP SDK ecosystem, but would need the engine ported or wrapped
across a process boundary, which is a second implementation or a fragile bridge.
The server is therefore Dart, using the official `dart_mcp` package (0.5.2 on
pub.dev at the time of writing), importing the engine as a normal dependency.

## 5. Architecture

```
izakat-thailand/
  packages/
    zakat_engine/          pure Dart, no Flutter, no dart:io
      lib/src/money/       moved from apps/mobile/lib/core/money
      lib/src/time/        moved from apps/mobile/lib/core/time
      lib/src/ledger/      only the ledger domain types the engine needs
      lib/src/policy/      moved from apps/mobile/lib/features/zakat/domain
      lib/src/json/        JSON ⇄ PolicyInput / PolicyResult codec
  apps/
    mobile/                depends on zakat_engine by path
    mcp/                   Dart; depends on zakat_engine and dart_mcp
      bin/izakat_mcp.dart  stdio entry point (phase 1)
      lib/                 tool, resource and prompt registration only
      assets/              policy and fixtures, copied from specs/ at build
```

- **Phase 0 — extract.** Move the engine files into `packages/zakat_engine`
  and update the mobile imports. No behaviour change. The mobile test suite must
  pass unchanged. Then write the package's `json/` codec, which is new code, not
  a file move: an input decoder that returns a list of errors for bad JSON
  instead of throwing (the test loader has no error path), and a result
  encoder (none exists). The test loader is then rewritten on top of the
  decoder so the app tests and the server share one parser.
- **Phase 1 — local server.** `apps/mcp` over stdio. No network code at all.
- **Phase 2 — hosted server.** The same registration code behind Streamable
  HTTP, plus sign-in and metering (§9, §10). Gated on §12.

Extraction touches files under `apps/mobile/lib`, where branch
`009-daily-use-ui` has uncommitted work. Phase 0 starts from a branch cut after
009 is committed, to avoid rebasing a file move over unrelated edits.

## 6. Tools

Four tools. All are read-only and idempotent, and are annotated as such. All
return both `structuredContent` (JSON) and a short text summary.

Input follows a versioned schema, `izakat.mcp-input/1`, that covers the whole
`PolicyInput` the server accepts: accounts (including the restricted-or-disputed
flag), dated events, selections (including a specified amount), dated gold
prices, at most one start assertion, and the accounts whose balance the user
does not know. Field names and conventions follow `fixtures.json` (integer minor
units such as `amountMinor`, currency taken from the account), so a fixture is a
subset and reaches the decoder through a small test adapter. The 003 files do
not change. Results use the same conventions. Dates are ISO Gregorian; results
carry both Gregorian and Hijri.

**THB only.** The engine can convert foreign currency, but the PRD limits the
first release to THB. The server rejects non-THB accounts and takes no FX rates.

| Tool | Input | Output | Engine call |
|---|---|---|---|
| `evaluate_zakat` | `asOf`, `accounts`, `events`, `selections`, `benchmarks`, optional `assertions`, optional `unknownBalanceAccounts` | status, evidence quality, review reasons, selected base, nisab threshold, hawl start, anniversary, interruption details, Zakat estimate, assessments, timeline, plus the trace block (§11) | `PolicyInput.validate` then `evaluatePolicy` |
| `nisab_threshold` | dated gold price, price unit (`fineGram` or `thaiBar965`) | threshold in THB and the conversion steps | `benchmark.dart` |
| `hawl_dates` | a Gregorian date, or a hawl start date | the Hijri date; for a start date, the anniversary and days remaining from `asOf` | `hijri_calendar.dart` |
| `policy_reference` | a rule ID, or none for the index | rule text, status, and citation if recorded | reads bundled policy file |

Notes:

- `evaluate_zakat` is the real product. `nisab_threshold` and `hawl_dates`
  exist so an assistant never does a conversion or a date calculation itself.
- There is no standalone "base × 2.5%" tool. An amount without an established
  hawl invites payment on a number that means nothing; the amount comes only
  from `evaluate_zakat`, inside an assessment.
- Three different outcomes, kept apart: **rejected input** (a tool error listing
  each rejection from the decoder and `PolicyInput.validate`, so the assistant
  can fix the mapping and retry); **evaluation failure** (overflow or a date
  out of range, also a tool error); and **incomplete assessment** (a normal
  result with status `needsReview` and its reasons).
- The engine treats every event as a confirmed fact. Records pulled from a
  sheet may be incomplete, duplicated, or a transfer entered twice. The prompts
  (§8) therefore require the user to confirm the account list, the period
  covered and the transfers before a call, and accounts with an unknown balance
  are passed as such, as the app does, rather than as zero.
- `policy_reference` duplicates the resources in §7 as a tool because several
  MCP clients support tools only.
- **Gold price.** In phase 1 the caller supplies dated prices, and the result
  states the price, its date, its unit, and that it was caller-supplied. With
  no valid price for a date the engine does not fail: that point is classified
  unknown and the result is `needsReview` with reason `missingBenchmark`. The app's automatic Thai gold-price download has
  no approved provider yet (PRD FR-06); when it has, the hosted server can
  offer the same dated price as a resource.

## 7. Resources

Read-only, bundled into the server at build time from `specs/` so the documents
have one source.

| URI | Content |
|---|---|
| `izakat://policy/current` | The policy document for the engine's policy version, with its status and approval record |
| `izakat://policy/rules/{ruleId}` | One rule (template) |
| `izakat://policy/fixtures` | Worked examples: inputs and expected results from `fixtures.json` |
| `izakat://schema/evaluate-input` | JSON Schema for `evaluate_zakat` input |
| `izakat://scope` | Supported account types, the four inclusion modes, and what is outside this assessment |
| `izakat://references/shafii` | The fiqh references the owner has recorded, each marked "owner-cited, not independently verified" until a named reviewer approves it |

The current `zakat-ruling.md` is not bundled as it stands. Its source links
carry `utm_source=chatgpt.com`, so the citations came through an AI assistant
and need the owner to check volume and page against al-Majmūʿ before they are
published under the product's name.

## 8. Prompts

Three prompts. They only steer the assistant; every number comes from a tool.

| Prompt | Purpose |
|---|---|
| `wealth_assessment` | Find the user's accounts in their records, classify each as cash, bank, e-wallet or investment, ask the user for an inclusion choice per account, and build the `evaluate_zakat` input. Ask for a missing date or amount rather than guessing one. |
| `zakat_calculation` | Run `evaluate_zakat`, then explain the status, the dates and the amount using the returned rule IDs and `policy_reference`. |
| `obligation_review` | At an anniversary: confirm current balances and declared investment values, re-run, and present the estimate and any `needsReview` reasons. |

Each prompt ends with the fixed instructions: do not compute amounts or dates
yourself; repeat the policy status and the label "Based on the assets and
amounts you selected"; do not call the result a ruling.

## 9. Stateless or persistent hawl tracking

**Proposal: stateless, in both phases.**

The engine is a deterministic replay. Given the same history it returns the same
hawl start, interruption and anniversary. The user's sheet is the record; the
assistant sends the relevant history on each call. This means:

- no user data is stored by iZakat, locally or hosted;
- a correction in the sheet is picked up on the next call, with no sync problem;
- the answer can be reproduced later from the input hash and the engine version.

A hash alone does not reproduce a result, so each result says so: to check it
later the user must keep the input they sent (their sheet, or the JSON) and the
engine version in the trace.

Costs: the assistant must send the history since before the hawl began on every
call, and iZakat cannot remind the user that an anniversary is near.

Persistent tracking (a stored hawl per user, with reminders) is not designed
here. If it is wanted later it is a separate decision, because it is the point
at which the hosted service starts holding financial facts.

## 10. Sign-in, permissions and privacy

**Phase 1 (local).** No account, no sign-in. The server is a process on the
user's computer, started by their AI client, speaking stdio. It opens no network
connection and writes no files.

That is not the same as "nothing leaves the device". The assistant reads the
user's sheet, so the figures reach the AI provider and may be kept in its
conversation history. iZakat does not cause that, but a product that invites it
must say it. So: the PRD addition (§13) states it; the install notes and the
`wealth_assessment` prompt state it before any record is read; and the input
schema carries only what the engine needs — opaque account IDs, types, dates
and amounts, never account names, numbers, notes or categories.

**Phase 2 (hosted).**

- Transport: Streamable HTTP.
- Sign-in: OAuth 2.1 as the MCP authorization specification requires, with the
  existing Supabase Auth identity as the authorization server. Scopes:
  `zakat:evaluate`, `zakat:reference`.
- Processing: request in, result out, nothing kept. No request or response
  bodies in logs, traces or error reports.
- Metering record: user ID, tool name, time, policy ID, success or failure.
  Never amounts, dates, account names or input hashes.
- Reference tools, resources and prompts need no sign-in.

## 11. Accuracy and traceability

Every calculation result carries a trace block:

```json
{
  "policyId": "provisional-2026.1",
  "policyStatus": "UNAPPROVED",
  "calendarConvention": "tabular-civil-2026.1",
  "engineVersion": "<package version>",
  "inputHash": "<sha256 of the canonical input JSON>",
  "label": "Based on the assets and amounts you selected.",
  "certified": false
}
```

- **Rule references.** The engine does not report which rules applied, and
  deriving them in the server would be a second implementation of policy
  logic. Phase 1 therefore returns what the engine does produce — status, review
  reasons, and the cause test on each timeline point — and each tool's
  description lists the rule IDs it implements, as a fixed list taken from the
  policy document. Per-result rule IDs are a later engine change, made in the
  package so the app gets them too.
- **Input hash.** Reuse the canonical input encoding and SHA-256 digest the app
  already uses for snapshots (`canonicalInputs` in
  `apps/mobile/lib/features/zakat/application/snapshots.dart`), moved into the
  package, so an app snapshot and an MCP result of the same input agree.
- **Calendar.** The engine uses the built-in tabular calendar only. PRD FR-05
  also requires downloaded Hijri dates, a user shift of up to two days, and a
  recorded date source; the engine does not have these yet. Every date in a
  result is labelled "calculated", and the result states that the anniversary
  can differ by a day or two from the date announced in Thailand. When the app
  gains the downloaded calendar and the shift, they arrive through the package.
- **One parser, one engine.** The server calls the package; it has no
  arithmetic of its own.
- **Parity test.** The base case of each of the 16 fixtures in `fixtures.json`
  runs twice in CI: directly against the package, and through the MCP server as
  a real tool call. Both must equal the fixture's expected result. Fixture
  variants and alternatives are written as Dart closures, not JSON; they keep
  running against the package, except the start-assertion variant, which gets a
  JSON case because the tool accepts assertions. The decoder also gets tests
  for malformed JSON, amounts that overflow, and histories over the size limit.
- **Status vocabulary** is the engine's: a completed hawl is `dueProvisional`,
  never "due", while the policy is unapproved. Incomplete or unsupported inputs
  return `needsReview` with reasons, never a guessed answer.

## 12. Religious validity and release gates

- The server reports what the engine's policy version is. It does not upgrade
  it. While the policy is unapproved, every result and every resource says so.
- **Phase 1 preview is for synthetic data and the owner's own testing only.**
  The repository rule restricts results under the unapproved policy to the
  synthetic-prototype build, and PRD §3 enables no production calculation
  before approval. Giving the local server to other people for their real
  records needs the same thing the app needs: an approved policy version, with
  the receipt rule (RCP-01 versus RCP-02) settled, or an explicit owner
  decision to widen the prototype.
- Before phase 2 is planned, confirm that the pinned `dart_mcp` version serves
  Streamable HTTP; this was not checked.
- **Phase 2 may not open to the public** until: (1) an approved policy version
  exists with a citation per rule, as PRD §3 requires; (2) the PRD is revised
  (§13); (3) network inspection confirms the logging rules in §10.
- A new policy version is a new engine release. Results state which version
  produced them, and old versions stay available for explaining past results.

## 13. PRD changes needed

Both `PRD.md` copies must change together.

- **Before phase 1:** add the MCP server as a second surface of the product;
  state that it runs on the user's computer, is free, and stores nothing.
- **Before phase 2:** revise the exclusions of "remote financial processing"
  and "subscriptions"; revise §6 so the on-device promise is stated per surface
  (app: nothing leaves the phone; hosted MCP: figures are processed and not
  kept); record the pricing decision.

## 14. Plans and metering (phase 2 only)

This section is an outline, not a commitment. Nothing here is built or decided
until the local server has shown that people use it.

- Meter one thing: successful `evaluate_zakat` calls.
- Never metered: `policy_reference`, `hawl_dates`, `nisab_threshold`,
  resources and prompts. Knowledge stays free.
- Open tension: the PRD says hawl tracking stays free, and `evaluate_zakat` is
  hawl tracking. A free local server answers that only for desktop users; the
  owner must decide whether it is enough.
- The local server stays free and unmetered. This keeps the PRD rule that hawl
  tracking is never behind a payment.
- Shape: a free monthly allowance of evaluations, and a paid plan that raises
  or removes it. The allowance, the price and the billing provider are owner
  decisions and are not proposed here.

## 15. Assistant compatibility

| Client | Phase 1 (local stdio) | Phase 2 (hosted) |
|---|---|---|
| Claude Desktop, Claude Code | yes | yes |
| Other desktop MCP clients (Cursor, VS Code, and similar) | yes | yes |
| claude.ai web and mobile | no | yes, as a custom connector |
| ChatGPT | no | yes, remote servers only |

- Distribution in phase 1: one self-contained binary per platform from
  `dart compile exe` (macOS, Windows, Linux), plus a copy-paste client config.
- Tools are the lowest common denominator. Nothing essential is available only
  as a resource or a prompt (hence `policy_reference`).

## 16. Left to the builder

- File-by-file move list for phase 0 and the exact public API of
  `zakat_engine`.
- Canonical JSON form used for `inputHash`.
- JSON Schema wording and tool descriptions.
- How policy assets are copied into `apps/mcp` at build.
- Packaging and signing of the binaries.
- Limits: maximum events and payload size per call, and an evaluation time
  limit, each returning a structured error.
- Error codes, and stable label keys in results so an assistant can explain in
  Thai or English without the server holding translations.
- A check that the bundled policy file matches the engine's policy ID.

## 17. Open owner decisions

0. Authorization of the new dependency `dart_mcp` (repository rule: no new
   dependency without explicit authorization), with its pin recorded alongside
   the existing toolchain pins.
1. Who may receive the phase 1 preview while the policy is unapproved.
2. Whether `zakat-ruling.md` citations are checked and published in phase 1, or
   the references resource ships empty.
3. Free allowance, price and billing provider for phase 2.
4. Whether persistent hawl tracking with reminders is ever wanted on the hosted
   server.
