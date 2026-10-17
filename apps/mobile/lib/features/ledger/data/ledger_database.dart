/// Encrypted ledger schema (Drift) for the single local dataset.
///
/// Every table, including drafts and settings, lives in the encrypted
/// SQLite3MultipleCiphers database opened by `encrypted_connection.dart`.
/// Integrity is enforced by the schema itself: STRICT tables, CHECK
/// constraints mirroring the domain enums, unique receipt and revision keys,
/// and foreign keys (some deferred to commit time, so a revision cannot
/// commit without its receipt and an operation cannot point at a missing
/// revision). An opening balance is an operation; accounts have no balance
/// column. Derived projections carry the ledger revision they were built for.
///
/// This file has no Flutter import so the same schema can be driven from a
/// plain Dart process (host crash tests).
library;

import 'package:drift/drift.dart';

import 'migrations.dart';

part 'ledger_database.g.dart';

// Shared SQL fragments are repeated literally below: drift_dev reads table
// constraints from string literals at build time.
//
// Money is stored as signed int64 minor units plus a currency text
// `CODE:minorDigits:registryVersion` (the precision persisted with the
// value). Rationals are decimal BigInt text. Instants are UTC microseconds.

@DataClassName('DatasetMetaRow')
class DatasetMeta extends Table {
  IntColumn get singleton => integer()();
  TextColumn get datasetId => text()();
  IntColumn get generation => integer()();
  IntColumn get schemaVersion => integer()();
  IntColumn get ledgerRevision => integer()();
  IntColumn get createdAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {singleton};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (singleton = 1)',
    "CHECK (length(dataset_id) = 32 AND dataset_id NOT GLOB '*[^0-9a-f]*')",
    'CHECK (generation >= 1)',
    'CHECK (schema_version >= 1)',
    'CHECK (ledger_revision >= 0)',
  ];
}

/// Current state of an account. [currentRevision] must name its latest
/// `account_revisions` row (enforced by schema triggers, see migrations).
@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get currency => text()();
  BoolColumn get archived => boolean()();
  TextColumn get investmentSubtype => text().nullable()();
  TextColumn get tickerLabel => text().nullable()();
  IntColumn get currentRevision => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'CHECK (length(trim(name)) > 0)',
    "CHECK (type IN ('cash', 'bank', 'eWallet', 'investment'))",
    "CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (type = 'investment' OR "
        '(investment_subtype IS NULL AND ticker_label IS NULL))',
    'CHECK (current_revision >= 1)',
  ];
}

@DataClassName('AccountRevisionRow')
class AccountRevisions extends Table {
  TextColumn get accountId => text()();
  IntColumn get revision => integer()();
  IntColumn get previousRevision => integer().nullable()();
  TextColumn get commandId => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get currency => text()();
  BoolColumn get archived => boolean()();
  TextColumn get investmentSubtype => text().nullable()();
  TextColumn get tickerLabel => text().nullable()();
  TextColumn get reason => text().nullable()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {accountId, revision};

  @override
  List<Set<Column>> get uniqueKeys => [
    {commandId, accountId},
  ];

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK ((revision = 1 AND previous_revision IS NULL) OR '
        'previous_revision = revision - 1)',
    'CHECK (length(trim(name)) > 0)',
    "CHECK (type IN ('cash', 'bank', 'eWallet', 'investment'))",
    "CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    'FOREIGN KEY (account_id) REFERENCES accounts (id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'FOREIGN KEY (account_id, previous_revision) REFERENCES '
        'account_revisions (account_id, revision)',
    'FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) '
        'DEFERRABLE INITIALLY DEFERRED',
  ];
}

/// Logical operation identity. [currentRevision] must name its latest
/// revision (enforced by schema triggers, see migrations).
@DataClassName('OperationRow')
class Operations extends Table {
  TextColumn get id => text()();
  IntColumn get currentRevision => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'CHECK (current_revision >= 1)',
  ];
}

