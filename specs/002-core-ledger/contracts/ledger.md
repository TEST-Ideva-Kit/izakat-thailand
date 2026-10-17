# In-process ledger contracts

**Status:** Proposed Dart interfaces and behavior; not existing SDK APIs. No HTTP API is required.

## Application boundary

Widgets communicate with feature view models. View models call `LedgerService` and receive immutable values; they do not execute SQL, access keys, or implement money arithmetic.

| Contract | Input | Output / invariant |
|---|---|---|
| `submit(command)` | Stable command ID, expected ledger revision, typed payload | `committed(receipt)`, `alreadyCommitted(receipt)`, `needsReview(issues)`, `validationError(fields)`, `conflict`, or `storageUnavailable`. Never partial success. |
| `saveDraft(draft)` | Draft with locally retained ID and source | Saved draft; no ledger revision change and no balance effect. |
| `loadEntry(id)` | Logical operation ID | Active revision plus audit history. |
| `watchOverview(query)` | As-of date, reporting currency | Revision-stamped view with per-currency totals, known selected subtotal, exclusions, incomplete reasons and pending state. |
| `queryHistory(filter, cursor)` | Account/date/type/category filters | Stable paginated display order; cursor bound to a ledger revision. Refresh on revision conflict. |
| `previewCorrection(command)` | Expected revision and proposed correction | Affected accounts/periods, changed derived adjustments, selection invalidations, errors; preview is not a write. Revalidate on submit. |
| `deleteLocalDataset(confirmation)` | Explicit in-app confirmation and current dataset ID | `complete` only after DB/sidecars/temp files/key removal checks; otherwise a resumable deletion error state. |

Command variants: create/update/archive account; post income/expense/refund/reversal; transfer/resolve transfer; confirm observation; confirm selection/ownership; configure/switch aggregation; revise/void operation. Deletion is separately authorized by its confirmation object and never a normal ledger command.

`Money`, `EffectiveDate`, `RateEvidence`, `Selection`, `ReviewIssue` and `OperationRevision` follow [data-model.md](../data-model.md). Do not encode uncertainty as null money that becomes zero in a widget. Use explicit resolved/incomplete/unavailable result types. All localized explanations map stable issue codes to Thai/English strings.

Date parsing returns `resolved`, `requiresConfirmation(candidates, originalText)` or `invalid`. A command with unresolved pasted/imported date evidence returns `needsReview`; only an explicit confirmed interpretation can be posted. A locale-derived candidate is not confirmation.

## Infrastructure boundary

- `LedgerRepository`: encrypted persistent transactions, receipts, revision reads and atomic projection publication. The domain's pure validation/replay functions have no Flutter/database/network dependency.
- `KeyStore`: create, retrieve, remove a dataset key using platform-protected storage. Returns absent, locked/unavailable, or corrupt separately; never supplies a default key.
- `Clock`: records audit instants; cannot supply missing effective transaction times.
- `IdGenerator`: cryptographically random identifiers; collisions rejected by unique constraints.
- `CurrencyRegistry`: supported codes/precision, versioned separately from religious policy.

No public-reference repository is needed in this increment. Later public-data retrieval must not accept a ledger/profile as a request parameter. No `SupabaseLedgerRepository` or backend financial-record endpoint is planned.

## Security and failure behavior

Typed domain errors may be displayed but must not include secret keys, SQL dumps, or full input payloads in logging. Any diagnostic event contains only an allowlisted non-financial code. Do not add production analytics or crash uploading in this increment.

Gate all financial reads/writes behind initialization/unlock state. Never bootstrap an empty database when an existing dataset cannot be decrypted. Screen state must clear on explicit lock/deletion; protected content must be obscured in app-switcher snapshots. Permission denial does not discard drafts or data.

Recovery is available without decrypting the database. `inspectLocalDataset()` returns state plus an opaque identity token bound to the non-financial bootstrap marker's dataset ID/generation, app-owned directory and key alias. `resetUnavailableDataset(token, confirmation)` uses the same deletion state machine as normal dataset deletion, but requires no balance reads or open database. Recheck identity before each destructive step. Changed/missing/inconsistent marker identity returns `recoveryConflict` and preserves files; never guess a scope from filenames. Outcomes are `complete`, `deletionPending` (retry the same token), `recoveryConflict` or `storageUnavailable`. Creation of a replacement is a separate explicit action after verified deletion. One narrower path exists for orphan keys: when there is no marker and no dataset file but app-owned keys of the strict alias shape remain (for example after an iOS reinstall), inspection reports `orphanKeys` and an explicitly confirmed `resetOrphanKeys` deletes exactly the inspected aliases and verifies their absence, re-checking before each deletion that no marker or file has appeared. It opens nothing. Any other unidentified state still yields no token.

The bootstrap marker is outside the encrypted DB and contains only random identity, schema-independent lifecycle state and generation, no financial data. Treat it as untrusted: validate app-private path/key scope and reject traversal or foreign aliases. Initialization persists marker identity before creating its key/database. A corrupt DB with a valid key or an I/O failure returns unavailable/recovery state, never an empty ledger or a zero total.

Acceptance tests call the same service contracts as the UI and inject interruptions at storage boundaries. In-memory tests complement, but never replace, actual encrypted database and device tests.
