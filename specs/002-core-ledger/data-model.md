# Ledger data model and invariants

**Status:** Proposed implementation design, 2026-10-04. No schema has been installed.  
**Sources:** [Feature specification](spec.md), [PRD](../PRD.md), [constitution](../../.specify/memory/constitution.md).

## Money and dates

Represent posted money as a currency code plus signed integer minor units. UI entry magnitudes are positive; movement direction supplies the sign. Reject excessive fractional digits rather than rounding an entry silently. THB uses two decimal places. A bundled reviewed currency table defines supported precisions; unsupported codes cannot be posted until supported. Parse digit strings directly, never through `double`.

Use arbitrary-precision integer intermediates for multiplication, summation, percentage derivation, and FX. Persist only values within signed 64-bit range, checking overflow before conversion and at aggregate boundaries. Persist each operation's currency precision so an updated currency table cannot reinterpret old values. Account currency is immutable after its first confirmed operation.

Represent manual FX as positive integer numerator/denominator, with explicit base/quote currencies, rate date, source, and recorded-at time. For an actual cross-currency transfer, both entered money amounts are authoritative; derive their implied rate exactly and retain any separately supplied rate as evidence. Conversion for a ledger THB display rounds once per contribution to THB minor units, half-up, and sums those displayed contributions. Show the rate and rounding provenance. This bookkeeping convention is not an approved Zakat conversion policy. Never substitute a recent rate for a missing historical one. A manually selected rate applies only to its explicit as-of date; carrying it to a later date requires a new dated user confirmation.

Store financial effective date (`YYYY-MM-DD`), captured timezone identifier and optional UTC offset, source, and precision (`date_only` or `instant`). An instant includes confirmed local time and UTC instant; a date-only entry has no manufactured midnight timestamp. `recorded_at_utc` is audit metadata, never transaction chronology. Thai Buddhist Era input is explicitly labelled, converted to the canonical Gregorian date, and retains original input convention. Hijri mapping is not implemented here.

Pasted or later imported dates carry their original text and an explicit parsing state. Ambiguous text such as `03/04/2026` must show candidate calendar dates and require the user to confirm format/calendar before submission. Locale is a suggestion, never sufficient evidence. Invalid dates are rejected; unresolved candidates remain encrypted drafts with no balance effect. Persist the confirmed canonical date, interpretation and original text. This supports pasted entry now without introducing an import feature.

## Proposed tables

All tables below, including drafts and settings, live in the encrypted database. Use opaque random IDs generated locally. Do not store account numbers or remote identities.

| Table | Main fields and constraints |
|---|---|
| `dataset_meta` | Singleton dataset ID, schema version, current ledger revision, generation, creation time. No user email or server ID. |
| `accounts` | ID, name, supported type/subtype, currency and precision, archived flag. Opening balance is an operation, not a second balance column. |
| `account_revisions` | Account ID, revision, previous revision, dated field changes, reason, recorded-at time. Name/archive edits do not alter money; ownership changes reference a balance operation. |
| `operations` | Logical ID and current revision pointer. Logical identity survives corrections. |
| `operation_revisions` | Operation ID, revision number, parent revision, command ID, type, state (`confirmed`/`void`), effective-date evidence, source, note/category, reason, recorded-at. Unique operation/revision. Superseded revisions retained. |
| `movements` | Revision ID, account ID, signed minor units, currency/precision, role (`principal`, `fee`, `adjustment`, `opening`, `income`, `expense`, `refund`, `reversal`). Row IDs stable within revision. |
| `transfer_details` | Revision ID, source/destination account or explicit untracked side, original amounts, FX evidence reference, completeness status. No same-account source/destination. |
| `observations` | Revision ID, account ID, absolute owned target value, valuation/reconciliation type, source, observed-date evidence. Target is immutable within a revision. |
| `observation_coverage` | Observation revision ID, covered logical operation IDs and pinned revisions, exclusions for same-date known movements, prior observation anchor. Coverage forms an acyclic graph. |
| `ownership_evidence` | Operation revision ID, optional whole-account minor units, ownership percentage expressed as a rational, resulting owned amount and rounding disclosure. Ledger uses only the owned amount. |
| `selection_revisions` | Account ID, effective-date evidence, full/specified/excluded/undecided mode, specified minor units, reason/reference, prior revision, confirmation fingerprint. |
| `aggregation_groups` | Group ID and user-declared relationship between total and constituent representations. A member cannot be in multiple active groups. |
| `aggregation_revisions` | Group ID, effective date, selected representation/member set, prior revision, reason, coverage review status. |
| `fx_evidence` | ID, positive rational rate, base/quote, as-of date, source, user-supplied flag, recorded-at and revision. |
| `categories`, `templates` | Local labels; templates contain default fields and optional recurrence. Referenced categories are archived rather than cascading deletion of history. |
| `drafts` | ID, proposed command, missing/conflicting fields, recurrence occurrence ID when relevant. No effect on confirmed balances. |
| `command_receipts` | Unique command ID, canonical payload digest, result operation IDs and resulting ledger revision. Entire receipt committed with its operations. |
| `balance_projection`, `review_items` | Derived values/status and input ledger revision. Rebuildable, never authoritative replacements for history. |
| `settings` | Language, selected display currency, last-used entry details, local privacy preferences. No financial preferences in unencrypted shared preferences. |