@DataClassName('OperationRevisionRow')
@TableIndex(name: 'operation_revisions_display', columns: {#displayKey})
@TableIndex(name: 'operation_revisions_date', columns: {#effectiveDate})
class OperationRevisions extends Table {
  TextColumn get operationId => text()();
  IntColumn get revision => integer()();
  IntColumn get parentRevision => integer().nullable()();
  TextColumn get commandId => text()();
  TextColumn get type => text()();
  TextColumn get state => text()();
  // Effective-date evidence.
  TextColumn get effectiveDate => text()();
  TextColumn get timeZoneId => text()();
  TextColumn get dateSource => text()();
  TextColumn get timePrecision => text()();
  IntColumn get localTimeSeconds => integer().nullable()();
  IntColumn get utcOffsetMinutes => integer().nullable()();
  IntColumn get instantUtcMicros => integer().nullable()();
  TextColumn get interpretationCalendar => text().nullable()();
  TextColumn get interpretationOrder => text().nullable()();
  TextColumn get interpretationText => text().nullable()();
  // Stable display order key (date, instant, operation ID); not chronology.
  TextColumn get displayKey => text()();
  TextColumn get entrySource => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get reason => text().nullable()();
  IntColumn get recordedAtUtc => integer()();
  TextColumn get linkedOperationId => text().nullable()();
  TextColumn get offsetsEntryType => text().nullable()();
  BoolColumn get hasOpeningCoverage => boolean()();
  TextColumn get openingPriorObservationId => text().nullable()();

  /// Confirmed basis balance of an ownership adjustment.
  IntColumn get basisMinor => integer().nullable()();
  TextColumn get basisCurrency => text().nullable()();

  @override
  Set<Column> get primaryKey => {operationId, revision};

  @override
  List<Set<Column>> get uniqueKeys => [
    {commandId, operationId},
  ];

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK ((revision = 1 AND parent_revision IS NULL) OR '
        'parent_revision = revision - 1)',
    "CHECK (type IN ('opening', 'income', 'expense', 'transfer', 'refund', "
        "'reversal', 'valuation', 'reconciliation', 'ownershipAdjustment'))",
    "CHECK (state IN ('confirmed', 'voided'))",
    "CHECK (effective_date GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK (length(time_zone_id) > 0)',
    "CHECK (date_source IN ('quickEntryDefault', 'userEntered', 'pasted', "
        "'template'))",
    "CHECK ((time_precision = 'dateOnly' AND local_time_seconds IS NULL AND "
        'utc_offset_minutes IS NULL AND instant_utc_micros IS NULL) OR '
        "(time_precision = 'instant' AND local_time_seconds BETWEEN 0 AND "
        '86399 AND utc_offset_minutes BETWEEN -1080 AND 1080 AND '
        'instant_utc_micros IS NOT NULL))',
    'CHECK ((interpretation_calendar IS NULL) = (interpretation_order IS NULL) '
        'AND (interpretation_order IS NULL) = (interpretation_text IS NULL))',
    "CHECK (interpretation_calendar IS NULL OR interpretation_calendar IN "
        "('gregorian', 'buddhistEra'))",
    "CHECK (interpretation_order IS NULL OR interpretation_order IN "
        "('yearMonthDay', 'dayMonthYear', 'monthDayYear'))",
    // 'slip' since schema v3 (005), which rebuilds this table.
    "CHECK (entry_source IN ('manual', 'template', 'pasted', 'slip'))",
    "CHECK (offsets_entry_type IS NULL OR offsets_entry_type IN ('opening', "
        "'income', 'expense', 'transfer', 'refund', 'reversal', 'valuation', "
        "'reconciliation', 'ownershipAdjustment'))",
    'CHECK (has_opening_coverage = 1 OR opening_prior_observation_id IS NULL)',
    'CHECK ((basis_minor IS NULL) = (basis_currency IS NULL))',
    "CHECK ((basis_minor IS NOT NULL) = (type = 'ownershipAdjustment'))",
    'FOREIGN KEY (operation_id) REFERENCES operations (id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'FOREIGN KEY (operation_id, parent_revision) REFERENCES '
        'operation_revisions (operation_id, revision)',
    'FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'FOREIGN KEY (linked_operation_id) REFERENCES operations (id) '
        'DEFERRABLE INITIALLY DEFERRED',
    // Categories are archived, never deleted, so history keeps its label.
    'FOREIGN KEY (category_id) REFERENCES categories (id) '
        'DEFERRABLE INITIALLY DEFERRED',
  ];
}

@DataClassName('MovementRow')
@TableIndex(name: 'movements_account', columns: {#accountId})
class Movements extends Table {
  TextColumn get operationId => text()();
  IntColumn get revision => integer()();
  IntColumn get position => integer()();
  TextColumn get accountId => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get amountCurrency => text()();
  TextColumn get role => text()();

  @override
  Set<Column> get primaryKey => {operationId, revision, position};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (position >= 0)',
    "CHECK (amount_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (role IN ('principal', 'fee', 'adjustment', 'opening', 'income', "
        "'expense', 'refund', 'reversal'))",
    "CHECK (role <> 'principal' OR amount_minor <> 0)",
    "CHECK (role <> 'fee' OR amount_minor < 0)",
    "CHECK (role <> 'income' OR amount_minor > 0)",
    "CHECK (role <> 'expense' OR amount_minor < 0)",
    "CHECK (role <> 'refund' OR amount_minor > 0)",
    "CHECK (role <> 'opening' OR amount_minor >= 0)",
    "CHECK (role <> 'adjustment' OR amount_minor <> 0)",
    'FOREIGN KEY (operation_id, revision) REFERENCES '
        'operation_revisions (operation_id, revision)',
    'FOREIGN KEY (account_id) REFERENCES accounts (id)',
  ];
}

@DataClassName('TransferDetailRow')
class TransferDetailsTable extends Table {
  @override
  String get tableName => 'transfer_details';

  TextColumn get operationId => text()();
  IntColumn get revision => integer()();
  TextColumn get sourceAccountId => text().nullable()();
  TextColumn get sourceUntrackedLabel => text().nullable()();
  TextColumn get destinationAccountId => text().nullable()();
  TextColumn get destinationUntrackedLabel => text().nullable()();
  BoolColumn get isComplete => boolean()();
  IntColumn get sourceAmountMinor => integer()();
  TextColumn get sourceAmountCurrency => text()();
  IntColumn get destinationAmountMinor => integer()();
  TextColumn get destinationAmountCurrency => text()();
  TextColumn get impliedRateBase => text().nullable()();
  TextColumn get impliedRateQuote => text().nullable()();
  TextColumn get impliedRateNumerator => text().nullable()();
  TextColumn get impliedRateDenominator => text().nullable()();
  TextColumn get suppliedRateId => text().nullable()();
  IntColumn get feeMinor => integer().nullable()();
  TextColumn get feeCurrency => text().nullable()();
  TextColumn get feeAccountId => text().nullable()();
  TextColumn get saleKind => text().nullable()();
  IntColumn get salePreMinor => integer().nullable()();
  TextColumn get salePreCurrency => text().nullable()();
  IntColumn get saleRemovedMinor => integer().nullable()();
  TextColumn get saleRemovedCurrency => text().nullable()();
  IntColumn get saleGrossMinor => integer().nullable()();
  TextColumn get saleGrossCurrency => text().nullable()();
  IntColumn get saleNetMinor => integer().nullable()();
  TextColumn get saleNetCurrency => text().nullable()();
  BoolColumn get saleFeeConfirmed => boolean().nullable()();

  @override
  Set<Column> get primaryKey => {operationId, revision};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK ((source_account_id IS NULL) <> (source_untracked_label IS NULL))',
    'CHECK ((destination_account_id IS NULL) <> '
        '(destination_untracked_label IS NULL))',
    'CHECK (source_account_id IS NOT NULL OR '
        'destination_account_id IS NOT NULL)',
    'CHECK (source_account_id IS NULL OR destination_account_id IS NULL OR '
        'source_account_id <> destination_account_id)',
    'CHECK (is_complete = (source_account_id IS NOT NULL AND '
        'destination_account_id IS NOT NULL))',
    'CHECK (source_amount_minor > 0 AND destination_amount_minor > 0)',
    "CHECK (source_amount_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (destination_amount_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    'CHECK ((implied_rate_base IS NULL) = (implied_rate_quote IS NULL) AND '
        '(implied_rate_quote IS NULL) = (implied_rate_numerator IS NULL) AND '
        '(implied_rate_numerator IS NULL) = (implied_rate_denominator IS NULL))',
    "CHECK (implied_rate_numerator IS NULL OR (implied_rate_numerator <> '' "
        "AND implied_rate_numerator NOT GLOB '*[^0-9]*' AND "
        "implied_rate_denominator <> '' AND "
        "implied_rate_denominator NOT GLOB '*[^0-9]*'))",
    'CHECK ((fee_minor IS NULL) = (fee_currency IS NULL) AND '
        '(fee_minor IS NULL) = (fee_account_id IS NULL))',
    'CHECK (fee_minor IS NULL OR fee_minor > 0)',
    "CHECK (sale_kind IS NULL OR sale_kind IN ('full', 'partial'))",
    'CHECK ((sale_kind IS NULL) = (sale_pre_minor IS NULL) AND '
        '(sale_kind IS NULL) = (sale_pre_currency IS NULL) AND '
        '(sale_kind IS NULL) = (sale_removed_minor IS NULL) AND '
        '(sale_kind IS NULL) = (sale_removed_currency IS NULL) AND '
        '(sale_kind IS NULL) = (sale_gross_minor IS NULL) AND '
        '(sale_kind IS NULL) = (sale_gross_currency IS NULL) AND '
        '(sale_kind IS NULL) = (sale_fee_confirmed IS NULL))',
    'CHECK ((sale_net_minor IS NULL) = (sale_net_currency IS NULL) AND '
        '(sale_net_minor IS NULL OR sale_kind IS NOT NULL))',
    'FOREIGN KEY (operation_id, revision) REFERENCES '
        'operation_revisions (operation_id, revision)',
    'FOREIGN KEY (source_account_id) REFERENCES accounts (id)',
    'FOREIGN KEY (destination_account_id) REFERENCES accounts (id)',
    'FOREIGN KEY (fee_account_id) REFERENCES accounts (id)',
    'FOREIGN KEY (supplied_rate_id) REFERENCES fx_evidence (id) '
        'DEFERRABLE INITIALLY DEFERRED',
  ];
}

@DataClassName('ObservationRow')
class Observations extends Table {
  TextColumn get operationId => text()();
  IntColumn get revision => integer()();
  TextColumn get accountId => text()();
  IntColumn get targetMinor => integer()();
  TextColumn get targetCurrency => text()();
  TextColumn get kind => text()();
  TextColumn get priorObservationId => text().nullable()();

  @override
  Set<Column> get primaryKey => {operationId, revision};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (target_minor >= 0)',
    "CHECK (target_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (kind IN ('valuation', 'reconciliation'))",
    'FOREIGN KEY (operation_id, revision) REFERENCES '
        'operation_revisions (operation_id, revision)',
    'FOREIGN KEY (account_id) REFERENCES accounts (id)',
  ];
}

/// Same-day coverage claims of an observation or an opening. Covered IDs may
/// name commands not yet posted (domain decision 2), so they carry no
/// foreign key. [pinnedRevision] records the covered operation's revision
/// at write time when it existed. It is audit-only: replay deliberately
/// recomputes an observation's derived adjustment from the covered
/// operation's *current* revision (a correction of covered history keeps the
/// target and changes the adjustment), and the correction preview reports
/// that change, so the pin is not decoded into the domain.
@DataClassName('ObservationCoverageRow')
class ObservationCoverageTable extends Table {
  @override
  String get tableName => 'observation_coverage';

  TextColumn get operationId => text()();
  IntColumn get revision => integer()();
  TextColumn get scope => text()();
  TextColumn get disposition => text()();
  IntColumn get position => integer()();
  TextColumn get coveredOperationId => text()();
  IntColumn get pinnedRevision => integer().nullable()();

  @override
  Set<Column> get primaryKey => {
    operationId,
    revision,
    scope,
    disposition,
    position,
  };

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (scope IN ('observation', 'opening'))",
    "CHECK (disposition IN ('included', 'excluded'))",
    'CHECK (position >= 0)',
    'CHECK (length(covered_operation_id) BETWEEN 1 AND 64 AND '
        "covered_operation_id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'FOREIGN KEY (operation_id, revision) REFERENCES '
        'operation_revisions (operation_id, revision)',
  ];
}

@DataClassName('OwnershipEvidenceRow')
class OwnershipEvidenceTable extends Table {
  @override
  String get tableName => 'ownership_evidence';

  TextColumn get operationId => text()();
  IntColumn get revision => integer()();
  TextColumn get accountId => text()();
  IntColumn get wholeMinor => integer()();
  TextColumn get wholeCurrency => text()();
  TextColumn get shareNumerator => text()();
  TextColumn get shareDenominator => text()();
  IntColumn get ownedMinor => integer()();
  TextColumn get ownedCurrency => text()();
  TextColumn get exactNumerator => text()();
  TextColumn get exactDenominator => text()();
  BoolColumn get wasRounded => boolean()();

  @override
  Set<Column> get primaryKey => {operationId, revision};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (whole_minor >= 0 AND owned_minor >= 0)',
    'CHECK (whole_currency = owned_currency)',
    "CHECK (owned_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (share_numerator <> '' AND share_numerator NOT GLOB '*[^0-9]*' AND "
        "share_denominator <> '' AND share_denominator NOT GLOB '*[^0-9]*')",
    'FOREIGN KEY (operation_id, revision) REFERENCES '
        'operation_revisions (operation_id, revision)',
    'FOREIGN KEY (account_id) REFERENCES accounts (id)',
  ];
}

@DataClassName('SelectionRevisionRow')
class SelectionRevisions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text()();
  TextColumn get currency => text()();
  TextColumn get effectiveDate => text()();
  TextColumn get timeZoneId => text()();
  TextColumn get dateSource => text()();
  TextColumn get timePrecision => text()();
  IntColumn get localTimeSeconds => integer().nullable()();
  IntColumn get utcOffsetMinutes => integer().nullable()();
  IntColumn get instantUtcMicros => integer().nullable()();
  TextColumn get interpretationCalendar => text().nullable()();
  TextColumn get interpretationOrder => text().nullable()();
  TextColumn get interpretationText => text().nullable()();
  TextColumn get mode => text()();
  IntColumn get specifiedMinor => integer().nullable()();
  TextColumn get rationale => text().nullable()();
  TextColumn get priorRevisionId => text().nullable()();
  BoolColumn get hasFingerprint => boolean()();
  TextColumn get fingerprintCurrency => text().nullable()();
  IntColumn get fingerprintOwnedMinor => integer().nullable()();
  TextColumn get fingerprintContributors => text().nullable()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (effective_date GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK (length(time_zone_id) > 0)',
    "CHECK (date_source IN ('quickEntryDefault', 'userEntered', 'pasted', "
        "'template'))",
    "CHECK ((time_precision = 'dateOnly' AND local_time_seconds IS NULL AND "
        'utc_offset_minutes IS NULL AND instant_utc_micros IS NULL) OR '
        "(time_precision = 'instant' AND local_time_seconds BETWEEN 0 AND "
        '86399 AND utc_offset_minutes BETWEEN -1080 AND 1080 AND '
        'instant_utc_micros IS NOT NULL))',
    'CHECK ((interpretation_calendar IS NULL) = (interpretation_order IS NULL) '
        'AND (interpretation_order IS NULL) = (interpretation_text IS NULL))',
    "CHECK (mode IN ('full', 'specified', 'excluded', 'undecided'))",
    "CHECK ((mode = 'specified') = (specified_minor IS NOT NULL))",
    'CHECK (specified_minor IS NULL OR specified_minor >= 0)',
    'CHECK (has_fingerprint = (fingerprint_currency IS NOT NULL) AND '
        'has_fingerprint = (fingerprint_owned_minor IS NOT NULL) AND '
        'has_fingerprint = (fingerprint_contributors IS NOT NULL))',
    'FOREIGN KEY (account_id) REFERENCES accounts (id)',
    'FOREIGN KEY (prior_revision_id) REFERENCES selection_revisions (id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) '
        'DEFERRABLE INITIALLY DEFERRED',
  ];
}

