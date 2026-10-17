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
