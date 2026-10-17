# T004 ports and T020 CSV writer: evidence

**Recorded:** 2026-10-17
**Branch:** `005-backup-spike` (worktree `izakat-wt-005`, based on `8c0c23c`)
**Scope:** host only, synthetic data only. Pure Dart ports, placeholder adapters, test fakes and a CSV encoder. No schema, migration, UI, ARB, dependency wiring or `pubspec.yaml` change. No 004 code is imported or declared.

## Order note

The DAG lists T004 after T003 (schema v2) and T020 after T019 (report service). Both were built first, as pure code, by user direction on 2026-10-17:

- The ports need nothing from schema v2. `OcrFailure.status` maps to the existing `OcrStatus` in `capture_item.dart`, and `OcrRecognized` carries the existing domain `OcrText`.
- The CSV writer is a generic encoder: column IDs, typed cells and `meta` rows. T019 decides which rows a report contains; T021 wires delivery.
- `PaymentHistorySource` and `AssessmentReportSource` are **not** declared. 004 owns them (`specs/004-zakat-planning/contracts/planning.md`, 004 T014), and they have not landed. `reports/application/ports.dart` documents this and declares only `PdfRendererPort`. T019 consumes the 004 ports when they exist.

## Tests

Test-first: both suites were written first and failed to load because the port, adapter and writer files did not exist. Then the code was added.

| Suite | Result |
|---|---|
| `flutter test test/domain/ports_contract_test.dart` | 20/20 passed |
| `flutter test test/domain/csv_writer_test.dart` | 20/20 passed |
| `flutter test` (full host suite) | 1170/1170 passed (1130 before + 40) |
| `flutter analyze` | No issues found |
| `dart format --set-exit-if-changed lib test` | 0 changed |

Mutation check on the CSV writer: dropping CR from the formula guard, dropping the BOM, or not quoting CR each made the suite fail. The restored file passes.

## T004 done criteria

| Criterion | Evidence (`ports_contract_test.dart`) |
|---|---|
| Each port result variant is typed and carries no platform message text | Sealed results (`ImageSourceResult`, `OcrResult`, `DocumentImportResult`, `PdfRenderResult`) switched exhaustively in the test. Every refusal holds only an enum outcome, and `toString()` is `Type(code)`. `OcrRecognized.toString()` omits the OCR text. A source scan finds no `message`/`error`/`details`/`stackTrace` field in any port or adapter file. `DeliveryOutcome` matches the `export_history.outcome` codes. |
| `ManualEntryOcr` returns `unavailable` | Also declares `onDevice: true`; `status` is `OcrStatus.unavailable`. |
| `UnavailableImageSource` returns `unavailable` | For `pick`, `receiveShared` and `discover`. One class implements `ImageSourcePort`, `ShareIntakePort` and `SlipDiscoveryPort`. |
| `AppPrivateDelivery` returns `notAvailableInThisBuild` | For both `ExportMediaType.csv` and `.backup`. It keeps no reference to the bytes and writes nothing. |
| Release-active guard rejects an `OcrPort` with `info.onDevice == false` | `requireOnDeviceOcr` throws `StateError` for `FakeOcr(onDevice: false)` and returns on-device ports unchanged. A source check confirms it uses `if`/`throw`, not `assert`. |
| Fakes script each outcome, including limited, denied, revoked and cancelled | `FakeImageSource` (all 7 outcomes plus picked, in order, with a call log), `FakeOcr` (recognized plus each failure), `FakeDelivery` (each outcome, with a copy of the bytes) and `FakeDocumentImport` (picked stream plus each refusal). An exhausted script returns `unavailable` (`delivered` for `FakeDelivery`) and never invents data. |
| No package import beyond current dependencies; no adapter opens a socket | Every port and adapter file imports only `dart:typed_data` or relative files (checked by test). A scan finds no `Socket`, `HttpClient` or `MethodChannel`. |

Also covered: the media-type allowlist equals the `attachments` table (`image/jpeg`, `image/png`, `image/heic`, `image/webp`; exact lowercase match). `ImagePicked` rejects empty bytes and bytes over 15 MiB (D-07). Delivery names must be plain file names: no separator, no leading dot, at most 128 ASCII characters.

## T020 done criteria