@DataClassName('AggregationGroupRow')
class AggregationGroups extends Table {
  TextColumn get id => text()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) '
        'DEFERRABLE INITIALLY DEFERRED',
  ];
}

/// A member belongs to at most one group (unique account), and each group
/// has exactly one total account (partial unique index).
@DataClassName('AggregationMemberRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX aggregation_members_one_total '
  "ON aggregation_members (group_id) WHERE role = 'total'",
)
class AggregationMembers extends Table {
  TextColumn get groupId => text()();
  TextColumn get accountId => text()();
  TextColumn get role => text()();
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {groupId, accountId};

  @override
  List<Set<Column>> get uniqueKeys => [
    {accountId},
    {groupId, role, position},
  ];

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (role IN ('total', 'holding'))",
    'CHECK (position >= 0)',
    'FOREIGN KEY (group_id) REFERENCES aggregation_groups (id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'FOREIGN KEY (account_id) REFERENCES accounts (id)',
  ];
}

@DataClassName('AggregationRevisionRow')
class AggregationRevisions extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text()();
  TextColumn get effectiveDate => text()();
  TextColumn get representation => text()();
  TextColumn get priorRevisionId => text().nullable()();
  TextColumn get reason => text().nullable()();
  IntColumn get reconciledMinor => integer().nullable()();
  TextColumn get reconciledCurrency => text().nullable()();
  TextColumn get adjustmentAccountId => text().nullable()();
  IntColumn get adjustmentMinor => integer().nullable()();
  TextColumn get adjustmentCurrency => text().nullable()();
  TextColumn get adjustmentReason => text().nullable()();

  /// The operation that posted the explained adjustment into the newly
  /// active representation, when the adjustment targets it.
  TextColumn get adjustmentOperationId => text().nullable()();

  /// The earlier choice this revision corrects; at most one successor.
  TextColumn get supersedesId => text().nullable().unique()();
  TextColumn get reviewStatus => text()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (effective_date GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK (representation IN ('total', 'holdings'))",
    'CHECK ((reconciled_minor IS NULL) = (reconciled_currency IS NULL))',
    'CHECK ((adjustment_account_id IS NULL) = (adjustment_minor IS NULL) AND '
        '(adjustment_minor IS NULL) = (adjustment_currency IS NULL) AND '
        '(adjustment_minor IS NULL) = (adjustment_reason IS NULL))',
    'CHECK (adjustment_minor IS NULL OR reconciled_minor IS NOT NULL)',
    'CHECK (adjustment_operation_id IS NULL OR adjustment_minor IS NOT NULL)',
    'FOREIGN KEY (adjustment_operation_id) REFERENCES operations (id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'CHECK (supersedes_id IS NULL OR supersedes_id <> id)',
    'FOREIGN KEY (supersedes_id) REFERENCES aggregation_revisions (id)',
    "CHECK (review_status IN ('notRequired', 'reconciled'))",
    "CHECK ((review_status = 'reconciled') = (reconciled_minor IS NOT NULL))",
    'FOREIGN KEY (group_id) REFERENCES aggregation_groups (id)',
    'FOREIGN KEY (prior_revision_id) REFERENCES aggregation_revisions (id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'FOREIGN KEY (adjustment_account_id) REFERENCES accounts (id)',
    'FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) '
        'DEFERRABLE INITIALLY DEFERRED',
  ];
}

@DataClassName('FxEvidenceRow')
class FxEvidence extends Table {
  TextColumn get id => text()();
  TextColumn get base => text()();
  TextColumn get quote => text()();
  TextColumn get rateNumerator => text()();
  TextColumn get rateDenominator => text()();
  TextColumn get asOf => text()();
  TextColumn get origin => text()();
  TextColumn get source => text()();
  BoolColumn get userSupplied => boolean()();
  IntColumn get recordedAtUtc => integer()();
  IntColumn get ledgerRevision => integer()();

  /// Earlier standalone evidence this row replaces (a mistaken rate). The
  /// replaced row is kept for audit but no longer used for reporting.
  TextColumn get replacesId => text().nullable().unique()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (length(id) BETWEEN 1 AND 128)',
    "CHECK (base GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (quote GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    'CHECK (substr(base, 1, 3) <> substr(quote, 1, 3))',
    "CHECK (rate_numerator <> '' AND rate_numerator NOT GLOB '*[^0-9]*' AND "
        "rate_numerator NOT GLOB '0*' AND rate_denominator <> '' AND "
        "rate_denominator NOT GLOB '*[^0-9]*' AND "
        "rate_denominator NOT GLOB '0*')",
    "CHECK (as_of GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK (origin IN ('userSupplied', 'impliedFromTransfer'))",
    'CHECK (user_supplied = 1)',
    'CHECK (ledger_revision >= 1)',
    'CHECK (replaces_id IS NULL OR replaces_id <> id)',
    'FOREIGN KEY (replaces_id) REFERENCES fx_evidence (id)',
  ];
}

/// Retirement of a standalone FX evidence record without replacement: the
/// record stays for audit and is no longer used for reporting.
@DataClassName('FxRetirementRow')
class FxEvidenceRetirements extends Table {
  TextColumn get evidenceId => text()();
  TextColumn get reason => text()();
  IntColumn get recordedAtUtc => integer()();
  IntColumn get ledgerRevision => integer()();

  @override
  Set<Column> get primaryKey => {evidenceId};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(reason)) > 0)',
    'CHECK (ledger_revision >= 1)',
    'FOREIGN KEY (evidence_id) REFERENCES fx_evidence (id)',
  ];
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get archived => boolean()();
  IntColumn get createdAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'CHECK (length(trim(name)) > 0)',
  ];
}

