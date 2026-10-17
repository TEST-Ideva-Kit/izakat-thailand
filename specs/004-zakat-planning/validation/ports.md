# 004 ports consumed by 005 (T014; for 005 T019 and T022)

**Date:** 2026-10-17. **Policy:** `provisional-2026.1`, **UNAPPROVED**. Synthetic data only.

The ports live in `apps/mobile/lib/features/zakat/application/planning_ports.dart` (pure Dart). The real adapters are in `apps/mobile/lib/features/zakat/data/planning_sources.dart`. 005 imports the types from the ports file and provides fakes in its own `test/support/`. A change to any type below is a contract change in both specifications ([contracts](../contracts/planning.md)).

## Type list

| Type | Kind | Fields / members |
|---|---|---|
| `PlanningSourceUnavailable` | enum | `storageUnavailable`, `notInstalled` |
| `PlanningSourceException` | exception | `reason` (`PlanningSourceUnavailable`); `toString` is the code only |
| `PaymentHistorySource` | interface | `Future<PaymentHistoryResult> readPaymentHistory(PaymentHistoryQuery)` |
| `PaymentHistoryQuery` | value | `from`, `to` (inclusive `CalendarDate?`, effective date), `includeVoided` (default false) |
| `PaymentHistoryResult` | sealed | `PaymentHistoryAvailable(page)`, `PaymentHistoryUnavailable(reason)` |
| `PaymentHistoryPage` | value | `ledgerRevision`, `planningRevision`, `payments` (effective date, then payment ID) |
| `PaymentRecordView` | value | `paymentId`, `revision`, `state` (`PaymentState.confirmed`/`voided`), `amount`, `effectiveDate`, `note`, `ledgerLink` (`none`, `existingExpense`, `createdExpense`), `linkedOperationId`, `reflectedInBalances`, `linkedExpenseVoided`, `receiptAttached` (false until T028), `allocations` |
| `PaymentAllocationView` | value | `snapshotId`, `amount`, `state` (`active`, `withdrawn`), `advancePaymentReview` |
| `AssessmentReportSource` | interface | `Future<AssessmentReportResult> readAssessments(AssessmentReportQuery)`, `Future<Set<String>> referencedPolicyIds()` (throws `PlanningSourceException` when unavailable) |
| `AssessmentReportQuery` | value | `anniversaryFrom`, `anniversaryTo`, `includeSuperseded` (default true), `includeWithdrawn` (default true) |
| `AssessmentReportResult` | sealed | `AssessmentReportAvailable(planningRevision, assessments)` (anniversary, then snapshot ID), `AssessmentReportUnavailable(reason)` |
| `PolicyApprovalStatus` | enum | `unapproved`, `approved`, `unknownToBuild` |
| `AssessmentReportView` | value | `snapshotId`, `supersedesSnapshotId`, `supersededBySnapshotId`, `withdrawnReason`, `policyId`, `policyStatus`, `isCertified`, `conventionId`, `asOf`, `anniversary`, `hawlStart` (`PlanningDate`), `evidence`, `policyStatusCode`, `displayStatus`, `reasons`, `inputIssues`, `scope`, `benchmarks`, `fxRates`, `base` (`AmountView`: known, subtotal, unknown), `threshold`, `amountKind`, `amount`, `wasRounded`, `formulaKey`, `inputsDigest`, `allocatedTotal`, `remainingAfterUserAllocations`, `allocationRulesApproved` (false), `labelKeys` |
| `ScopeLineView` | value | `accountId`, `accountName`, `accountType`, `currency`, `recordedValue` (null when unknown), `selectionMode`, `specifiedAmount`, `selectionFreshness`, `contribution`, `contributionStatus`, `wasRounded`, `lastValuationDate`, `anniversaryConfirmation` |
| `BenchmarkEvidenceView` | value | `pointDate`, `priceDate`, `price`, `unitMassMg`, `purity`, `source`, `userSupplied` |
| `FxEvidenceUsedView` | value | `accountId`, `evidenceId` (the 002 evidence ID, or an implied-transfer rate ID), `rate` (quote per base) |

Re-exported for consumers: `AnniversaryConfirmation`, `ContributionStatus`, `SelectionFreshness`, `AllocationState`, `PaymentLedgerLink`, `PaymentState`, `AmountKind`, `AmountView`, `PlanningDate`.

Differences from the contract text: `PaymentState` is the 004 domain enum (`confirmed`, `voided`; stored as `void`); `evidence` and `policyStatusCode` are nullable for a snapshot saved without an evaluation; `ScopeLineView`, `BenchmarkEvidenceView` and `FxEvidenceUsedView` fields are defined here (the contract named only the types); `referencedPolicyIds()` reports unavailability by throwing `PlanningSourceException` because its return type is a plain set.

## Consumer rules (unchanged from the contract)

- `reflectedInBalances` maps to 005's `also_recorded_as_spending`. Never add a payment to spending totals; spending totals come from 002 only.
- Show the selected-scope, provisional and unapproved-policy labels (`labelKeys`) with every assessment. While `isCertified` is false, never present `amount` as a certified result or as something the user must pay.
- While `allocationRulesApproved` is false, show `remainingAfterUserAllocations` only as "remaining after your allocations (provisional)", or omit it.
- `policyStatus = unknownToBuild` is restorable and displayable (D-09).
- The ports are read-only, gated only by the 002 unlock and storage state (not by the planning availability guard), and return no platform message text.

## Evidence

`flutter test test/zakat/planning_ports_test.dart`: **7 passed** (2026-10-17, host, real encrypted database seeded through `LedgerService` and planning commands):
- `PaymentHistorySource` returns every field; orders by effective date then ID; filters by range and void state; `reflectedInBalances` is true only for a confirmed payment with an active linked expense (existing or created in the combined command), false with no link, with a voided linked expense (`linkedExpenseVoided` true) and for a voided payment; `receiptAttached` false; allocations with the advance-payment flag.
- `AssessmentReportSource` returns the original, its linked revision and a withdrawn estimate with links, labels, evidence, status codes, scope lines (including a USD account converted at a same-date rate), benchmark and FX evidence, `isCertified == false`, `allocationRulesApproved == false`, and filters by anniversary range, superseded and withdrawn state.
- `referencedPolicyIds()` is `{provisional-2026.1}` for the seed; a snapshot of a policy this build does not implement is returned with `unknownToBuild` and its ID is referenced.
- Both ports return `storageUnavailable` while the dataset is locked or closed; `referencedPolicyIds()` throws the coded exception.
- The ports file names no outstanding amount, obligation or message text, and imports no Flutter or IO code.

Full host suite with these tests: 1235 passed; see [persistence.md](persistence.md).