| Criterion | Evidence (`csv_writer_test.dart`) |
|---|---|
| UTF-8 BOM and CRLF line endings | `EF BB BF` first; every record ends in CRLF, including the last; no bare LF. |
| RFC 4180 quoting of commas, quotes and newlines, checked by round-trip parsing | A strict in-test parser rejects bare CR, LF or quotes outside quoted fields. Comma, quote, `""`, LF, CRLF, lone CR, padding and empty values round-trip exactly. Only fields that need quotes are quoted. |
| Stable column IDs and `meta` rows | Header `record_type,key,value` plus snake_case report columns. `csvSummaryColumns` and `csvHistoryColumns` equal the data-model lists. `meta` rows come first, in `csvMetaKeys` order, with the scope statement, selection label, `generated_at` (UTC, seconds, `Z`), `as_of`, language, app version, `prototype`, `prototype_notice` and `encryption` ("not an encrypted backup"). `ExportMeta` rejects blank statements, non-UTC time, a bad language code and a prototype without its notice. |
| Exact decimal strings for THB and a 0-decimal currency, no `double` | THB 125000 → `1250.00`, 5 → `0.05`, 0 → `0.00`; JPY 1250 → `1250`. The int64 maximum gives `92233720368547758.07` (THB) and `9223372036854775807` (JPY). Negative amounts are rejected, because direction is a separate column. A source scan of `reports/domain` finds no `double` and no Flutter, IO or network import. |
| Unknown values are empty plus a status, never `0` | `CsvCell.empty` with a status column gives `,unknown`; omitted columns are empty. |
| Formula guard prefixes `=`, `+`, `-`, `@`, TAB and CR | Each gets a leading `'`, including in `meta` text. `a=1`, ` =1`, `1-1`, Thai text with an inner `-` and a full-width digit are unchanged. |
| Thai text is preserved | Thai words, SARA AM, Thai digits and `ธ.ค.` with an inner quote and comma round-trip byte for byte. |

The writer streams. The constructor emits the BOM, header and `meta` rows, and each `write` adds one encoded chunk to a `Sink<List<int>>`. It throws after `close`. `encodeCsv` builds the whole file in memory. Nothing writes a file.

## Decisions

- **Formula guard.** Prefix with `'`, per the plan and OWASP CSV-injection guidance. The apostrophe stays visible in spreadsheet apps; that is the accepted trade-off for leaving no cell interpretable as a formula. Only text cells are guarded. Amount and date cells are generated from typed values (digits, `.` and `-` between date digits) and cannot start with a trigger. A leading space, LF or a full-width sign (`＝`, `＋`) is not guarded, because the plan's list does not include them. Revisit if a target spreadsheet app evaluates them.
- **BOM.** Always written. Without it, Excel on Windows (including Thai locales) decodes UTF-8 CSV in the ANSI code page and garbles Thai. Tools that do not expect a BOM may show it in the first header cell; the column ID `record_type` stays recognisable.
- **`prototype_notice`.** The data model gives `prototype: true` "with the text …" but has only `key`/`value` columns. The flag stays machine-readable (`true`/`false`), and the text goes in its own `prototype_notice` row, present only while `prototype` is true. Localized statement text is passed in by the caller; the keys are fixed by the writer.
- **Amounts.** `CsvCell.amount` takes a 002 `Money` and uses `Money.toDecimalString()` (integer minor units, no `double`), so CSV amounts match the ledger's canonical decimal text.
- **Ports.** `DocumentImportPort.pickBackup` returns a byte stream rather than a path, so the restore stager copies into `staging/` before validation (T014, T029). A production `UnavailableDocumentImport` is added in `recovery/adapters/unavailable_document_import.dart`, which T004 does not list, so every port has an honest placeholder.
- **`PdfRendererPort`** takes the same `ExportMeta`, column IDs and `CsvRecord`s as the CSV writer, so a future renderer carries the same `meta` statements (T030). No adapter exists.

# T019 report service and T022 004 report adapters: evidence

**Recorded:** 2026-10-18, **host only**, synthetic data only, on `005-backup-spike` at `dc24747`. No schema, migration, UI, ARB, route, `dependencies.dart` or `pubspec.yaml` change. 004 types and adapters are consumed unchanged.

## Files