@DataClassName('TemplateRow')
class Templates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get accountId => text().nullable()();
  IntColumn get amountMinor => integer().nullable()();
  TextColumn get amountCurrency => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get recurrenceDay => integer().nullable()();
  TextColumn get recurrenceStartsOn => text().nullable()();
  TextColumn get recurrenceEndsOn => text().nullable()();
  BoolColumn get archived => boolean()();
  IntColumn get updatedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'CHECK (length(trim(name)) > 0)',
    "CHECK (type IN ('income', 'expense'))",
    'CHECK ((amount_minor IS NULL) = (amount_currency IS NULL))',
    'CHECK (amount_minor IS NULL OR amount_minor > 0)',
    'CHECK ((recurrence_day IS NULL) = (recurrence_starts_on IS NULL))',
    'CHECK (recurrence_day IS NULL OR recurrence_day BETWEEN 1 AND 31)',
    'CHECK (recurrence_ends_on IS NULL OR (recurrence_starts_on IS NOT NULL '
        'AND recurrence_ends_on >= recurrence_starts_on))',
    'FOREIGN KEY (account_id) REFERENCES accounts (id)',
    'FOREIGN KEY (category_id) REFERENCES categories (id)',
  ];
}

/// Encrypted drafts. A draft never changes the ledger revision or balances.
/// [commandId] is the stable retry identity of its eventual submission.
@DataClassName('DraftRow')
class Drafts extends Table {
  TextColumn get id => text()();
  TextColumn get commandId => text().unique()();
  TextColumn get kind => text()();
  IntColumn get formatVersion => integer()();
  TextColumn get body => text()();
  TextColumn get missingFields => text()();
  TextColumn get reviewCodes => text()();
  TextColumn get templateId => text().nullable()();
  TextColumn get occurrenceId => text().nullable().unique()();
  IntColumn get createdAtUtc => integer()();
  IntColumn get updatedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'CHECK (length(command_id) BETWEEN 1 AND 64 AND '
        "command_id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (kind IN ('entry', 'command', 'form'))",
    'CHECK (format_version >= 1)',
    'CHECK (json_valid(body))',
    'CHECK (updated_at_utc >= created_at_utc)',
    'FOREIGN KEY (template_id) REFERENCES templates (id)',
  ];
}

/// Template occurrences already handled: drafted (a draft was created from
/// it, whatever happened to the draft later) or dismissed. Recurrence never
/// offers a handled occurrence again. Local state, outside the ledger
/// revision, like drafts.
@DataClassName('TemplateOccurrenceRow')
class TemplateOccurrences extends Table {
  TextColumn get occurrenceId => text()();
  TextColumn get templateId => text()();
  TextColumn get state => text()();
  IntColumn get handledAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {occurrenceId};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (state IN ('drafted', 'dismissed'))",
    "CHECK (occurrence_id GLOB template_id || "
        "'@[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'FOREIGN KEY (template_id) REFERENCES templates (id)',
  ];
}

@DataClassName('CommandReceiptRow')
class CommandReceipts extends Table {
  TextColumn get commandId => text()();
  TextColumn get kind => text()();
  TextColumn get payloadDigest => text()();
  IntColumn get resultingRevision => integer().unique()();
  IntColumn get committedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {commandId};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (length(command_id) BETWEEN 1 AND 64 AND '
        "command_id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (kind IN ('createAccount', 'updateAccount', 'archiveAccount', "
        "'recordOpening', 'postIncome', 'postExpense', 'postRefund', "
        "'postReversal', 'transfer', 'resolveTransfer', 'confirmObservation', "
        "'confirmSelection', 'confirmOwnership', 'configureAggregation', "
        "'switchAggregation', 'reviseOperation', 'voidOperation', "
        "'recordSale', 'recordFxEvidence', 'adjustOwnership', "
        "'reviseRepresentation', 'retireFxEvidence'))",
    'CHECK (length(payload_digest) > 0)',
    'CHECK (resulting_revision >= 1)',
  ];
}

@DataClassName('ReceiptOperationRow')
class ReceiptOperations extends Table {
  TextColumn get commandId => text()();
  IntColumn get position => integer()();
  TextColumn get operationId => text()();

  @override
  Set<Column> get primaryKey => {commandId, position};

  @override
  List<Set<Column>> get uniqueKeys => [
    {commandId, operationId},
  ];

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (position >= 0)',
    'FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'FOREIGN KEY (operation_id) REFERENCES operations (id) '
        'DEFERRABLE INITIALLY DEFERRED',
  ];
}

/// Rebuildable per-account balances; never authoritative. A row is valid
/// only for [inputRevision]; [stale] marks rows invalidated by a commit.
@DataClassName('BalanceProjectionRow')
class BalanceProjection extends Table {
  TextColumn get accountId => text()();
  TextColumn get asOf => text()();
  IntColumn get inputRevision => integer()();
  BoolColumn get stale => boolean()();
  BoolColumn get known => boolean()();
  IntColumn get balanceMinor => integer().nullable()();
  TextColumn get balanceCurrency => text().nullable()();
  TextColumn get unknownReason => text().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, asOf};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (as_of GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK (input_revision >= 0)',
    'CHECK (known = (balance_minor IS NOT NULL) AND '
        'known = (balance_currency IS NOT NULL) AND '
        'known = (unknown_reason IS NULL))',
    'FOREIGN KEY (account_id) REFERENCES accounts (id)',
  ];
}

@DataClassName('ReviewItemRow')
class ReviewItems extends Table {
  IntColumn get id => integer()();
  TextColumn get asOf => text()();
  TextColumn get code => text()();
  TextColumn get subjects => text()();
  IntColumn get inputRevision => integer()();
  BoolColumn get stale => boolean()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (as_of GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK (length(code) > 0)',
    'CHECK (input_revision >= 0)',
  ];
}

/// Local preferences. Keys are allowlisted; no financial preference is ever
/// kept in unencrypted platform preferences.
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};

  @override
  bool get isStrict => true;

  // The last two keys since schema v3 (005), which rebuilds this table.
  @override
  List<String> get customConstraints => [
    "CHECK (\"key\" IN ('language', 'displayCurrency', 'lastAccountId', "
        "'lastCategoryId', 'backupReminderLastVerifiedAt', "
        "'captureDiscoveryEnabled'))",
  ];
}

// ---------------------------------------------------------------------------
// Schema v2: 004 Zakat planning (provisional). Additive tables only; no 002
// table is altered. History tables are append-only (triggers in
// migrations.dart). Rows written by a planning command reference its
// planning receipt with a deferred foreign key, as 002 rows reference
// `command_receipts`. Every amount here is a provisional planning value or
// a copy of a value used by a saved estimate; no balance other views read.

/// The planning revision (singleton). Advanced only by one, with a matching
/// planning receipt (trigger).
@DataClassName('PlanningMetaRow')
class PlanningMeta extends Table {
  IntColumn get singleton => integer()();
  IntColumn get planningRevision => integer()();
  IntColumn get createdAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {singleton};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (singleton = 1)',
    'CHECK (planning_revision >= 0)',
  ];
}

@DataClassName('PlanningReceiptRow')
class PlanningCommandReceipts extends Table {
  TextColumn get commandId => text()();
  TextColumn get kind => text()();
  TextColumn get payloadDigest => text()();
  IntColumn get resultingPlanningRevision => integer().unique()();

  /// The 002 command committed in the same transaction (combined
  /// payment-and-expense command only).
  TextColumn get ledgerCommandId => text().nullable().unique()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {commandId};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (length(command_id) BETWEEN 1 AND 64 AND '
        "command_id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (kind IN ('recordBenchmarkPrice', 'replaceBenchmarkPrice', "
        "'retireBenchmarkPrice', 'assertStartDate', 'reviseStartAssertion', "
        "'withdrawStartAssertion', 'saveSnapshot', 'withdrawSnapshot', "
        "'recordPayment', 'recordPaymentWithExpense', 'revisePayment', "
        "'voidPayment', 'allocatePayment', 'withdrawAllocation'))",
    'CHECK (length(payload_digest) > 0)',
    'CHECK (resulting_planning_revision >= 1)',
    "CHECK ((ledger_command_id IS NOT NULL) = "
        "(kind = 'recordPaymentWithExpense'))",
    'FOREIGN KEY (ledger_command_id) REFERENCES command_receipts '
        '(command_id) DEFERRABLE INITIALLY DEFERRED',
  ];
}

