# In-process Zakat planning contracts

**Status:** Proposed Dart interfaces and behaviour; not existing APIs. No HTTP API is required.
**Sources:** [spec](../spec.md), [data model](../data-model.md), [002 ledger contracts](../../002-core-ledger/contracts/ledger.md), [003 plan](../../003-zakat-policy/plan.md), [005 plan](../../005-capture-recovery/plan.md).

Names in `code` are proposals. Types from 002 (`Money`, `EffectiveDate`, `CalendarDate`, `CommandId`, `LedgerRevision`, `LedgerCommand`, `CommandReceipt`, `OperationId`, `AccountId`) and from 003 (`PolicyVersion`, `PolicyResult`, `HijriDate`, `BenchmarkPrice`) are used as their plans define them. This contract assumes nothing about 003 beyond its plan.md.

## Application boundary

Planning widgets talk to planning view models. View models call `ZakatPlanningService` and receive immutable values. They do not execute SQL, do money arithmetic or call the 003 evaluator directly.

| Contract | Input | Output / invariant |
|---|---|---|
| `submit(command)` | `PlanningCommand`: stable ID, expected planning revision, typed payload. `saveSnapshot` also carries the expected ledger revision. | `committed(receipt)`, `alreadyCommitted(receipt)`, `needsReview(issues)`, `validationError(fields)`, `conflict(staleRevision \| commandIdReused)`, `storageUnavailable`. Never partial. Same shape as 002 `CommandResult`. |
| `submitPaymentWithExpense(planning, ledger)` | A `recordPaymentWithExpense` planning command and a 002 `LedgerCommand` posting the expense | `committed(planningReceipt, ledgerReceipt)` or one of the other outcomes. Both commit in one transaction or neither does. A retry with both IDs returns both receipts. |
| `watchEvaluation(query)` | As-of date (default today), policy version | Stream of `PlanningEvaluationState`: `ready(view)`, `updating(previousView)`, `unavailable(code)`. Each view is stamped with ledger revision, planning revision, policy ID and as-of date. A stale result is discarded, never published. |
| `readTimeline(asOf)` | As-of date | `TimelineView`: evaluation points, starts, interruptions, anniversaries (projected or reached), each `PlanningDate`; saved snapshots placed on it; "anniversary reached—review values" tasks. |
| `readScopeHistory(accountId)` | Account | Dated selection revisions with mode, amount, rationale, freshness. Read-only; edits use 002 `ConfirmSelectionPayload`. |
| `listBenchmarkPrices()` | — | Active, replaced and retired records with history. |
| `readStartAssertions()` | — | Active assertion, its revision chain and withdrawn ones; plus the system-inferred start, shown separately. |
| `openAnniversaryReview(anniversary)` | A reached anniversary date from the timeline | `AnniversaryReview`: per-account items as of that date, flags (`anniversaryValueUnconfirmed`, stale, undecided, missing FX), formula, amount kind, labels, revisions read. |
| `previewSnapshot(review, confirmations)` | Review plus per-account user confirmations | The snapshot exactly as it would be saved, including digest. Not a write. Revalidated on submit. |
| `listSnapshots()` | — | Snapshots with annotations, revision chains, allocation totals and current revision notices. |
| `readRevisionNotice(snapshotId)` | Snapshot | `none`, `revised(causes, newPreview)` or `notReevaluable(policyUnknownToBuild)`. |
| `listPayments(query)` | Date range, include void | Payments with revisions, ledger link state and allocations. |

Display values carry the label keys. Every `PlanningEvaluationView`, `AnniversaryReview` and snapshot view exposes:
- `policyId`, `policyStatus`, `isCertified` (false under an unapproved policy);
- `selectedScopeLabelKey`, `provisionalLabelKey`, `unapprovedPolicyLabelKey`;
- `displayStatus`, `policyStatus` code, `evidence`, `reasons`, `inputIssues`.

`PlanningDate` is `{CalendarDate gregorian, HijriDate hijri, String conventionId}`. Uncertain values use explicit result types (`known`, `subtotal`, `unknown`), never a null that a widget could render as zero. Explanations are stable codes mapped to Thai and English ARB strings.

### Availability guard

`PlanningAvailability.resolve(policy, build)` returns `enabled` only if the policy version is approved, or the build is the synthetic-data prototype. Otherwise it returns `disabledUnapprovedPolicy` and the planning section shows only an explanation. The guard runs in release mode, not only in debug assertions.

## Ports consumed by 005 (005 open decision D-10)

These ports live in `features/zakat/application/planning_ports.dart`. 005 imports them from there and provides fakes in its own `test/support/`. They are read-only, revision-stamped and return no platform message text.

### `PaymentHistorySource`