- `lib/features/reports/domain/report_models.dart`: the report models and their CSV rows (`summaryCsvRecords`, `historyCsvRecords`, `paymentCsvRecords`). Pure Dart.
- `lib/features/reports/application/report_service.dart`: `ReportService`. It reads over `LedgerService` (002) and the 004 ports, and runs the acknowledged in-memory CSV export through `ExportDeliveryPort`.
- `lib/features/reports/data/export_history_store.dart`: `LedgerExportHistoryLog`, which writes `export_history` rows with codes and instants only. Not in the T019 file list.
- `lib/features/reports/domain/csv_writer.dart`: adds `csvPaymentsColumns` (T022).
- `lib/features/reports/application/ports.dart`: comment only. The 004 ports have landed.
- `test/support/fake_report_sources.dart`: 004 port fakes and view builders.
- `test/data/report_service_test.dart`: T019, 19 tests.
- `test/data/zakat_report_sources_test.dart`: T022, 4 tests.

## Results

| Command | Result |
|---|---|
| `flutter test test/data/report_service_test.dart` | First failed to load, then 19/19 passed. |
| `flutter test test/data/zakat_report_sources_test.dart` | 4/4 passed. |
| `flutter test` (full host suite) | 1473/1473 passed (1450 + 23). |
| `flutter analyze` | No issues found. |
| `dart format --set-exit-if-changed lib test` | 0 changed. |

**Mutation check (T019 suite).** Each of these made the suite fail; the restored files pass:

- dropping the label-key enforcement;
- passing `remainingAfterUserAllocations` through without the approval flag;
- not zero-filling the CSV buffer;
- generating without an acknowledgement.

**Order.** T019 was test-first. The T022 suite was written after the T019 service, which already holds the mapping it exercises. Its first run failed only on test-side errors: a payment linked to an already-voided expense, and records compared by list identity.

## T019 criteria (real encrypted DB through `LedgerService`; 004 fakes)

- **469,000 / 340,000.**
  - Seed: on 1 March, cash 340,000 (full), fund 120,000 (undecided) and stocks 9,000 (excluded).
  - As of 20 March, `recordedWealth` is `{THB: 469000.00}` and complete. `selectedKnownSubtotal` is `{THB: 340000.00}` with `selectionComplete` false, and the label is `userSelected`.
  - The CSV `selection` row reads `469000.00`/`complete` and `340000.00`/`incomplete`.
- **Exclusions and undecided accounts.**
  - `excludedAccountIds` is `[stocks]` and `undecidedAccountIds` is `[fund]`.
  - `undecidedSelection` appears on the line and as an `issue` row.
  - The undecided fund's `selected_amount` is empty with status `undecided`, never `0`.
- **Valuation dates.** The fund has `lastValuationDate` 15 March. A summary as of 10 March shows none.
- **Filters reuse `queryHistory`.** `readHistory` with page size 2 returns the same operations, in order, as every `queryHistory` page for six filters: none, voided, account, type, date range and category.
- **Payments (fake source).** Each line has amount, currency, effective date, linked assessments (active allocations only), receipt flag, `also_recorded_as_spending`, ledger link, operation, advance review, note and state. The query passes through unchanged.
- **No amount still to be paid.**
  - No payment field or column holds a balance.
  - `remainingAfterAllocations` is null while `allocationRulesApproved` is false.
  - A source scan of the three report files finds no "outstanding".
- **Spending counted once.**
  - The line has `alsoRecordedAsSpending`, exported as `yes`.
  - The summary is identical with and without a payment source, and it never queries the source.
- **Assessments (fake source).**
  - Every line has `isCertified` false, `provisional` true, its `policyId` and its `policyStatus`.
  - The selected-scope and provisional keys are present, plus the unapproved-policy key unless the policy is approved. They are added when a source omits them.
  - `unknownToBuild` and approved-but-uncertified lines stay provisional.
- **No new money arithmetic.**
  - Totals are the 002 overview `AggregateView` values. The 31 March total of 467,740.00 comes from 002.
  - History turns signed movements into a direction and a magnitude, and nothing is summed.
- **Also covered.**
  - Without a wired 004 source, each section is `planningNotWired`.
  - 004 `notInstalled` and `storageUnavailable` map to codes, and a locked dataset makes every report and export `storageUnavailable`.
  - Results' `toString` is a code only.
  - The report files print nothing and import neither Flutter nor `dart:developer`.

**Export, service side, ahead of T021.**