/// A user-entered dated gold price. Unit mass and purity are copies of the
/// 003 unit table at entry time.
@DataClassName('BenchmarkPriceRow')
class BenchmarkPrices extends Table {
  TextColumn get id => text()();
  TextColumn get priceDate => text()();
  TextColumn get currency => text()();
  IntColumn get priceMinor => integer()();
  TextColumn get unitCode => text()();
  IntColumn get unitMassMg => integer()();
  TextColumn get purityNumerator => text()();
  TextColumn get purityDenominator => text()();
  TextColumn get source => text()();
  BoolColumn get userSupplied => boolean()();
  TextColumn get replacesId => text().nullable().unique()();

  /// Why the replaced record was corrected; set exactly for a replacement.
  TextColumn get replacementReason => text().nullable()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (price_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK (currency GLOB 'THB:2:[0-9]*')",
    'CHECK (price_minor > 0)',
    "CHECK (unit_code IN ('fineGram', 'thaiBar965'))",
    'CHECK (unit_mass_mg > 0)',
    "CHECK (purity_numerator <> '' AND purity_numerator NOT GLOB '*[^0-9]*' "
        "AND purity_numerator NOT GLOB '0*' AND purity_denominator <> '' AND "
        "purity_denominator NOT GLOB '*[^0-9]*' AND "
        "purity_denominator NOT GLOB '0*' AND "
        'length(purity_numerator) <= 18 AND length(purity_denominator) <= 18 '
        'AND CAST(purity_numerator AS INTEGER) <= '
        'CAST(purity_denominator AS INTEGER))',
    'CHECK (length(trim(source)) > 0)',
    'CHECK (user_supplied = 1)',
    'CHECK (replaces_id IS NULL OR replaces_id <> id)',
    'CHECK ((replaces_id IS NULL) = (replacement_reason IS NULL))',
    'CHECK (replacement_reason IS NULL OR '
        'length(trim(replacement_reason)) > 0)',
    'FOREIGN KEY (replaces_id) REFERENCES benchmark_prices (id)',
    'FOREIGN KEY (command_id) REFERENCES planning_command_receipts '
        '(command_id) DEFERRABLE INITIALLY DEFERRED',
  ];
}

@DataClassName('BenchmarkRetirementRow')
class BenchmarkPriceRetirements extends Table {
  TextColumn get priceId => text()();
  TextColumn get reason => text()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {priceId};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(reason)) > 0)',
    'FOREIGN KEY (price_id) REFERENCES benchmark_prices (id)',
    'FOREIGN KEY (command_id) REFERENCES planning_command_receipts '
        '(command_id) DEFERRABLE INITIALLY DEFERRED',
  ];
}

/// Start-date assertion revisions (a withdrawal is a revision too).
@DataClassName('StartAssertionRow')
class StartAssertions extends Table {
  TextColumn get id => text()();
  TextColumn get priorId => text().nullable().unique()();
  TextColumn get state => text()();
  TextColumn get kind => text()();
  TextColumn get startDate => text()();
  TextColumn get endDate => text().nullable()();
  TextColumn get enteredCalendar => text()();
  TextColumn get enteredHijri => text().nullable()();
  TextColumn get enteredHijriEnd => text().nullable()();
  TextColumn get conventionId => text()();
  TextColumn get evidenceSource => text()();
  TextColumn get reason => text()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'CHECK (prior_id IS NULL OR prior_id <> id)',
    "CHECK (state IN ('active', 'withdrawn'))",
    "CHECK (state = 'active' OR prior_id IS NOT NULL)",
    "CHECK (kind IN ('exactDate', 'dateRange'))",
    "CHECK (start_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK ((kind = 'dateRange') = (end_date IS NOT NULL))",
    "CHECK (end_date IS NULL OR (end_date GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' AND "
        'end_date >= start_date))',
    "CHECK (entered_calendar IN ('gregorian', 'hijri'))",
    "CHECK ((entered_calendar = 'hijri') = (entered_hijri IS NOT NULL))",
    "CHECK (entered_hijri IS NULL OR entered_hijri GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK (entered_hijri_end IS NULL OR (kind = 'dateRange' AND "
        "entered_hijri_end GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'))",
    'CHECK (length(convention_id) > 0)',
    "CHECK (evidence_source IN ('recordedEvidence', 'recollection', "
        "'estimate'))",
    'CHECK (length(trim(reason)) > 0)',
    'FOREIGN KEY (prior_id) REFERENCES start_assertions (id)',
    'FOREIGN KEY (command_id) REFERENCES planning_command_receipts '
        '(command_id) DEFERRABLE INITIALLY DEFERRED',
  ];
}

/// An immutable saved estimate: the result fields, the canonical inputs
/// and their digest. `is_certified` is derived (always false) and never
/// stored.
@DataClassName('AssessmentSnapshotRow')
class AssessmentSnapshots extends Table {
  TextColumn get id => text()();
  TextColumn get supersedesId => text().nullable().unique()();
  TextColumn get asOfDate => text()();
  TextColumn get anniversaryDate => text()();
  TextColumn get anniversaryHijri => text()();
  TextColumn get hawlStartDate => text().nullable()();
  TextColumn get hawlStartHijri => text().nullable()();
  TextColumn get hawlStartEvidence => text().nullable()();
  TextColumn get conventionId => text()();
  TextColumn get policyId => text()();
  TextColumn get policyStatus => text()();
  TextColumn get policyStatusCode => text().nullable()();
  TextColumn get displayStatus => text()();
  TextColumn get evidence => text().nullable()();
  TextColumn get reasons => text()();
  TextColumn get inputIssues => text()();
  TextColumn get baseKind => text()();
  IntColumn get baseMinor => integer().nullable()();
  IntColumn get knownSubtotalMinor => integer().nullable()();
  IntColumn get thresholdMinor => integer().nullable()();
  TextColumn get thresholdExactNumerator => text().nullable()();
  TextColumn get thresholdExactDenominator => text().nullable()();
  TextColumn get amountKind => text()();
  IntColumn get zakatMinor => integer().nullable()();
  TextColumn get zakatExactNumerator => text().nullable()();
  TextColumn get zakatExactDenominator => text().nullable()();
  BoolColumn get wasRounded => boolean()();
  TextColumn get formulaKey => text()();
  TextColumn get currency => text()();
  IntColumn get ledgerRevision => integer()();
  IntColumn get planningRevision => integer()();
  BlobColumn get inputsEncoding => blob()();
  TextColumn get inputsDigest => text()();
  TextColumn get explanation => text()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'CHECK (supersedes_id IS NULL OR supersedes_id <> id)',
    "CHECK (as_of_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK (anniversary_date GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK (anniversary_hijri GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK ((hawl_start_date IS NULL) = (hawl_start_hijri IS NULL) AND '
        '(hawl_start_date IS NULL) = (hawl_start_evidence IS NULL))',
    "CHECK (hawl_start_evidence IS NULL OR hawl_start_evidence IN "
        "('supportedByRecords', 'userAttested', 'estimated', 'incomplete'))",
    'CHECK (length(convention_id) > 0)',
    'CHECK (length(policy_id) > 0)',
    "CHECK (policy_status IN ('unapproved', 'approved'))",
    "CHECK (policy_status_code IS NULL OR policy_status_code IN "
        "('belowNisab', 'hawlRunning', 'dueProvisional', 'needsReview'))",
    "CHECK (display_status IN ('belowNisab', 'hawlRunning', "
        "'dueProvisional', 'needsReview'))",
    "CHECK (evidence IS NULL OR evidence IN ('supportedByRecords', "
        "'userAttested', 'estimated', 'incomplete'))",
    "CHECK (base_kind IN ('complete', 'subtotal', 'unknown'))",
    "CHECK ((base_kind = 'complete') = (base_minor IS NOT NULL) AND "
        "(base_kind = 'subtotal') = (known_subtotal_minor IS NOT NULL))",
    'CHECK ((threshold_minor IS NULL) = (threshold_exact_numerator IS NULL) '
        'AND (threshold_minor IS NULL) = '
        '(threshold_exact_denominator IS NULL))',
    "CHECK (amount_kind IN ('provisional', 'illustrative', 'none'))",
    "CHECK ((amount_kind = 'none') = (zakat_minor IS NULL))",
    'CHECK ((zakat_minor IS NULL) = (zakat_exact_numerator IS NULL) AND '
        '(zakat_minor IS NULL) = (zakat_exact_denominator IS NULL))',
    "CHECK (amount_kind <> 'provisional' OR (policy_status_code = "
        "'dueProvisional' AND display_status = 'dueProvisional'))",
    "CHECK (amount_kind <> 'none' OR was_rounded = 0)",
    'CHECK (length(formula_key) > 0)',
    "CHECK (currency GLOB 'THB:2:[0-9]*')",
    'CHECK (ledger_revision >= 0 AND planning_revision >= 0)',
    'CHECK (length(inputs_encoding) > 0)',
    "CHECK (length(inputs_digest) = 64 AND "
        "inputs_digest NOT GLOB '*[^0-9a-f]*')",
    'CHECK (length(explanation) > 0)',
    'FOREIGN KEY (supersedes_id) REFERENCES assessment_snapshots (id)',
    'FOREIGN KEY (command_id) REFERENCES planning_command_receipts '
        '(command_id) DEFERRABLE INITIALLY DEFERRED',
  ];
}