```dart
abstract interface class PaymentHistorySource {
  Future<PaymentHistoryResult> readPaymentHistory(PaymentHistoryQuery query);
}

final class PaymentHistoryQuery {
  final CalendarDate? from;      // inclusive, effective date
  final CalendarDate? to;        // inclusive
  final bool includeVoided;
}

sealed class PaymentHistoryResult {}
final class PaymentHistoryAvailable extends PaymentHistoryResult {
  final PaymentHistoryPage page;
}
final class PaymentHistoryUnavailable extends PaymentHistoryResult {
  final PlanningSourceUnavailable reason; // storageUnavailable, notInstalled
}

final class PaymentHistoryPage {
  final LedgerRevision ledgerRevision;
  final int planningRevision;
  final List<PaymentRecordView> payments; // effective date, then stable ID
}

final class PaymentRecordView {
  final String paymentId;
  final int revision;
  final PaymentState state;               // confirmed, void
  final Money amount;
  final EffectiveDate effectiveDate;
  final String? note;
  final PaymentLedgerLink ledgerLink;     // none, existingExpense, createdExpense
  final OperationId? linkedOperationId;
  final bool reflectedInBalances;         // true only with an active linked expense
  final bool linkedExpenseVoided;
  final bool receiptAttached;             // false until payment_attachments exists
  final List<PaymentAllocationView> allocations;
}

final class PaymentAllocationView {
  final String snapshotId;
  final Money amount;
  final AllocationState state;            // active, withdrawn
  final bool advancePaymentReview;        // DEB-03 note
}
```

Rules for consumers:
- `reflectedInBalances` maps to 005's `also_recorded_as_spending`. A consumer must never add a payment to spending totals; spending totals come from 002 only.
- The port does not return an outstanding balance. Allocation rules are unapproved (D-03).

### `AssessmentReportSource`

```dart
abstract interface class AssessmentReportSource {
  Future<AssessmentReportResult> readAssessments(AssessmentReportQuery query);
  Future<Set<String>> referencedPolicyIds(); // for the 005 backup manifest `policy_ids`
}

final class AssessmentReportQuery {
  final CalendarDate? anniversaryFrom;
  final CalendarDate? anniversaryTo;
  final bool includeSuperseded;          // default true: originals stay explainable
  final bool includeWithdrawn;           // default true
}

sealed class AssessmentReportResult {}
final class AssessmentReportAvailable extends AssessmentReportResult {
  final int planningRevision;
  final List<AssessmentReportView> assessments;
}
final class AssessmentReportUnavailable extends AssessmentReportResult {
  final PlanningSourceUnavailable reason;
}

final class AssessmentReportView {
  final String snapshotId;
  final String? supersedesSnapshotId;
  final String? supersededBySnapshotId;
  final String? withdrawnReason;
  final String policyId;
  final PolicyApprovalStatus policyStatus; // unapproved, approved, unknownToBuild
  final bool isCertified;                  // false unless approved
  final String conventionId;
  final PlanningDate asOf;
  final PlanningDate anniversary;
  final PlanningDate? hawlStart;
  final String evidence;                   // RES-01 evidence value
  final String policyStatusCode;           // belowNisab, hawlRunning, dueProvisional, needsReview
  final String displayStatus;              // after the input-issue rule
  final List<String> reasons;              // RES-01 codes, in order
  final List<String> inputIssues;          // 004 codes, in order
  final List<ScopeLineView> scope;         // recorded value, selection, contribution, statuses
  final List<BenchmarkEvidenceView> benchmarks;  // date, unit, price, source, userSupplied
  final List<FxEvidenceUsedView> fxRates;
  final AmountView base;                   // complete, subtotal or unknown
  final Money? threshold;
  final AmountKind amountKind;             // provisional, illustrative, none
  final Money? amount;
  final bool wasRounded;
  final String formulaKey;
  final String inputsDigest;
  final Money? allocatedTotal;
  final Money? remainingAfterUserAllocations; // provisional; see rules
  final bool allocationRulesApproved;      // false in this increment
  final List<String> labelKeys;            // selected-scope, provisional, unapproved-policy
}
```

Rules for consumers:
- Show `selectedScopeLabelKey` text and the provisional and unapproved labels with every assessment.
- While `isCertified` is false, never present `amount` as an obligation or a certified result.
- While `allocationRulesApproved` is false, `remainingAfterUserAllocations` may be shown only as "remaining after your allocations (provisional)", or omitted. It is never an outstanding balance (005 FR-023).
- `policyStatus = unknownToBuild` is restorable and displayable (D-09).

### Port contract tests

`test/zakat/planning_ports_test.dart` (004) checks the real adapters on a seeded encrypted database. 005 checks its consumers against fakes with the same types. A change to these types is a contract change in both specs.

## Infrastructure boundary

- `PlanningRepository`: encrypted transactions on the same DB owner as `LedgerRepository`; receipts; planning revision; the combined transaction for payment and expense.
- `LedgerHistoryReader`: the read-only 002 query that returns one revision-stamped history read model (plan).
- `PolicyEvaluator`: a thin wrapper around the 003 evaluation entry point in `hawl_evaluator.dart`. It is the only planning code that calls 003 evaluation.
- `Clock`, `IdGenerator`: the 002 ports. The clock supplies today and the device time zone for the default as-of date only.
- `Sha256`: the in-repo implementation (D-10).

## Security and failure behaviour

- Planning errors carry only allowlisted non-financial codes. No log, notification or diagnostic contains amounts, dates of financial events, names or notes.
- All planning reads and writes are gated behind the 002 unlock and initialization state. While the dataset is unavailable, every call returns `storageUnavailable` or `unavailable`.
- An evaluation exception becomes `unavailable(evaluationFailed)` for the planning section; the ledger keeps working.
- No planning call uses the network.