Foreign keys reject orphan rows. Deleting/voiding a confirmed entry is a new revision, not deletion of its history. Whole-dataset deletion is a separate destructive operation. Accounts referenced by history cannot be physically deleted individually. Keep searchable columns normalized; structured metadata may be encoded only for bounded typed evidence, not an opaque all-purpose event log.

## Operation lifecycle and concurrency

1. The view creates a draft with a random stable command ID. Repeated taps or a retry use that ID. An intentional new transaction receives a new ID even if its fields are identical.
2. Validate types, precision, reference integrity, ownership derivation, effective dates, linked transfer sides, valuation coverage, and nonnegative known-history balances.
3. Serialize writes through one database owner. Within one database transaction, check the command receipt first. An already committed identical command returns its receipt even when its expected revision is now old. For a new command, compare the expected ledger revision, insert all operation revisions/movements, invalidate dependent projections, and save the receipt and new ledger revision.
4. Identical ID/payload returns its saved result; reused ID with a different payload returns a conflict. A stale expected revision returns a reload/review result; never silently overwrite another submitted change.
5. Publish confirmed UI state only after commit. A crash after commit but before acknowledgement is resolved by the receipt on retry. Failure before commit leaves the prior confirmed state and draft intact.
6. Rebuild the projection from a consistent input revision. Publish it atomically only if that revision is still current; otherwise discard the stale projection and rebuild. While rebuilding, show the previous as-of view with a pending indicator, never a mixture of revisions.

A transfer plus its fee is one committed operation with distinct movement roles. A full sale bundles its valuation observation, transfer and fee within one command transaction. Editing or voiding this bundle changes all its required components together. A legitimate refund is a new dated event; a correction changes a prior event. A linked reversal cannot reverse more than the unreversed principal; a transfer reversal is itself a paired transfer, not income.

A partial sale uses the same atomic bundle, with explicit pre-sale balance, value removed, gross proceeds, fee and currency evidence. For a same-currency example: a 100,000 balance, removed value 20,000, gross proceeds 22,000 and fee 100 produce a 2,000 valuation adjustment, a 22,000 paired transfer and a 100 expense; remaining investment is 80,000 and cash rises by 21,900. Gain is not ledger cash income. Net-only proceeds require fee confirmation before deriving gross. Missing removed value or cross-currency evidence remains a draft/review item. Never guess units, cost basis or a market price.

## Reconstructing balances and valuations

Use opening amount plus active movements, anchored by confirmed absolute observations. Derive a valuation adjustment as `target - balance_of_covered_history`; do not store the target as a new deposit. Derived adjustments reference the ledger revision so a later correction cannot leave a cached delta masquerading as current.