/// One account line of a saved estimate, as of its anniversary.
@DataClassName('AssessmentContributionRow')
class AssessmentContributions extends Table {
  TextColumn get snapshotId => text()();
  TextColumn get accountId => text()();
  IntColumn get position => integer()();
  TextColumn get accountNameAtSave => text()();
  TextColumn get accountType => text()();
  TextColumn get currency => text()();
  IntColumn get ownedMinor => integer().nullable()();
  TextColumn get ownedStatus => text()();
  TextColumn get selectionMode => text().nullable()();
  IntColumn get specifiedMinor => integer().nullable()();
  TextColumn get selectionFreshness => text()();
  IntColumn get contributionMinor => integer().nullable()();
  TextColumn get contributionStatus => text()();

  /// Stored FX evidence ID or an implied-rate ID; no foreign key, because
  /// rates implied by transfers have no `fx_evidence` row. The rate itself
  /// is copied below.
  TextColumn get fxEvidenceId => text().nullable()();
  TextColumn get fxRateNumerator => text().nullable()();
  TextColumn get fxRateDenominator => text().nullable()();
  BoolColumn get wasRounded => boolean()();
  TextColumn get lastValuationDate => text().nullable()();
  TextColumn get anniversaryConfirmation => text()();

  @override
  Set<Column> get primaryKey => {snapshotId, accountId};

  @override
  List<Set<Column>> get uniqueKeys => [
    {snapshotId, position},
  ];

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (position >= 0)',
    'CHECK (length(trim(account_name_at_save)) > 0)',
    "CHECK (account_type IN ('cash', 'bank', 'eWallet', 'investment'))",
    "CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (owned_status IN ('known', 'unknown'))",
    "CHECK ((owned_status = 'known') = (owned_minor IS NOT NULL))",
    "CHECK (selection_mode IS NULL OR selection_mode IN ('full', "
        "'specified', 'excluded', 'undecided'))",
    "CHECK (selection_freshness IN ('fresh', 'stale', 'none'))",
    "CHECK (contribution_status IN ('included', 'excluded', 'undecided', "
        "'stale', 'unknown', 'missingFx'))",
    "CHECK (contribution_minor IS NULL OR contribution_status IN "
        "('included', 'excluded'))",
    'CHECK ((fx_rate_numerator IS NULL) = (fx_rate_denominator IS NULL))',
    "CHECK (last_valuation_date IS NULL OR last_valuation_date GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK (anniversary_confirmation IN ('observedOnDate', 'userConfirmed', "
        "'notRequired', 'unresolved'))",
    'FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id)',
    'FOREIGN KEY (account_id) REFERENCES accounts (id)',
  ];
}

/// A benchmark record used at an evaluation point, copied at save time.
@DataClassName('AssessmentBenchmarkRow')
class AssessmentBenchmarksUsed extends Table {
  TextColumn get snapshotId => text()();
  TextColumn get pointDate => text()();
  TextColumn get benchmarkPriceId => text()();
  TextColumn get priceDate => text()();
  IntColumn get priceMinor => integer()();
  TextColumn get priceCurrency => text()();
  TextColumn get unitCode => text()();
  IntColumn get unitMassMg => integer()();
  TextColumn get purityNumerator => text()();
  TextColumn get purityDenominator => text()();
  TextColumn get source => text()();
  BoolColumn get userSupplied => boolean()();

  @override
  Set<Column> get primaryKey => {snapshotId, pointDate};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (point_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK (price_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK (price_minor > 0)',
    "CHECK (price_currency GLOB 'THB:2:[0-9]*')",
    "CHECK (unit_code IN ('fineGram', 'thaiBar965'))",
    'CHECK (unit_mass_mg > 0)',
    "CHECK (purity_numerator <> '' AND purity_numerator NOT GLOB '*[^0-9]*' "
        "AND purity_denominator <> '' AND "
        "purity_denominator NOT GLOB '*[^0-9]*')",
    'CHECK (length(trim(source)) > 0)',
    'FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id)',
    'FOREIGN KEY (benchmark_price_id) REFERENCES benchmark_prices (id)',
  ];
}

/// RCP-01 itemisation: receipts during the hawl of a saved estimate.
@DataClassName('AssessmentReceiptRow')
class AssessmentReceipts extends Table {
  TextColumn get snapshotId => text()();
  IntColumn get position => integer()();
  TextColumn get operationId => text()();
  TextColumn get effectiveDate => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text()();

  @override
  Set<Column> get primaryKey => {snapshotId, position};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (position >= 0)',
    "CHECK (effective_date GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    "CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    'FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id)',
    'FOREIGN KEY (operation_id) REFERENCES operations (id)',
  ];
}

@DataClassName('SnapshotAnnotationRow')
class SnapshotAnnotations extends Table {
  TextColumn get id => text()();
  TextColumn get snapshotId => text()();
  TextColumn get kind => text()();
  TextColumn get reason => text()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {snapshotId, kind},
  ];

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (kind IN ('withdrawn'))",
    'CHECK (length(trim(reason)) > 0)',
    'FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id)',
    'FOREIGN KEY (command_id) REFERENCES planning_command_receipts '
        '(command_id) DEFERRABLE INITIALLY DEFERRED',
  ];
}

/// Payment identity. [currentRevision] must name its latest revision
/// (pointer trigger, as 002 `operations`).
@DataClassName('ZakatPaymentRow')
class ZakatPayments extends Table {
  TextColumn get id => text()();
  IntColumn get currentRevision => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'CHECK (current_revision >= 1)',
  ];
}

/// A payment declaration revision. Its only balance effect is a linked 002
/// expense.
@DataClassName('ZakatPaymentRevisionRow')
class ZakatPaymentRevisions extends Table {
  TextColumn get paymentId => text()();
  IntColumn get revision => integer()();
  IntColumn get priorRevision => integer().nullable()();
  TextColumn get state => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text()();
  TextColumn get effectiveDate => text()();
  TextColumn get timeZoneId => text()();
  TextColumn get dateSource => text()();
  TextColumn get timePrecision => text()();
  IntColumn get localTimeSeconds => integer().nullable()();
  IntColumn get utcOffsetMinutes => integer().nullable()();
  IntColumn get instantUtcMicros => integer().nullable()();
  TextColumn get interpretationCalendar => text().nullable()();
  TextColumn get interpretationOrder => text().nullable()();
  TextColumn get interpretationText => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get ledgerLink => text()();
  TextColumn get linkedOperationId => text().nullable()();
  TextColumn get reason => text().nullable()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {paymentId, revision};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK ((revision = 1 AND prior_revision IS NULL) OR '
        'prior_revision = revision - 1)',
    "CHECK (state IN ('confirmed', 'void'))",
    'CHECK (amount_minor > 0)',
    "CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (effective_date GLOB "
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
    'CHECK (length(time_zone_id) > 0)',
    "CHECK (date_source IN ('quickEntryDefault', 'userEntered', 'pasted', "
        "'template'))",
    "CHECK ((time_precision = 'dateOnly' AND local_time_seconds IS NULL AND "
        'utc_offset_minutes IS NULL AND instant_utc_micros IS NULL) OR '
        "(time_precision = 'instant' AND local_time_seconds BETWEEN 0 AND "
        '86399 AND utc_offset_minutes BETWEEN -1080 AND 1080 AND '
        'instant_utc_micros IS NOT NULL))',
    'CHECK ((interpretation_calendar IS NULL) = (interpretation_order IS NULL) '
        'AND (interpretation_order IS NULL) = (interpretation_text IS NULL))',
    "CHECK (ledger_link IN ('none', 'existingExpense', 'createdExpense'))",
    "CHECK ((ledger_link = 'none') = (linked_operation_id IS NULL))",
    'CHECK (revision = 1 OR (reason IS NOT NULL AND '
        'length(trim(reason)) > 0))',
    'FOREIGN KEY (payment_id) REFERENCES zakat_payments (id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'FOREIGN KEY (payment_id, prior_revision) REFERENCES '
        'zakat_payment_revisions (payment_id, revision)',
    'FOREIGN KEY (linked_operation_id) REFERENCES operations (id) '
        'DEFERRABLE INITIALLY DEFERRED',
    'FOREIGN KEY (command_id) REFERENCES planning_command_receipts '
        '(command_id) DEFERRABLE INITIALLY DEFERRED',
  ];
}

