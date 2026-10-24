# Capture and recovery data model

**Status:** Proposed implementation design, 2026-10-17. The backup container codec, manifest model and passphrase policy exist as pure domain code (T012). Since 2026-10-18 (T013–T016, host only), backups are written and verified, restores are staged and swapped, and bootstrap marker format 2 is in use. Also since 2026-10-18 (T003, T008, T009, host only), the schema step below is implemented as **schema v3**, together with the capture repository and service. See the implementation notes below.  
**Sources:** [Feature specification](spec.md), [plan](plan.md), [002 data model](../002-core-ledger/data-model.md), [PRD](../PRD.md).

All money, date and identity rules of the 002 data model apply unchanged:

- integer minor units and string parsing;
- effective-date evidence with original text;
- opaque random IDs and audit time that never orders transactions.

Everything below lives inside the encrypted DB unless the section says otherwise.

## Schema v2 (migration from v1)

> **Ordering note (2026-10-17, from 004):** 004 Zakat planning also adds one migration step. Version numbers are assigned when a step lands, per [004 data-model "Schema version ordering"](../004-zakat-planning/data-model.md#schema-version-ordering). By default 004 lands first as v2, and this step becomes v3, migrating from v2 with a real v2 fixture. Read "v2" and "v1" below as "this step" and "the previous landed version".

The first real upgrade step. It is added to `migrations.dart` as `version: 2` and is additive only: new tables and an extended `source` check. It runs in the existing single migration transaction and is tested against a real v1 fixture, including failure, rollback and reopen.

| Table | Main fields and constraints |
|---|---|
| `attachments` | `id` (random), `media_type` (`image/jpeg`, `image/png`, `image/heic`, `image/webp`; allowlist), `byte_length` (1…15 MiB), `sha256` (64 lowercase hex), `bytes` BLOB, `created_at_utc`. Unique `sha256`. No file path, original file name or EXIF parsing. |
| `capture_items` | `id`, `source` (`manual`, `image_pick`, `share`, `discovery`), `state` (`awaitingReview`, `confirming`, `posted`, `dismissed`), `attachment_id` nullable FK, `fingerprint` nullable (copy of the attachment `sha256`; unique where not null), `ocr_status` (`notRun`, `recognized`, `unavailable`, `unsupportedImage`, `failed`), `ocr_engine_id`/`ocr_engine_version` nullable, `ocr_text` nullable (encrypted DB only), `template_id`/`template_version` nullable, `pending_command_id` nullable, `pending_command` nullable (serialized command snapshot), `posted_operation_id` nullable FK to `operations`, `created_at_utc`, `updated_at_utc`, `row_version`. CHECKs: `confirming` ⇔ both `pending_*` set; `posted` ⇔ `posted_operation_id` set; `pending_*` null unless `confirming`. |
| `capture_fields` | `item_id` FK, `field` (`amount`, `currency`, `date`, `time`, `reference`, `counterparty_text`, `fee`), `state` (`read`, `notRead`, `ambiguous`, `userEntered`, `userCorrected`), `source_text` nullable (verbatim OCR span), `value` nullable (canonical string: decimal minor-unit string, ISO date, etc.), `candidates` nullable (JSON array for `ambiguous`), `original_read_value` nullable (kept when `userCorrected`). PK (`item_id`, `field`). `read`/`userEntered`/`userCorrected` require `value`; `notRead` requires `value` null. |
| `capture_duplicate_flags` | `item_id` FK, `kind` (`probableCandidate`, `probableOperation`), `other_item_id` or `other_operation_id`, `rule` (`amountDate`, `reference`), `resolved` (`open`, `confirmedDistinct`, `dismissedAsDuplicate`). Flags are evidence only. |
| `capture_links` | `operation_id` FK, `capture_item_id` FK, `attachment_id` nullable FK. Written in the inbox settle transaction after the ledger receipt. Unique `capture_item_id`. |
| `operation_attachments` | `operation_id` FK, `attachment_id` FK. Lets a manual entry carry an "unsupported slip" image. 004 adds its own payment-attachment link table. |
| `backup_history` | `id`, `kind` (`backup`, `restore`, `restoreSource`), `outcome` code, `container_version`, `schema_version`, `ledger_revision`, `created_at_utc`, `verified_at_utc` nullable, `outbox_name` nullable. No path, passphrase or amounts. |
| `export_history` | `id`, `kind` (`csvSummary`, `csvHistory`, `csvPayments`, `pdf*` reserved), `warning_acknowledged_at_utc`, `outcome` (`delivered`, `cancelled`, `notAvailableInThisBuild`, `failed`), `created_at_utc`. Never stores the exported content. |
| `restore_provenance` | `restored_at_utc`, `origin_dataset_id`, `backup_created_at_utc`, `container_version`, `source_schema_version`. One row per completed restore, carried by later backups. Written by restore preparation after any migration (T003, 2026-10-18). |

Changes to existing v1 tables:

- `operation_revisions.source` CHECK gains `slip`, and Dart `EntrySource` gains `slip`. SQLite cannot alter a CHECK in place, so this is a table rebuild inside the migration transaction. The task must preserve triggers and constraints and verify row counts and `foreign_key_check`.
- `settings` gains keys `backup_reminder_last_verified_at` and `capture_discovery_enabled` (default `false`, unused until D-08).

Size note: attachments make the DB and its backups larger. The 15 MiB per-image cap and the explicit delete action are the controls (D-07).

T003 implementation notes (2026-10-18, `ledger/data/ledger_database.dart`, `ledger/data/migrations.dart`; evidence and the full list in [validation/capture-persistence.md](validation/capture-persistence.md#decisions-and-deviations-recorded-for-review)):

- **Version.** The step is **schema v3** (`captureSchemaVersion`). It upgrades a real v2 fixture (004 planning) and, through every step, the v1 fixture. `payment_attachments` (004) is created here, per 004's ordering rule 4.
- **Upgrade transaction.** Every upgrade runs with foreign-key enforcement off, as SQLite's table rebuild requires, and must pass `PRAGMA foreign_key_check` before commit. `beforeOpen` checks again that enforcement is on.
- **Rebuilds.** `operation_revisions` and `settings` are rebuilt by Drift's `alterTable`: copy every row, drop, rename, then re-create the table's own indexes and triggers from their stored SQL. Every 002 and 004 trigger keeps its exact SQL.
- **Settings keys.** The new keys are camelCase (`backupReminderLastVerifiedAt`, `captureDiscoveryEnabled`), like the existing keys.
- **Keys and links.**
  - `capture_duplicate_flags` has PK `(item_id, position)`.
  - `capture_links` has PK `capture_item_id` with no foreign key to the item, because the link outlives a deleted item.
  - `restore_provenance` has a `restore_id` PK.
- **Extra CHECKs.**
  - `capture_items`: `(attachment_id IS NULL) = (fingerprint IS NULL)`, and OCR text and template only when recognized.
  - `backup_history.outcome`: letter-only codes. `outbox_name` must look like `izakat-backup-*.izkbak`.
  - `export_history.kind`: reserves `pdfSummary`, `pdfHistory` and `pdfPayments`.
- **Triggers** (12, `captureSchemaTriggers`):
  - links, backup history, export history and provenance are append-only;
  - `capture_items.row_version` advances by one per update;
  - a posted item is final;
  - a `confirming` item, or a posted item whose operation is not voided, cannot be deleted;
  - a duplicate decision is made once.
- **Fields.** `capture_fields` holds all seven fields per item. `pending_command` is JSON `{format: 1, expectedRevision, payload}` using the 002 draft payload codec, so the canonical digest is preserved.
- **Transfers.** An own-account transfer slip posts through `TransferPayload.entrySource = slip`. It is encoded only when not `manual`, so existing transfer digests are unchanged.

## Capture item state and invariants

```text
          import(bytes)            confirm()              receipt
(new) ──────────────────► awaitingReview ──────► confirming ──────► posted
                               │   ▲                 │
                     dismiss() │   │ definitive non-commit
                               ▼   │ (validationError/needsReview/conflict)
                           dismissed
any non-posted state ── delete() ──► row, fields, flags and unlinked attachment removed
```

**Import:**

1. Compute the fingerprint over the exact bytes.
2. If a non-deleted item has the same fingerprint, return `exactDuplicate(existingId)` and write nothing.
3. Otherwise insert the attachment and item in one transaction, then run OCR outside the transaction.
4. Store the fields and probable-duplicate flags in a second transaction.

If the app terminates between steps 3 and 4, the item keeps `ocr_status = notRun`. The inbox offers "Read again" or manual entry.

**Confirm:**

1. Validate the user choices.
2. Build the 002 command with a new command ID.
3. Persist `confirming`, the command ID and the snapshot.
4. Call `LedgerService.submit`.
5. Settle as in the plan.

**Launch recovery:** for every `confirming` item, resubmit the identical snapshot before showing the inbox.

**Invariants:**

- A capture item never contributes to any balance or projection.
- At most one operation is linked per item.
- A dismissed item keeps its fingerprint; a deleted one does not.
- A posted item cannot be deleted from the inbox until its operation is voided through the ledger. The link then remains as audit, and the item may be deleted.
- No field value is created from text that is not covered by a matched template rule.

**Probable-duplicate query (evidence only):** same currency and minor units, plus an effective date within ±1 calendar day, against other non-deleted items with a `read`/`user*` amount and date and against active confirmed operations. Separately, an identical non-empty `reference` value. Date-only comparison never uses audit time.

T007 implementation notes (2026-10-17, `capture/domain/duplicates.dart`):

- Amounts must be settled (`read`/`user*`) and are compared in minor units after parsing, not as text.
- A date may be settled or `ambiguous`; any offered reading within ±1 day counts. Otherwise most Thai slips, whose dates stay ambiguous until confirmation, could never be flagged.
- Posted items are not compared as candidates. Their active operation represents them, so a voided operation stops matching.
- References are compared after trimming; blank references never match.
- One flag per counterpart and rule. Flags start `open`; only an explicit user decision resolves one, once. Posting an item with open flags needs that decision (`confirmedDistinct`), and nothing is merged, dismissed or blocked automatically.

## Slip template contract

`SlipTemplate { id, version, displayName, matches(OcrText) → bool, extract(OcrText) → Map<Field, FieldResult> }`

- Templates are code plus fixtures, versioned. A template change bumps `version`. Stored items keep the version that produced them, and "Read again" re-parses the stored `ocr_text` with the current version.
- ~~The production registry ships empty (D-02).~~ **Changed 2026-10-24 (product-owner decision, D-02):** the production registry has no bank-specific template and the generic label-based Thai template `GENERIC-TH-LABELS` v1 (`capture/domain/generic_slip_template.dart`) as its fallback. Test templates are named `SYNTHETIC-*`, and their fixtures contain no real bank name, account number or person.
- **Template precedence (changed 2026-10-24).** `SlipTemplateRegistry(templates, fallback:)` holds bank-specific templates and at most one generic fallback; IDs are unique across both.
  - Exactly one matching bank-specific template is used, even when the generic template also matches.
  - Two or more matching bank-specific templates are still a conflict: the slip is unmatched (every field `notRead`), and the generic template does not settle it.
  - The generic template is used only when no bank-specific template matches and the generic template itself matches. Otherwise the slip is unmatched.
- **Generic template rules (2026-10-24).** Label sets adapted from thai-slip-ocr (MIT, Copyright (c) 2026 Wutthiwat; notice on the licence page).
  - Lines are trimmed, balance lines dropped first (as for every template), and NIKHAHIT + SARA AA composed to SARA AM.
  - It matches when a line starts with an amount label (not on a fee line) or a reference label.
  - Amount labels: จำนวนเงิน, จำนวน, ยอดรวมทั้งหมด, ยอดชำระทั้งหมด (and the OCR form ยอดชำระทังหมด), ยอดเงิน, `amount` (optionally after total/transfer/payment/paid/net) and `total`, optionally followed by `(บาท)`, `(THB)` or `(฿)`. Fee: ค่าธรรมเนียม, `fee`. Reference: เลขที่รายการ, เลขอ้างอิง, รหัสอ้างอิง, `reference`, `ref`, `ref no`. Counterparty: โอนไปยัง, ไปยัง, ผู้รับเงิน, ผู้รับ, `to`.
  - The value is the text after the label on the same line. If nothing follows the label, it is the first of the next two lines that parses, stopping at a fee line or another label. Non-empty text after a label that does not parse gives no value; later lines are not searched.
  - A line containing ค่าธรรมเนียม or `fee` is never an amount.
  - Amounts use the amount parser, which now also accepts a `฿` prefix. References are 6–60 letters, digits or hyphens with at least one digit, whitespace removed, digits kept verbatim. A counterparty is 2–100 characters with at least one letter.
  - A field is `read` only when every labelled value agrees (amounts compared in minor units). Otherwise it is `notRead`. The currency is `read` only from a marker on an agreeing amount.
  - Dates are found anywhere (numeric `d/m/y` with `/`, `.` or `-`, and Thai month names) and parsed by the rules below with the format never marked unambiguous, so the date is always `ambiguous` and needs confirmation. Disagreeing dates give `notRead`. No date defaults to now, and none is decoded from a reference.
  - The time field is never read.
- Thai date parsing:
  - Month abbreviations ม.ค. ก.พ. มี.ค. เม.ย. พ.ค. มิ.ย. ก.ค. ส.ค. ก.ย. ต.ค. พ.ย. ธ.ค. and full month names.
  - A year of 4 digits ≥2400 gives a BE candidate. A 2-digit year gives both BE-20xx and CE-20xx candidates.
  - Numeric `dd/mm/yy` gives both day/month orders when both are valid.
  - The result is always `ambiguous` unless exactly one valid candidate exists *and* the template marks the format as unambiguous.
- Amount parsing uses Thai and Latin digits (๐–๙ mapped to 0–9), an optional `,` grouping, `.` decimals and an optional `บาท`/`THB` marker. Excess fractional digits or an unknown currency give `notRead`, never rounding.

## Backup container

Binary file, extension `.izkbak`, media type `application/octet-stream`. All integers are unsigned big-endian.

| Offset | Size | Field | Rule |
|---|---|---|---|
| 0 | 8 | magic | `89 49 5A 4B 42 0D 0A 1A` (`\x89IZKB\r\n\x1A`; detects text-mode and truncation damage) |
| 8 | 2 | `container_version` | `1`. Higher means `incompatibleNewer`. |
| 10 | 2 | `header_length` | `80` for v1 |
| 12 | 1 | `cipher_scheme` | `1` = SQLite3MultipleCiphers `chacha20` (ChaCha20-Poly1305). Others mean `incompatibleFormat`. `2` is reserved for AEGIS if D-05 changes. |
| 13 | 1 | `kdf` | `1` = the scheme's PBKDF2-HMAC-SHA256 |
| 14 | 2 | reserved | `0` |
| 16 | 4 | `kdf_iter` | Written as `600000`. Accepted on restore in 100,000–10,000,000. |
| 20 | 4 | `page_size` | `4096` (must equal the live page size; checked in T001) |
| 24 | 8 | `payload_length` | Must equal file size − `header_length` |
| 32 | 4 | `flags` | bit 0: attachments present. Other bits must be 0. |
| 36 | 12 | reserved | zeros |
| 48 | 32 | `digest` | SHA-256 over bytes 0–47 followed by the entire payload |
| 80 | n | payload | SQLite3MultipleCiphers database encrypted under the passphrase |

**Decode order (T012).** The first failure wins, with these outcomes:

1. A file under 8 bytes or a wrong magic gives `notABackup`.
2. A correct magic in a file under 80 bytes is a truncated header and gives `damaged`.
3. `container_version` above 1 gives `incompatibleNewer`, and 0 gives `incompatibleFormat`.
4. `header_length` other than 80 gives `damaged`.
5. An unknown `cipher_scheme` or `kdf` gives `incompatibleFormat`.
6. Nonzero reserved bytes give `damaged`.
7. An unknown `flags` bit gives `incompatibleFormat`.
8. `kdf_iter` out of range gives `damaged`.
9. `page_size` other than 4096 gives `incompatibleFormat`.
10. A `payload_length` other than file size − 80 gives `damaged`.
11. A digest mismatch gives `damaged`.

`PRAGMA kdf_iter` returns text (`'600000'`), so readers parse it before comparing.

The plaintext header deliberately has no dataset ID, timestamp, app version, counts or file names. The digest detects accidental damage and truncation, so V3 can separate *damaged* from *wrong password*. It is not an authenticity claim, because an attacker can recompute it. Authenticity comes from the per-page Poly1305 tags plus `integrity_check`, `application_id` and manifest validation after decryption.

## Backup manifest

Table `backup_manifest(key TEXT PRIMARY KEY, value TEXT NOT NULL)` exists only in backup payloads. Restore drops it before the swap.

| Key | Value |
|---|---|
| `backup_format_version` | `1` |
| `app_version` | build name + number |
| `schema_version` | `dataset_meta.schema_version` at snapshot |
| `ledger_revision` | `dataset_meta.ledger_revision` at snapshot |
| `created_at_utc` | ISO-8601 instant |
| `origin_dataset_id` | random 32-hex dataset ID (not a device or user identifier) |
| `policy_ids` | JSON array of 004 policy identifiers referenced by stored assessments; `[]` until 004 exists |
| `record_counts` | JSON object of table to row count (accounts, operations, revisions, attachments, capture items, templates, assessments, payments) |
| `prototype` | `true` while the app is a synthetic-data prototype |

Value shapes (T012, `recovery/domain/backup_manifest.dart`): versions and counts are plain decimal integers, `app_version` is `x.y.z+n`, `created_at_utc` is an ISO-8601 instant ending in `Z`, `origin_dataset_id` is 32 lowercase hex, and `prototype` is `true`/`false`. `policy_ids` is a plain JSON array of unique lowercase IDs that start with a letter (such as `provisional-2026.1`), with no dependency on 004 code. `record_counts` keys come from `accounts`, `operations`, `operation_revisions`, `attachments`, `capture_items`, `templates`, `assessments` and `payments`, and its values are non-negative JSON integers. Restore requires exactly the keys above. An unknown or missing key, or a value outside its shape, gives `damaged`; a newer `backup_format_version` gives `incompatibleNewer`.

There are no amounts, account names, notes, categories, OCR text or dates of financial events. The manifest is shown to the user only after V4 succeeds.

## Backup passphrase

**D-06 is OPEN.** T012 implements the plan proposal: canonical form with U+0E4D U+0E32 → U+0E33, then 12–128 scalar values of printable ASCII or assigned Thai (U+0E01–U+0E3A, U+0E3F–U+0E5B). Key bytes are UTF-8 of the canonical form, supplied with `PRAGMA hexkey` and zero-filled after keying.

Regardless of D-06, a canonical passphrase beginning `raw:`, `x'` or `X'` is rejected at creation and at restore. SQLite3MultipleCiphers skips the KDF for those shapes (T001, [crypto-spike](validation/crypto-spike.md#keying-semantics)). Nothing about the passphrase is stored in the container, the manifest or `backup_history`.

## Directory layout

```text
<application support>/izakat_dataset/        # excluded from iCloud/iTunes, Android cloud backup and device transfer
  dataset.marker                             # non-financial bootstrap marker (format 2 below)
  ledger.db [-journal|-wal|-shm]
  capture_tmp/                               # adapter hand-off only; swept at launch; normally empty
  outbox/                                    # verified *.izkbak containers (≤3); *.part swept at launch
  outbox/tmp/                                # transient plaintext hand-off for a future delivery adapter; swept
  staging/<restoreId>/                       # container.part, payload.db, restored.db, previous.db*
```

The 002 `IoDatasetFileSystem` treats every non-marker entry as dataset content. Deletion therefore removes these subdirectories recursively and verifies their absence (FR-024).

## Bootstrap marker format 2

The 002 marker (format 1) keeps its fields: `format`, `datasetId`, `generation`, `keyAlias`, `state` in `{initializing, ready, deletionPending}`. Format 2 adds optional objects. The strict 002 field validation is extended rather than relaxed.

| Field | When present | Content |
|---|---|---|
| `restore` | S0–S3 | `{restoreId: 32 hex, newDatasetId: 32 hex, newGeneration: 1, newKeyAlias, phase: "prepared" \| "swapping"}` |
| `cleanup` | S4–S5 | `{retiredKeyAlias, restoreId}` |

Rules:

- `restore` and `cleanup` are mutually exclusive, and both are absent in `deletionPending`.
- A format-1 marker is read as format 2 without `restore`/`cleanup`, and the next write upgrades it.
- A newer marker format is never downgraded; an older app reports unavailable/recovery.
- Every alias and `restoreId` is validated against the strict 002 alias/ID shapes and the app-private path before any file or key operation.

T015 implementation notes (2026-10-18, `platform/dataset_bootstrap.dart`, `recovery/data/restore_swap.dart`):

- **Format choice.** A marker without a journal is still written as format 1; format 2 is written exactly when a journal is present. A format-2 marker without a journal is refused as non-canonical. This replaces "the next write upgrades it", so builds without restore support still read every marker outside a pending restore.
- **Journals in `deletionPending`.** A journal stays in `deletionPending` (amending "both absent in `deletionPending`"). Deletion removes the journal's key alias as well as the marker's.
- **Step order.** S0 is written before the new key and `restored.db` are created. Phase `swapping` is written after S1 and before the first rename. S2 moves the sidecars first, then `ledger.db`, as one unit; there is no hot-journal abort. S3 refuses while any `ledger.db-*` or `restored.db-*` sidecar exists. A rollback rewrites phase `prepared` after moving the files back.
- **Inconsistent facts** report `markerInvalid` (no new unavailable reason before T017).

**Resume table** (after launch, before normal open):

| Marker | `ledger.db` | `staging/<id>/previous.db` | `staging/<id>/restored.db` | Action |
|---|---|---|---|---|
| `restore.prepared` | present | absent | any | roll back: delete staging + new key, clear `restore` |
| `restore.swapping` | absent | present | present | roll back: rename `previous.db*` → `ledger.db*`, then as above |
| `restore.swapping` | present | present | absent | verify `ledger.db` opens with `newKeyAlias`, then roll forward to S4 |
| `restore.swapping` | present | absent | present | rename never started; roll back |
| `cleanup` | present | any | absent | finish S5 |
| any other combination | — | — | — | unavailable/recovery state; touch nothing |

## CSV export columns

Header row of stable IDs; display-language text appears only in values.

- **Common leading columns:** `record_type` (`meta`, `account`, `selection`, `entry`, `payment`, `issue`), `key`, `value`.
- **`csvSummary`:** `account_id_short`, `account_name`, `account_type`, `currency`, `recorded_amount`, `recorded_status`, `selection_mode` (`full`/`specified`/`excluded`/`undecided`), `selected_amount`, `selected_status`, `as_of`, `last_valuation_date`, `issues`.
- **`csvHistory`:** `effective_date`, `date_precision`, `entry_type`, `direction`, `account_name`, `counterpart_account_name`, `currency`, `amount`, `fee_amount`, `category`, `note`, `source` (`manual`/`template`/`pasted`/`slip`), `revision_state` (`active`/`void`), `operation_id_short`.
- **`csvPayments`:** columns defined from 004's payment record when available. The minimum from PRD FR-09 is `effective_date`, `currency`, `amount`, `linked_assessment_short`, `receipt_attached` (`yes`/`no`), `also_recorded_as_spending` (`yes`/`no`).
  - T022 (2026-10-18), from 004's `PaymentRecordView`: `payment_id_short`, `effective_date`, `date_precision`, `currency`, `amount`, `payment_state` (`confirmed`/`void`), `linked_assessment_short` (active allocations' snapshots, space-separated), `receipt_attached`, `also_recorded_as_spending` (004 `reflectedInBalances`), `linked_expense_voided`, `ledger_link` (`none`/`existingExpense`/`createdExpense`), `operation_id_short`, `advance_payment_review` (`yes`/`no`), `note`. No column holds an amount still to be paid.
- **`meta` rows:**
  - `scope_statement`: the "user-selected inputs" text from PRD FR-09;
  - `selection_label`: "Based on the assets and amounts you selected.";
  - `generated_at`, `as_of`, `language`, `app_version`;
  - `prototype`: `true`, with the text "synthetic-data prototype; not a Zakat determination";
  - `encryption`: `none — this file is not an encrypted backup`.

Unknown or incomplete values are empty with a `*_status` value; never `0`. Every user-text cell passes the formula-injection guard from the plan.

T020 implementation notes (2026-10-17, `reports/domain/csv_writer.dart`):

- The `prototype` row holds `true`/`false`. Its text goes in a separate `prototype_notice` row, present only while `prototype` is true, because a row has only `key` and `value`.
- `generated_at` is a UTC instant to the second (`2026-10-17T09:30:05Z`); `language` is a two-letter code.
- The guard prefix `'` stays visible in spreadsheet apps. A leading space or a full-width sign is not guarded. Details and the BOM rationale: [validation/ports-and-csv.md](validation/ports-and-csv.md#decisions).