Chronology consists of known earlier dates, confirmed instants, and explicit user coverage/order evidence. Stable IDs provide display order only. Validate a user-confirmed observation coverage graph for cycles and time contradictions. Transfers are indivisible graph nodes.

For a date-only day containing simple additions/subtractions, the closing sum can be known while intraday minimum/order remains unknown. Do not derive negative intraday balances from ID order. If posting is valid only under an unconfirmed order, retain it as pending chronology review. Check known ordered balances and date closing balances for negatives; a negative outcome remains pending correction without changing confirmed records.

For observations, require a resolved coverage cut: which same-day movements occurred before/included in the observed total, and which occurred after/excluded. Keep an unresolved observation as a draft; the confirmed ledger remains accessible but a review item prevents claiming the actual balance was reconciled. Multiple observations on a date require explicit order/coverage. New backdated same-day movements invalidate ambiguous coverage rather than being silently placed on one side.

A correction to a covered prior event preserves the observation target, recalculates its derived adjustment, and records a projection revision/explanation. If date/coverage changes invalidate the anchor, mark the affected view unresolved. Preserve last confirmed values as historical values, but omit unresolved current amounts from complete totals. Newer resolved observations may establish later balances without curing earlier gaps. Retain review history for future policy processing.

## Selections and aggregation

A selection confirmation fingerprint covers the owned balance, currency, relevant observation/operation revision, and ownership context. Any balance-changing operation invalidates a specified amount until reconfirmed, even if later transactions return to the same numerical balance. For historical corrections, invalidate the affected selection confirmations, not unrelated accounts. Full balance follows the resolved owned value; excluded is zero by explicit user choice; undecided is missing, not zero. Conflicting date-only selection changes require review.

Apply owned share once when deriving an opening/adjustment amount. A whole value of 100,000 THB at 50% produces an owned entry of 50,000; a subsequent owned transfer of 5,000 produces 45,000. An ownership percentage change requires a dated confirmed balance adjustment; it does not rescale history.

Portfolio grouping is explicit. A combined account and its member holdings are alternative views of the same money. Sum either the total account or the member set; never both. A representation switch requires a dated reconciliation showing equal covered value or an explicit explained adjustment. If coverage is incomplete, block a complete aggregate while preserving entry access.

Only the active representation accepts new posted movements. A transaction touching an inactive representation prompts the user to switch/reconcile or use the active representation. Historical entries are not copied on a switch. A transfer into one representation does not auto-post duplicate principal into the other. Income/expense summaries also honor dated representation history, preventing duplicate cash-flow reporting; corrections to old active periods remain permitted.

## Resolving an untracked own-account transfer

The original operation has one tracked movement plus an explicit unresolved owned endpoint. To resolve it, revise that same operation to link the second side. Require an opening balance predating the transfer, or a later observation explicitly covering the transferred amount. If the new account's opening already includes it (the transfer is ordered before the opening), link it only with explicit confirmation; the opening stays unchanged as the balance anchor and absorbs the linked leg, so the transfer is never added twice. A same-day transfer of unknown order needs the opening's coverage to include or exclude it first. Alternatively use observation coverage. Keep resolution pending if this cannot be established, or while reversals are linked to the transfer.

## Reports produced by this increment

These are on-screen local queries, not file exports:

- Per-account ledger balance with source date, observation date, pending corrections and evidence gaps.
- By-currency recorded totals and optional dated THB equivalents. No unlike-currency summation.
- Selected known subtotal plus missing/stale/excluded detail and the required user-selected label. An incomplete subtotal is not named a complete assessment base.
- Period cash flow: income, expenses, and refunds shown separately with a labelled net expense total. Exclude opening values, own-account transfers and valuation/reconciliation adjustments. A linked refund offsets spending only once; it is not new income. Unlinked refunds require explicit original type/classification or remain pending review.
- Revision and review history. No inferred nisab, hawl, religious deductions, or obligation state.