/// Same-currency allocation of a payment to a saved estimate; a withdrawal
/// is a new row naming the allocation it withdraws.
@DataClassName('PaymentAllocationRow')
class PaymentAllocations extends Table {
  TextColumn get id => text()();
  TextColumn get paymentId => text()();
  TextColumn get snapshotId => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text()();
  TextColumn get state => text()();
  TextColumn get priorId => text().nullable().unique()();
  TextColumn get reviewNote => text().nullable()();
  TextColumn get commandId => text()();
  IntColumn get recordedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'CHECK (amount_minor > 0)',
    "CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*')",
    "CHECK (state IN ('active', 'withdrawn'))",
    "CHECK ((state = 'withdrawn') = (prior_id IS NOT NULL))",
    'CHECK (prior_id IS NULL OR prior_id <> id)',
    "CHECK (review_note IS NULL OR review_note IN ('advancePayment'))",
    'FOREIGN KEY (payment_id) REFERENCES zakat_payments (id)',
    'FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id)',
    'FOREIGN KEY (prior_id) REFERENCES payment_allocations (id)',
    'FOREIGN KEY (command_id) REFERENCES planning_command_receipts '
        '(command_id) DEFERRABLE INITIALLY DEFERRED',
  ];
}

// ---------------------------------------------------------------------------
// Schema v3: 005 capture and recovery. New tables plus two rebuilt v1
// tables whose CHECK gains values (`operation_revisions.entry_source` gains
// `slip`; `settings` gains two keys). No 004 table is altered;
// `payment_attachments` (owned by 004) is created here because it needs
// both `zakat_payments` (v2) and `attachments` (v3). A capture item never
// contributes to a balance: only a confirmed 002 command does, linked
// afterwards through `capture_links`.

/// Image bytes of a slip, stored only inside the encrypted database. No
/// file path, original file name or EXIF data.
@DataClassName('AttachmentRow')
class Attachments extends Table {
  TextColumn get id => text()();
  TextColumn get mediaType => text()();
  IntColumn get byteLength => integer()();
  TextColumn get sha256 => text().unique()();
  BlobColumn get bytes => blob()();
  IntColumn get createdAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (media_type IN ('image/jpeg', 'image/png', 'image/heic', "
        "'image/webp'))",
    'CHECK (byte_length BETWEEN 1 AND 15728640)',
    'CHECK (length(bytes) = byte_length)',
    "CHECK (length(sha256) = 64 AND sha256 NOT GLOB '*[^0-9a-f]*')",
  ];
}

/// An inbox candidate. `confirming` holds exactly the pending command;
/// `posted` names exactly one operation.
@DataClassName('CaptureItemRow')
class CaptureItems extends Table {
  TextColumn get id => text()();
  TextColumn get source => text()();
  TextColumn get state => text()();
  TextColumn get attachmentId => text().nullable()();

  /// Copy of the attachment's SHA-256; dropped with the item on deletion.
  TextColumn get fingerprint => text().nullable().unique()();
  TextColumn get ocrStatus => text()();
  TextColumn get ocrEngineId => text().nullable()();
  TextColumn get ocrEngineVersion => text().nullable()();
  TextColumn get ocrText => text().nullable()();
  TextColumn get templateId => text().nullable()();
  IntColumn get templateVersion => integer().nullable()();
  TextColumn get pendingCommandId => text().nullable()();

  /// Serialized command snapshot resubmitted unchanged by launch recovery.
  TextColumn get pendingCommand => text().nullable()();
  TextColumn get postedOperationId => text().nullable()();
  IntColumn get createdAtUtc => integer()();
  IntColumn get updatedAtUtc => integer()();
  IntColumn get rowVersion => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (source IN ('manual', 'imagePick', 'share', 'discovery'))",
    "CHECK (state IN ('awaitingReview', 'confirming', 'posted', "
        "'dismissed'))",
    "CHECK (ocr_status IN ('notRun', 'recognized', 'unavailable', "
        "'unsupportedImage', 'failed'))",
    "CHECK (fingerprint IS NULL OR (length(fingerprint) = 64 AND "
        "fingerprint NOT GLOB '*[^0-9a-f]*'))",
    'CHECK ((attachment_id IS NULL) = (fingerprint IS NULL))',
    'CHECK ((ocr_engine_id IS NULL) = (ocr_engine_version IS NULL))',
    "CHECK (ocr_status = 'recognized' OR (ocr_text IS NULL AND "
        'template_id IS NULL))',
    'CHECK ((template_id IS NULL) = (template_version IS NULL))',
    'CHECK (template_version IS NULL OR template_version >= 1)',
    "CHECK ((state = 'confirming') = (pending_command_id IS NOT NULL) AND "
        "(state = 'confirming') = (pending_command IS NOT NULL))",
    'CHECK (pending_command_id IS NULL OR (length(pending_command_id) '
        "BETWEEN 1 AND 64 AND pending_command_id NOT GLOB "
        "'*[^A-Za-z0-9_-]*'))",
    'CHECK (pending_command IS NULL OR json_valid(pending_command))',
    "CHECK ((state = 'posted') = (posted_operation_id IS NOT NULL))",
    'CHECK (updated_at_utc >= created_at_utc)',
    'CHECK (row_version >= 1)',
    'FOREIGN KEY (attachment_id) REFERENCES attachments (id)',
    'FOREIGN KEY (posted_operation_id) REFERENCES operations (id)',
  ];
}

/// One slip field of a capture item, with its provenance state.
@DataClassName('CaptureFieldRow')
class CaptureFields extends Table {
  TextColumn get itemId => text()();
  TextColumn get field => text()();
  TextColumn get state => text()();

  /// The verbatim OCR span the value came from.
  TextColumn get sourceText => text().nullable()();

  /// Canonical value: decimal amount, ISO code or date, or verbatim text.
  TextColumn get value => text().nullable()();

  /// JSON array of canonical readings, for `ambiguous` only.
  TextColumn get candidates => text().nullable()();
  TextColumn get originalReadValue => text().nullable()();

  @override
  Set<Column> get primaryKey => {itemId, field};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (field IN ('amount', 'currency', 'date', 'time', 'reference', "
        "'counterparty_text', 'fee'))",
    "CHECK (state IN ('read', 'notRead', 'ambiguous', 'userEntered', "
        "'userCorrected'))",
    "CHECK ((state IN ('read', 'userEntered', 'userCorrected')) = "
        '(value IS NOT NULL))',
    "CHECK (value IS NULL OR length(value) > 0)",
    "CHECK ((state = 'ambiguous') = (candidates IS NOT NULL))",
    "CHECK (candidates IS NULL OR (json_valid(candidates) AND "
        "json_type(candidates) = 'array' AND "
        'json_array_length(candidates) > 0))',
    "CHECK ((state = 'userCorrected') = (original_read_value IS NOT NULL))",
    "CHECK (state <> 'notRead' OR source_text IS NULL)",
    'FOREIGN KEY (item_id) REFERENCES capture_items (id)',
  ];
}

/// A probable-duplicate link: evidence only, never acted on automatically.
@DataClassName('CaptureDuplicateFlagRow')
class CaptureDuplicateFlags extends Table {
  TextColumn get itemId => text()();
  IntColumn get position => integer()();
  TextColumn get kind => text()();
  TextColumn get rule => text()();
  TextColumn get otherItemId => text().nullable()();
  TextColumn get otherOperationId => text().nullable()();
  TextColumn get resolved => text()();

  @override
  Set<Column> get primaryKey => {itemId, position};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (position >= 0)',
    "CHECK (kind IN ('probableCandidate', 'probableOperation'))",
    "CHECK (rule IN ('amountDate', 'reference'))",
    "CHECK (resolved IN ('open', 'confirmedDistinct', "
        "'dismissedAsDuplicate'))",
    "CHECK ((kind = 'probableCandidate') = (other_item_id IS NOT NULL) AND "
        "(kind = 'probableOperation') = (other_operation_id IS NOT NULL))",
    'CHECK (other_item_id IS NULL OR other_item_id <> item_id)',
    'FOREIGN KEY (item_id) REFERENCES capture_items (id)',
    'FOREIGN KEY (other_item_id) REFERENCES capture_items (id)',
    'FOREIGN KEY (other_operation_id) REFERENCES operations (id)',
  ];
}