- **Acknowledgement.** Without a warning-acknowledgement instant, nothing is generated, delivered or recorded.
- **Delivery.** With one, the CSV is built in memory and handed to the port as `izakat-<kind>-<date>.csv`, which passes `isDeliverableName`. The buffer is then zero-filled.
- **No files.** A recursive listing of the dataset directory is unchanged.
- **History.** An `export_history` row holds exactly `id`, `kind`, `warning_acknowledged_at_utc`, `outcome` and `created_at_utc`.
- **Outcomes.** `delivered`, `cancelled`, `failed`, `notAvailableInThisBuild` (`AppPrivateDelivery`) and a throwing port (recorded as `failed`) are all recorded.
- **Unreadable reports.** A report that cannot be read is neither generated nor recorded.
- **Advisory history.** A history write while the dataset is locked is dropped without throwing.

## T022 criteria (real 004 adapters on an FX-03 `PlanningHarness` dataset)

- **Schema mapped without change.** The reports consume 004's own `LedgerPaymentHistorySource` and `LedgerAssessmentReportSource`.
- **Payments.** The fixture has five payments: linked to an active expense, linked to a later-voided expense, created with its expense (allocated, advance review), unlinked, and voided.
  - Lines come in 004 order.
  - `alsoRecordedAsSpending` is set only for active links, and `linkedExpenseVoided` is set.
  - Each line has its snapshot link, and `receiptAttached` is false (004 T028).
  - Voided payments are left out by default.
- **No double count.** Payment-only records leave recorded wealth unchanged. A payment created with a 500.00 expense lowers it by exactly 500.00.
- **`csvPayments`.** The header is `record_type,key,value` plus `csvPaymentsColumns`. Values come from 004 (`createdExpense`, `yes`/`no`, `void`).
- **Assessments.**
  - Original and withdrawn lines both carry `provisional-2026.1`, `unapproved`, not certified, provisional, and 004's three label keys.
  - No line carries a remaining amount. Each carries scope, threshold, benchmarks and the allocated total.
  - `includeWithdrawn: false` passes through.
- **Backup round trip.**
  - The dataset is v3 with an estimate, a payment and an allocation. It is backed up, then restored over a clone that had recorded a later payment.
  - After the restore, the payments CSV bytes and the assessment lines are identical to the originals, and the later payment is gone.
  - The 004 tables and the manifest `policy_ids` were already in the round trip (T013/T015).
- **Locked.** Both sections report `storageUnavailable`.

## Decisions (T019/T022)

1. **No 005 adapter files.** 004 T014 shipped and owns the adapters (`zakat/data/planning_sources.dart`). `reports/adapters/zakat_*_source.dart` would duplicate them, so 005 consumes them directly. T022's own work is `csvPaymentsColumns`, the mapping in `report_models.dart` and its suite. Production wiring is T021.
2. **T022 ahead of T021.** T022's `Depends: T021` concerns the UI only.
3. **Export in the service.**
   - Built with T019: `exportCsv`, the delivery hand-off and `LedgerExportHistoryLog`.
   - Still T021's: the export sheet and fresh acknowledgement, the unavailable UI, `dependencies.dart` wiring, the widget tests and the app-storage scan with production delivery.
4. **Consistent reads.**
   - The summary is returned only when the overview (first non-pending `watchOverview` state), `readLedgerView` and the valuation `queryHistory` pages share one revision. It retries 3 times, then reports `revisionChanged`.
   - History restarts on `HistoryRevisionChanged`, and its account names come from a `readLedgerView` at the same revision.
5. **History lines.**
   - There is one line per account with a non-fee movement, so a transfer gives source `out` and destination `in`, each with the other endpoint as counterpart.
   - A fee goes on its payer's line, or on a fee-only line.
   - An observation gives one `observed` line.
   - The direction comes from the 002 movement sign.
6. **Negative values.** `CsvCell.amount` refuses negatives. A negative summary balance or subtotal is therefore an empty cell with status `negative`; the model keeps the signed value.
7. **Exclusions in CSV.** An excluded account is an empty selected amount with status `excluded`, per the plan's missing-value rule.
8. **No assessment export.**
   - `export_history.kind` allows only the three CSV kinds, so assessments are on-screen only; in CSV they appear only as `linked_assessment_short`.
   - `csvAssessments` would need a schema change and a decision.
9. **Labels.**
   - "Provisional" means not both certified and under an approved policy.
   - Required keys are added, never removed.
10. **Buffer.** It is zero-filled after the port returns. Adapters must copy any bytes they keep.

Open: `receiptAttached` waits for 004 T028; emulator, device, accessibility and privacy runs are deferred. T021 (screens, wiring, widget tests and the app-storage scan) was completed on 2026-10-18; it also changed how `readSummary` takes the first non-pending overview state (see `presentation.md`, "T021", decision 4).
