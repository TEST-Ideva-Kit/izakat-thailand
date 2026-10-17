# Zakat planning data model and invariants

**Status:** Implementation design, 2026-10-17. The planning schema step landed as schema v2 (004 T011); additive columns and other differences from this design are recorded in [validation/persistence.md](validation/persistence.md#design-decisions-and-deviations-recorded-for-review).
**Sources:** [Feature specification](spec.md), [plan](plan.md), [002 data model](../002-core-ledger/data-model.md), [003 plan](../003-zakat-policy/plan.md), [003 policy](../003-zakat-policy/policy/provisional-2026.1.md), [005 data model](../005-capture-recovery/data-model.md), [PRD](../PRD.md).

All money, date and identity rules of the 002 data model apply unchanged:
- integer minor units, parsed from digit strings, never `double`;
- effective-date evidence (`YYYY-MM-DD`, captured time zone, precision `dateOnly` or `instant`, original text and interpretation for pasted dates);
- opaque random IDs; audit time (`recorded_at_utc`) never orders financial events;
- append-only history with revisions instead of updates or deletes.

Everything below lives inside the same encrypted database as the ledger.

## Ledger-to-policy adapter

The adapter is pure Dart (`features/zakat/application/policy_input_assembler.dart`). It reads one immutable, revision-stamped ledger history read model (plan, "Ledger history read model") and builds the 003 policy input for an as-of date `E`. It never writes.

### What goes in

| 003 input element | Built from |
|---|---|
| As-of date `E` | User choice; default is today in the device's current time zone (CAL-02). A future `E` is rejected. |
| Accounts (type, currency, flags) | Active and archived 002 accounts with confirmed history on or before `E`. Archived accounts keep contributing (002 FR-019). Flags: none, because 002 has no restricted/disputed flag (D-07). |
| Dated movement facts | Active (non-void) confirmed operation revisions with effective date `≤ E`, mapped below. Drafts, pending chronology items and unconfirmed observations are excluded. |
| Dated selections | 002 `selection_revisions` with effective date `≤ E`. Freshness of a specified amount at each point comes from 002 `evaluateSelection` and its `BalanceFingerprint`, so "stale after +1000 then −1000" holds. |
| Benchmark records | Active planning `benchmark_prices` (not replaced, not retired) with date `≤ E`, converted to the 003 `BenchmarkPrice`. |
| FX records | Active 002 `fx_evidence` (not replaced, not retired) with `as_of ≤ E`. |
| Start assertion | The active exact-date `start_assertions` revision, if any (FR-010). |
| Saved assessments and payments | Not passed. Saved snapshots are compared with fresh results by the planning layer (see "Revised assessments"). 003 assessments are produced within a run only. |

Aggregation: only the active counting representation on each date contributes (002 FR-006). Inactive representation accounts are omitted for that period. An unreconciled representation switch, or an unchosen representation, on or before `E` is a planning input issue `representationUnresolved`.

### Operation-kind mapping

| 002 operation (active revision) | 003 movement kind |
|---|---|
| `recordOpening` | `opening` |
| `postIncome` | `income` |
| `postRefund` | `refund` |
| `postExpense` (not linked to a payment) | `expense` |
| `postExpense` linked to an active payment record | `payment` |
| Fee movement inside a transfer or sale | `expense` |
| `transfer` between two tracked accounts | `transfer` (both legs, one fact) |
| `transfer` with an untracked owned endpoint | `untrackedTransfer` |
| `resolveTransfer` | the resolved `transfer` replaces the `untrackedTransfer` (revision replay) |
| `confirmObservation`, valuation type | `valuation` with target and replay-derived delta |
| `confirmObservation`, reconciliation type | `reconciliation` with direction |
| `adjustOwnership` | `ownershipChange` |
| `recordSale` | its components: `valuation`, `transfer`, `expense` (fee) |
| Any operation with more than one revision | the active revision, plus the 003 `correction` marker |
| `postReversal` and any kind not listed | `unsupportedTransition` on its date (D-11) |
| Account, selection, aggregation, template and FX-evidence commands | not movements; used through their own inputs above |

The mapping is a total function over `OperationKind`. A new 002 kind fails the adapter test until it is mapped explicitly.

### Planning input issues

These are this feature's codes. They are separate from 003 reason codes and never replace them.

| Code | Meaning |
|---|---|
| `representationUnresolved` | An aggregation representation is unchosen or a switch is unreconciled on or before `E`. |
| `ledgerReviewOpen` | An included account has an open 002 review item that affects a balance on or before `E` (for example `unknownBalance`, `conflictingSelection`, `negativeBalance`). |
| `dateOutOfRange` | A required date is outside the 003 supported range. |
| `unmappedOperation` | An operation was mapped to `unsupportedTransition`; listed so the explanation names it. |
| `anniversaryValueUnconfirmed` | Anniversary review only: an included investment has no valuation dated on the anniversary and no user confirmation. |
| `policyUnknownToBuild` | A saved snapshot's policy ID is not implemented by this build. Read-only display. |

**Display status rule:** if any input issue applies to a result, the displayed assessment result is **Needs review**, whatever the 003 status. The 003 status, its reasons and the input issues are all shown and all stored in a snapshot. This rule can only make a result more conservative.

## Schema version ordering

The ledger schema is currently version 1 (`LedgerMigrationPlan.current`, 002). Both 004 and 005 add one additive migration step.

**Default order (follows PRD §9 delivery order):** 004 lands first as **schema v2** (from v1). 005's step then becomes **schema v3** (from v2). The 005 data model's "Schema v2 (migration from v1)" is read as "the next version after the landed schema", and its v1 fixture is replaced by a real fixture of the schema it actually upgrades.

**Rule for either order:**
1. Version numbers are assigned when a step lands on the branch, not when it is specified. The step that lands first takes the next integer; the other takes the integer after it.
2. Each step is additive, touches disjoint tables, and never alters the other feature's tables. 005's rebuild of `operation_revisions` (the `source` CHECK) must preserve every trigger the 004 step adds that references it, and its test must assert that.
3. Each step's migration test upgrades a real database created by the code of the immediately preceding landed version, with synthetic rows in every table, and also from v1 through every intermediate step.
4. `payment_attachments` is owned by 004 and needs both `zakat_payments` (004) and `attachments` (005). It is created in whichever step lands second.
5. Once a version ships in a distributed build, its number is frozen. Before that, renumbering requires regenerating Drift code and the fixtures.

The 005 data model carries a one-line pointer to this section.

## Schema step (proposed v2)

All tables are `STRICT`, use opaque IDs with the 002 ID CHECK, and enforce foreign keys. History tables get the 002 append-only triggers (no update, no delete). Command-linked rows reference `planning_command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED`, as 002 rows reference `command_receipts`.

| Table | Main fields and constraints |
|---|---|
| `planning_meta` | Singleton (`singleton = 1`): `planning_revision` (≥ 0), `created_at_utc`. Inserted by the migration with revision 0. Update only by +1 and only with a matching receipt (trigger, mirroring `dataset_meta_revision`). No delete. |
| `planning_command_receipts` | `command_id` PK, `payload_digest` (canonical encoding, as 002), `kind`, `resulting_planning_revision` (must equal current + 1; trigger), `ledger_command_id` nullable FK to `command_receipts` (combined payment-and-expense command), `recorded_at_utc`. Append-only. |
| `benchmark_prices` | `id`, `price_date` (`YYYY-MM-DD`), `currency` (`THB:2` only in this increment), `price_minor` (> 0), `unit_code` (`fineGram`, `thaiBar965`), `unit_mass_mg` (> 0), `purity_numerator`/`purity_denominator` (digit strings, 0 < purity ≤ 1), `source` (non-empty), `user_supplied` (= 1), `replaces_id` nullable unique FK to `benchmark_prices`, `command_id`, `recorded_at_utc`. Unit mass and purity are copied from the 003 unit table so that a changed table cannot reinterpret old prices. Append-only. |
| `benchmark_price_retirements` | `price_id` PK FK, `reason` (non-empty), `command_id`, `recorded_at_utc`. Append-only. |
| `start_assertions` | `id`, `prior_id` nullable unique FK to `start_assertions`, `state` (`active`, `withdrawn`), `kind` (`exactDate`, `dateRange`), `start_date`, `end_date` (null unless `dateRange`; ≥ `start_date`), `entered_calendar` (`gregorian`, `hijri`), `entered_hijri` (`YYYY-MM-DD` Hijri, required when entered in Hijri), `convention_id`, `evidence_source` (`recordedEvidence`, `recollection`, `estimate`), `reason` (non-empty), `command_id`, `recorded_at_utc`. At most one revision chain head is active (enforced in the service and checked by a query test). Append-only. |
| `assessment_snapshots` | See below. Append-only. |
| `assessment_contributions` | `snapshot_id` FK, `account_id` FK, `position`, `account_name_at_save`, `account_type`, `currency`, `owned_minor` nullable, `owned_status` (`known`, `unknown`), `selection_mode`, `specified_minor` nullable, `selection_freshness` (`fresh`, `stale`, `none`), `contribution_minor` nullable (THB), `contribution_status` (`included`, `excluded`, `undecided`, `stale`, `unknown`, `missingFx`), `fx_evidence_id` nullable FK, `fx_rate_numerator`/`fx_rate_denominator` nullable copies, `was_rounded`, `last_valuation_date` nullable, `anniversary_confirmation` (`observedOnDate`, `userConfirmed`, `notRequired`, `unresolved`). PK (`snapshot_id`, `account_id`). Append-only. |
| `assessment_benchmarks_used` | `snapshot_id` FK, `benchmark_price_id` FK, copied `price_date`, `price_minor`, `unit_code`, `unit_mass_mg`, purity, `source`, `point_date`. Append-only. |
| `assessment_receipts` | `snapshot_id` FK, `operation_id` FK, `effective_date`, `amount_minor`, `currency` — the RCP-01 itemisation. Append-only. |
| `snapshot_annotations` | `id`, `snapshot_id` FK, `kind` (`withdrawn`), `reason` (non-empty), `command_id`, `recorded_at_utc`. At most one `withdrawn` per snapshot (unique). Append-only. |
| `zakat_payments` | `id`, `current_revision` (pointer trigger as 002 `operations`). No delete. |
| `zakat_payment_revisions` | `payment_id` FK, `revision`, `prior_revision` nullable, `state` (`confirmed`, `void`), `amount_minor` (> 0), `currency` (`CCC:p:` form as 002), the 002 effective-date evidence columns, `note` nullable, `ledger_link` (`none`, `existingExpense`, `createdExpense`), `linked_operation_id` nullable FK to `operations` (required unless `none`), `reason` nullable (required for revisions after the first), `command_id`, `recorded_at_utc`. PK (`payment_id`, `revision`). Append-only. |
| `payment_allocations` | `id`, `payment_id` FK, `snapshot_id` FK, `amount_minor` (> 0), `state` (`active`, `withdrawn`), `prior_id` nullable unique FK, `review_note` nullable (`advancePayment`), `command_id`, `recorded_at_utc`. Append-only. |
| `payment_attachments` | `payment_id` FK, `attachment_id` FK to 005 `attachments`. Created only when both tables exist (ordering rule 4). |

Settings: `settings` gains the key `planning_as_of_mode` (`today` or a pinned date) only if the UI needs it; no financial values.

Triggers added by this step: the append-only pair for every history table above, `planning_meta` revision and no-delete triggers, the receipt next-revision trigger, and the `zakat_payments` pointer trigger. `beforeOpen` integrity checks gain these names, as 002 checks `ledgerSchemaTriggers`.

### `assessment_snapshots`

| Field | Rule |
|---|---|
| `id` | Opaque random ID. |
| `supersedes_id` | Nullable FK to `assessment_snapshots`. A revision links to the snapshot it revises. Several revisions may form a chain; a snapshot is superseded by at most one (unique). |
| `as_of_date`, `anniversary_date`, `anniversary_hijri` | Gregorian `YYYY-MM-DD`; Hijri `YYYY-MM-DD` under `convention_id`. |
| `hawl_start_date`, `hawl_start_hijri`, `hawl_start_evidence` | Nullable when the start is unknown. |
| `convention_id` | For example `tabular-civil-2026.1`. |
| `policy_id`, `policy_status` | For example `provisional-2026.1`, `unapproved`. `is_certified` is not stored; it is derived and always false for an unapproved status. |
| `policy_status_code`, `display_status` | 003 status (`belowNisab`, `hawlRunning`, `dueProvisional`, `needsReview`) and the displayed result after the input-issue rule. |
| `evidence` | `supportedByRecords`, `userAttested`, `estimated`, `incomplete`. |
| `reasons`, `input_issues` | Ordered code lists in canonical encoding (RES-01 order, then this feature's order). |
| `base_kind`, `base_minor`, `known_subtotal_minor` | `complete` (base set), `subtotal` (known subtotal set, base null) or `unknown`. |
| `threshold_minor`, `threshold_exact_numerator`, `threshold_exact_denominator` | Nullable when no benchmark applied. |
| `amount_kind`, `zakat_minor`, `zakat_exact_numerator`, `zakat_exact_denominator`, `was_rounded` | `provisional`, `illustrative` or `none`. Amount fields null for `none`. |
| `formula_key` | Stable key for the displayed formula (`base × 1/40`). |
| `currency` | `THB:2` in this increment. |
| `ledger_revision`, `planning_revision` | The revisions the evaluation read. |
| `inputs_encoding` | BLOB: the 002 `canonicalEncode` of the exact 003 input plus the planning input issues. Enough to re-run the evaluation without the ledger. |
| `inputs_digest` | 64 lowercase hex: SHA-256 of `inputs_encoding` (D-10). |
| `explanation` | Canonical encoding of the 003 explanation items and the planning explanation codes. No free text. |
| `command_id`, `recorded_at_utc` | As 002. |

CHECKs: `amount_kind = 'provisional'` only when `policy_status_code = 'dueProvisional'` and `display_status = 'dueProvisional'`; `amount_kind = 'none'` ⇔ `zakat_minor IS NULL`; `base_kind` consistent with the base columns; `policy_status IN ('unapproved', 'approved')`.

## Invariants

1. **Snapshots are immutable.** No update or delete trigger passes. Later ledger writes, planning writes, policy versions or migrations never change a snapshot row or its children.
2. **Reproducibility.** Re-running the evaluator on `inputs_encoding` under the stored policy ID gives the stored result. A snapshot whose policy ID the build does not implement is shown as saved and marked `policyUnknownToBuild`.
3. **No zero for unknown.** Unknown balances, contributions, thresholds and amounts are null with a status, never 0.
4. **Selections live in the ledger.** Planning never writes selection rows; it reads 002 history.
5. **Balances live in the ledger.** Planning stores copies of values used by a snapshot, never a balance that other views read.
6. **Count once.** A payment's only balance effect is its linked 002 expense. An expense operation is linked to at most one confirmed payment revision chain (service check plus query test). A linked expense is mapped to the 003 kind `payment`, not counted again.
7. **Allocation bounds.** For each payment, the sum of active allocations ≤ the payment's active confirmed amount, all in the same currency as the snapshot. A void payment keeps its allocations visible as `allocatedFromVoidPayment` for review; they are not counted in "remaining".
8. **Remaining is provisional.** "Remaining after your allocations" = snapshot `zakat_minor` − sum of active allocations from confirmed payments, shown only for `amount_kind ≠ none`, always labelled provisional, and never named an outstanding obligation. A negative difference is shown as "allocated more than the estimate", not clamped.
9. **Assertions never erase interruptions.** A start assertion is an evaluator input; the evaluator decides conflicts (`assertionConflict`). Planning never filters ledger facts because of an assertion.
10. **Revisions are independent.** Planning writes bump only `planning_revision`. Ledger writes bump only `ledger_revision`, except the combined payment-and-expense command, which bumps both in one transaction with two receipts.

## Command lifecycle

Planning commands mirror 002:

1. The view creates a command with a random stable ID. Retries reuse it.
2. Validate fields (dates, amounts, precision, references, assertion ranges, allocation bounds).
3. In one database transaction on the single DB owner: look up the planning receipt first. An identical ID and payload returns `alreadyCommitted`; the same ID with a different payload returns `conflict(commandIdReused)`. For a new command, compare the expected planning revision (and, for `saveSnapshot`, the expected ledger revision). Insert rows, insert the receipt, bump `planning_revision`.
4. The combined `recordPaymentWithExpense` command carries a planning command ID and a 002 `LedgerCommand`. In the same transaction it runs the 002 receipt-first check and planner for the ledger command, then the planning check and rows, and links them in `planning_command_receipts.ledger_command_id`. Both receipts commit or neither does. A retry with both IDs returns both receipts.
5. Publish UI state only after commit.

Command kinds: `recordBenchmarkPrice`, `replaceBenchmarkPrice`, `retireBenchmarkPrice`, `assertStartDate`, `reviseStartAssertion`, `withdrawStartAssertion`, `saveSnapshot`, `withdrawSnapshot`, `recordPayment`, `recordPaymentWithExpense`, `revisePayment`, `voidPayment`, `allocatePayment`, `withdrawAllocation`.

## Revised assessments

For each saved snapshot whose policy ID the build implements, the planning layer re-runs the evaluation for the same anniversary with current inputs. If the digest or result differs, it returns a **revision notice** with an itemised cause list, computed by comparing the two canonical inputs:

| Cause | Detected from |
|---|---|
| `ledgerCorrection` | Different movement facts dated on or before the anniversary |
| `selectionChange` | Different selection revisions or freshness |
| `benchmarkChange` | Different benchmark records used |
| `fxChange` | Different FX records used |
| `assertionChange` | Different start assertion |
| `policyVersion` | Different policy ID |

A notice never changes the saved snapshot. Saving the revision creates a new snapshot with `supersedes_id`. Allocations stay on the original until the user withdraws and re-allocates them.

## Reports produced by this increment

On-screen only:
- Timeline and comparison points for an as-of date.
- Scope history per account.
- Anniversary review and saved snapshots with revisions and annotations.
- Payment history with allocations and ledger links.

No file export (005). No inferred certified status.