/// The operation a capture item posted, written after the ledger receipt.
/// Kept as audit after the item is deleted, so the item ID carries no
/// foreign key. Append-only (triggers).
@DataClassName('CaptureLinkRow')
class CaptureLinks extends Table {
  TextColumn get captureItemId => text()();
  TextColumn get operationId => text()();
  TextColumn get attachmentId => text().nullable()();
  IntColumn get linkedAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {captureItemId};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'CHECK (length(capture_item_id) BETWEEN 1 AND 64 AND '
        "capture_item_id NOT GLOB '*[^A-Za-z0-9_-]*')",
    'FOREIGN KEY (operation_id) REFERENCES operations (id)',
    'FOREIGN KEY (attachment_id) REFERENCES attachments (id)',
  ];
}

/// An image a manual entry carries (an unsupported slip).
@DataClassName('OperationAttachmentRow')
class OperationAttachments extends Table {
  TextColumn get operationId => text()();
  TextColumn get attachmentId => text()();

  @override
  Set<Column> get primaryKey => {operationId, attachmentId};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (operation_id) REFERENCES operations (id)',
    'FOREIGN KEY (attachment_id) REFERENCES attachments (id)',
  ];
}

/// A receipt image of a 004 payment (004 data model; created in the step
/// that lands second, ordering rule 4).
@DataClassName('PaymentAttachmentRow')
class PaymentAttachments extends Table {
  TextColumn get paymentId => text()();
  TextColumn get attachmentId => text()();

  @override
  Set<Column> get primaryKey => {paymentId, attachmentId};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (payment_id) REFERENCES zakat_payments (id)',
    'FOREIGN KEY (attachment_id) REFERENCES attachments (id)',
  ];
}

/// Backup and restore outcomes: codes, versions, instants and the outbox
/// name only. No path, passphrase or amount. Append-only (triggers).
@DataClassName('BackupHistoryRow')
class BackupHistory extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get outcome => text()();
  IntColumn get containerVersion => integer()();
  IntColumn get schemaVersion => integer().nullable()();
  IntColumn get ledgerRevision => integer().nullable()();
  IntColumn get createdAtUtc => integer()();
  IntColumn get verifiedAtUtc => integer().nullable()();
  TextColumn get outboxName => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (kind IN ('backup', 'restore', 'restoreSource'))",
    "CHECK (length(outcome) BETWEEN 1 AND 32 AND "
        "outcome NOT GLOB '*[^A-Za-z]*')",
    'CHECK (container_version >= 1)',
    'CHECK (schema_version IS NULL OR schema_version >= 1)',
    'CHECK (ledger_revision IS NULL OR ledger_revision >= 0)',
    "CHECK (outbox_name IS NULL OR (length(outbox_name) <= 64 AND "
        "outbox_name GLOB 'izakat-backup-*.izkbak' AND "
        "outbox_name NOT GLOB '*[^A-Za-z0-9._-]*'))",
  ];
}

/// Plaintext export outcomes; never the exported content. Append-only.
@DataClassName('ExportHistoryRow')
class ExportHistory extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()();
  IntColumn get warningAcknowledgedAtUtc => integer()();
  TextColumn get outcome => text()();
  IntColumn get createdAtUtc => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*')",
    "CHECK (kind IN ('csvSummary', 'csvHistory', 'csvPayments', "
        "'pdfSummary', 'pdfHistory', 'pdfPayments'))",
    "CHECK (outcome IN ('delivered', 'cancelled', "
        "'notAvailableInThisBuild', 'failed'))",
  ];
}

/// One row per completed restore, carried by later backups. Append-only.
@DataClassName('RestoreProvenanceRow')
class RestoreProvenance extends Table {
  TextColumn get restoreId => text()();
  IntColumn get restoredAtUtc => integer()();
  TextColumn get originDatasetId => text()();
  IntColumn get backupCreatedAtUtc => integer()();
  IntColumn get containerVersion => integer()();
  IntColumn get sourceSchemaVersion => integer()();

  @override
  Set<Column> get primaryKey => {restoreId};

  @override
  bool get isStrict => true;

  @override
  List<String> get customConstraints => [
    "CHECK (length(restore_id) = 32 AND restore_id NOT GLOB '*[^0-9a-f]*')",
    "CHECK (length(origin_dataset_id) = 32 AND "
        "origin_dataset_id NOT GLOB '*[^0-9a-f]*')",
    'CHECK (container_version >= 1)',
    'CHECK (source_schema_version >= 1)',
  ];
}

/// Identity the database must belong to: the non-financial bootstrap
/// marker's dataset ID and generation.
final class LedgerDatasetIdentity {
  const LedgerDatasetIdentity(this.datasetId, this.generation);

  final String datasetId;
  final int generation;
}

@DriftDatabase(
  tables: [
    DatasetMeta,
    Accounts,
    AccountRevisions,
    Operations,
    OperationRevisions,
    Movements,
    TransferDetailsTable,
    Observations,
    ObservationCoverageTable,
    OwnershipEvidenceTable,
    SelectionRevisions,
    AggregationGroups,
    AggregationMembers,
    AggregationRevisions,
    FxEvidence,
    FxEvidenceRetirements,
    Categories,
    Templates,
    Drafts,
    TemplateOccurrences,
    CommandReceipts,
    ReceiptOperations,
    BalanceProjection,
    ReviewItems,
    Settings,
    // Schema v2 (004 Zakat planning).
    PlanningMeta,
    PlanningCommandReceipts,
    BenchmarkPrices,
    BenchmarkPriceRetirements,
    StartAssertions,
    AssessmentSnapshots,
    AssessmentContributions,
    AssessmentBenchmarksUsed,
    AssessmentReceipts,
    SnapshotAnnotations,
    ZakatPayments,
    ZakatPaymentRevisions,
    PaymentAllocations,
    // Schema v3 (005 capture and recovery).
    Attachments,
    CaptureItems,
    CaptureFields,
    CaptureDuplicateFlags,
    CaptureLinks,
    OperationAttachments,
    PaymentAttachments,
    BackupHistory,
    ExportHistory,
    RestoreProvenance,
  ],
)
class LedgerDatabase extends _$LedgerDatabase {
  /// [executor] is normally `EncryptedLedgerConnection.connection`.
  /// [identity] must match the marker; a database created for another
  /// dataset or generation fails to open. [plan] is only replaced by
  /// migration tests (test-only prior-schema fixtures).
  LedgerDatabase(
    super.executor, {
    required this.identity,
    DateTime Function()? clock,
    this._plan = LedgerMigrationPlan.current,
  }) : _clock = clock ?? DateTime.now;

  final LedgerDatasetIdentity identity;
  final DateTime Function() _clock;
  final LedgerMigrationPlan _plan;

  @override
  int get schemaVersion => _plan.targetVersion;

  @override
  MigrationStrategy get migration => ledgerMigrationStrategy(
    this,
    plan: _plan,
    identity: identity,
    createdAtUtc: () => _clock().toUtc().microsecondsSinceEpoch,
  );

  /// The schema-v2 tables (004 Zakat planning), created by
  /// `planningSchemaStep` or by fresh creation at v2.
  List<TableInfo<Table, Object?>> get planningTables => [
    planningMeta,
    planningCommandReceipts,
    benchmarkPrices,
    benchmarkPriceRetirements,
    startAssertions,
    assessmentSnapshots,
    assessmentContributions,
    assessmentBenchmarksUsed,
    assessmentReceipts,
    snapshotAnnotations,
    zakatPayments,
    zakatPaymentRevisions,
    paymentAllocations,
  ];

  /// The schema-v3 tables (005 capture and recovery), created by
  /// `captureSchemaStep` or by fresh creation at v3, in dependency order.
  List<TableInfo<Table, Object?>> get captureTables => [
    attachments,
    captureItems,
    captureFields,
    captureDuplicateFlags,
    captureLinks,
    operationAttachments,
    paymentAttachments,
    backupHistory,
    exportHistory,
    restoreProvenance,
  ];

  /// The injected clock as UTC microseconds (audit time only).
  int nowUtcMicros() => _clock().toUtc().microsecondsSinceEpoch;

  /// Set by the migration strategy when creation, upgrade or the open checks
  /// fail. Sanitized; never carries SQL or content.
  LedgerOpenOutcome? schemaFailure;

  /// Opens the database (running migrations and integrity checks) and
  /// reports a sanitized outcome. On failure the database stays unusable
  /// and the caller must close it; nothing is recreated.
  Future<LedgerOpenOutcome> verifyOpen() async {
    try {
      await customSelect('SELECT 1').get();
      return schemaFailure ?? LedgerOpenOutcome.ready;
    } on Object {
      return schemaFailure ?? LedgerOpenOutcome.ioFailure;
    }
  }
}
