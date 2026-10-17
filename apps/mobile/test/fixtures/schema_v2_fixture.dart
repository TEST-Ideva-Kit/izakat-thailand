// A real schema-v2 database fixture for the capture schema step (005 T003;
// data-model "Schema version ordering", rule 3: a step upgrades a real
// database created by the code of the immediately preceding landed version).
//
// [schemaV2Statements] is the exact `sqlite_master` DDL (38 tables, 4
// indexes and 78 triggers, in creation order) of a database created by the
// shipped v2 code (`LedgerMigrationPlan.current` at commit c689e25, schema
// v1 plus the 004 planning step), captured on 2026-10-18 by opening a fresh
// database through the production opener and reading `SELECT type, name,
// sql FROM sqlite_master WHERE sql IS NOT NULL ORDER BY rowid`. It is
// regenerated only by repeating that capture against the v2 code, never
// edited by hand. `migrations_capture_test.dart` checks it against the v1
// fixture plus the planning step, so it cannot drift from v2.
//
// [createSchemaV2Database] replays the DDL into a new encrypted file and
// [seedSchemaV2Database] fills every v2 table with synthetic rows: the 002
// rows of the v1 fixture through the 002 code path, then 004 planning rows
// through the planning repository and the 004 planner, with the database
// opened under the v2 plan. Synthetic data only; the policy is UNAPPROVED
// and every planning amount is a provisional estimate.
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/zakat/application/benchmark_records.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/features/zakat/application/start_assertions.dart';

import '../support/ledger_harness.dart';
import '../support/service_harness.dart';
import '../zakat/support/planning_store.dart';
import 'schema_v1_fixture.dart';

/// The schema version the fixture was captured from.
const int schemaV2Version = 2;

/// The v2 plan (v1 plus the 004 planning step), used to open the fixture
/// without upgrading it and to run the real v1 -> v2 step.
const LedgerMigrationPlan schemaV2Plan = LedgerMigrationPlan(
  targetVersion: schemaV2Version,
  steps: {planningSchemaVersion: planningSchemaStep},
);

/// Every v2 table (the fixture seeds each one).
const List<String> schemaV2Tables = [...schemaV1Tables, ...planningTables];

/// The v1 tables schema v3 rebuilds, each with the CHECK text it widens.
const Map<String, (String, String)> schemaV3Rebuilds = {
  'operation_revisions': (
    "CHECK (entry_source IN ('manual', 'template', 'pasted'))",
    "CHECK (entry_source IN ('manual', 'template', 'pasted', 'slip'))",
  ),
  'settings': (
    "'lastAccountId', 'lastCategoryId'))",
    "'lastAccountId', 'lastCategoryId', 'backupReminderLastVerifiedAt', "
        "'captureDiscoveryEnabled'))",
  ),
};

/// [statement] as schema v3 stores it: unchanged unless it creates a table
/// v3 rebuilds, whose CHECK is then widened (and only that).
String widenedForV3(String statement) {
  for (final MapEntry(key: table, value: (from, to))
      in schemaV3Rebuilds.entries) {
    if (statement.startsWith('CREATE TABLE "$table" (')) {
      expect(statement, contains(from), reason: table);
      return statement.replaceFirst(from, to);
    }
  }
  return statement;
}

/// Captured v2 DDL; see the library comment.
const List<String> schemaV2Statements = [
  // table dataset_meta
  r'''CREATE TABLE "dataset_meta" ("singleton" INTEGER NOT NULL, "dataset_id" TEXT NOT NULL, "generation" INTEGER NOT NULL, "schema_version" INTEGER NOT NULL, "ledger_revision" INTEGER NOT NULL, "created_at_utc" INTEGER NOT NULL, PRIMARY KEY ("singleton"), CHECK (singleton = 1), CHECK (length(dataset_id) = 32 AND dataset_id NOT GLOB '*[^0-9a-f]*'), CHECK (generation >= 1), CHECK (schema_version >= 1), CHECK (ledger_revision >= 0)) STRICT''',
  // table accounts
  r'''CREATE TABLE "accounts" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "type" TEXT NOT NULL, "currency" TEXT NOT NULL, "archived" INTEGER NOT NULL CHECK ("archived" IN (0, 1)), "investment_subtype" TEXT NULL, "ticker_label" TEXT NULL, "current_revision" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (length(trim(name)) > 0), CHECK (type IN ('cash', 'bank', 'eWallet', 'investment')), CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (type = 'investment' OR (investment_subtype IS NULL AND ticker_label IS NULL)), CHECK (current_revision >= 1)) STRICT''',
  // table command_receipts
  r'''CREATE TABLE "command_receipts" ("command_id" TEXT NOT NULL, "kind" TEXT NOT NULL, "payload_digest" TEXT NOT NULL, "resulting_revision" INTEGER NOT NULL UNIQUE, "committed_at_utc" INTEGER NOT NULL, PRIMARY KEY ("command_id"), CHECK (length(command_id) BETWEEN 1 AND 64 AND command_id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (kind IN ('createAccount', 'updateAccount', 'archiveAccount', 'recordOpening', 'postIncome', 'postExpense', 'postRefund', 'postReversal', 'transfer', 'resolveTransfer', 'confirmObservation', 'confirmSelection', 'confirmOwnership', 'configureAggregation', 'switchAggregation', 'reviseOperation', 'voidOperation', 'recordSale', 'recordFxEvidence', 'adjustOwnership', 'reviseRepresentation', 'retireFxEvidence')), CHECK (length(payload_digest) > 0), CHECK (resulting_revision >= 1)) STRICT''',
  // table account_revisions
  r'''CREATE TABLE "account_revisions" ("account_id" TEXT NOT NULL, "revision" INTEGER NOT NULL, "previous_revision" INTEGER NULL, "command_id" TEXT NOT NULL, "name" TEXT NOT NULL, "type" TEXT NOT NULL, "currency" TEXT NOT NULL, "archived" INTEGER NOT NULL CHECK ("archived" IN (0, 1)), "investment_subtype" TEXT NULL, "ticker_label" TEXT NULL, "reason" TEXT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("account_id", "revision"), UNIQUE ("command_id", "account_id"), CHECK ((revision = 1 AND previous_revision IS NULL) OR previous_revision = revision - 1), CHECK (length(trim(name)) > 0), CHECK (type IN ('cash', 'bank', 'eWallet', 'investment')), CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), FOREIGN KEY (account_id) REFERENCES accounts (id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (account_id, previous_revision) REFERENCES account_revisions (account_id, revision), FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table operations
  r'''CREATE TABLE "operations" ("id" TEXT NOT NULL, "current_revision" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (current_revision >= 1)) STRICT''',
  // table categories
  r'''CREATE TABLE "categories" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "archived" INTEGER NOT NULL CHECK ("archived" IN (0, 1)), "created_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (length(trim(name)) > 0)) STRICT''',
  // table operation_revisions
  r'''CREATE TABLE "operation_revisions" ("operation_id" TEXT NOT NULL, "revision" INTEGER NOT NULL, "parent_revision" INTEGER NULL, "command_id" TEXT NOT NULL, "type" TEXT NOT NULL, "state" TEXT NOT NULL, "effective_date" TEXT NOT NULL, "time_zone_id" TEXT NOT NULL, "date_source" TEXT NOT NULL, "time_precision" TEXT NOT NULL, "local_time_seconds" INTEGER NULL, "utc_offset_minutes" INTEGER NULL, "instant_utc_micros" INTEGER NULL, "interpretation_calendar" TEXT NULL, "interpretation_order" TEXT NULL, "interpretation_text" TEXT NULL, "display_key" TEXT NOT NULL, "entry_source" TEXT NOT NULL, "category_id" TEXT NULL, "note" TEXT NULL, "reason" TEXT NULL, "recorded_at_utc" INTEGER NOT NULL, "linked_operation_id" TEXT NULL, "offsets_entry_type" TEXT NULL, "has_opening_coverage" INTEGER NOT NULL CHECK ("has_opening_coverage" IN (0, 1)), "opening_prior_observation_id" TEXT NULL, "basis_minor" INTEGER NULL, "basis_currency" TEXT NULL, PRIMARY KEY ("operation_id", "revision"), UNIQUE ("command_id", "operation_id"), CHECK ((revision = 1 AND parent_revision IS NULL) OR parent_revision = revision - 1), CHECK (type IN ('opening', 'income', 'expense', 'transfer', 'refund', 'reversal', 'valuation', 'reconciliation', 'ownershipAdjustment')), CHECK (state IN ('confirmed', 'voided')), CHECK (effective_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (length(time_zone_id) > 0), CHECK (date_source IN ('quickEntryDefault', 'userEntered', 'pasted', 'template')), CHECK ((time_precision = 'dateOnly' AND local_time_seconds IS NULL AND utc_offset_minutes IS NULL AND instant_utc_micros IS NULL) OR (time_precision = 'instant' AND local_time_seconds BETWEEN 0 AND 86399 AND utc_offset_minutes BETWEEN -1080 AND 1080 AND instant_utc_micros IS NOT NULL)), CHECK ((interpretation_calendar IS NULL) = (interpretation_order IS NULL) AND (interpretation_order IS NULL) = (interpretation_text IS NULL)), CHECK (interpretation_calendar IS NULL OR interpretation_calendar IN ('gregorian', 'buddhistEra')), CHECK (interpretation_order IS NULL OR interpretation_order IN ('yearMonthDay', 'dayMonthYear', 'monthDayYear')), CHECK (entry_source IN ('manual', 'template', 'pasted')), CHECK (offsets_entry_type IS NULL OR offsets_entry_type IN ('opening', 'income', 'expense', 'transfer', 'refund', 'reversal', 'valuation', 'reconciliation', 'ownershipAdjustment')), CHECK (has_opening_coverage = 1 OR opening_prior_observation_id IS NULL), CHECK ((basis_minor IS NULL) = (basis_currency IS NULL)), CHECK ((basis_minor IS NOT NULL) = (type = 'ownershipAdjustment')), FOREIGN KEY (operation_id) REFERENCES operations (id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (operation_id, parent_revision) REFERENCES operation_revisions (operation_id, revision), FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (linked_operation_id) REFERENCES operations (id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (category_id) REFERENCES categories (id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table movements
  r'''CREATE TABLE "movements" ("operation_id" TEXT NOT NULL, "revision" INTEGER NOT NULL, "position" INTEGER NOT NULL, "account_id" TEXT NOT NULL, "amount_minor" INTEGER NOT NULL, "amount_currency" TEXT NOT NULL, "role" TEXT NOT NULL, PRIMARY KEY ("operation_id", "revision", "position"), CHECK (position >= 0), CHECK (amount_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (role IN ('principal', 'fee', 'adjustment', 'opening', 'income', 'expense', 'refund', 'reversal')), CHECK (role <> 'principal' OR amount_minor <> 0), CHECK (role <> 'fee' OR amount_minor < 0), CHECK (role <> 'income' OR amount_minor > 0), CHECK (role <> 'expense' OR amount_minor < 0), CHECK (role <> 'refund' OR amount_minor > 0), CHECK (role <> 'opening' OR amount_minor >= 0), CHECK (role <> 'adjustment' OR amount_minor <> 0), FOREIGN KEY (operation_id, revision) REFERENCES operation_revisions (operation_id, revision), FOREIGN KEY (account_id) REFERENCES accounts (id)) STRICT''',
  // table fx_evidence
  r'''CREATE TABLE "fx_evidence" ("id" TEXT NOT NULL, "base" TEXT NOT NULL, "quote" TEXT NOT NULL, "rate_numerator" TEXT NOT NULL, "rate_denominator" TEXT NOT NULL, "as_of" TEXT NOT NULL, "origin" TEXT NOT NULL, "source" TEXT NOT NULL, "user_supplied" INTEGER NOT NULL CHECK ("user_supplied" IN (0, 1)), "recorded_at_utc" INTEGER NOT NULL, "ledger_revision" INTEGER NOT NULL, "replaces_id" TEXT NULL UNIQUE, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 128), CHECK (base GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (quote GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (substr(base, 1, 3) <> substr(quote, 1, 3)), CHECK (rate_numerator <> '' AND rate_numerator NOT GLOB '*[^0-9]*' AND rate_numerator NOT GLOB '0*' AND rate_denominator <> '' AND rate_denominator NOT GLOB '*[^0-9]*' AND rate_denominator NOT GLOB '0*'), CHECK (as_of GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (origin IN ('userSupplied', 'impliedFromTransfer')), CHECK (user_supplied = 1), CHECK (ledger_revision >= 1), CHECK (replaces_id IS NULL OR replaces_id <> id), FOREIGN KEY (replaces_id) REFERENCES fx_evidence (id)) STRICT''',
  // table transfer_details
  r'''CREATE TABLE "transfer_details" ("operation_id" TEXT NOT NULL, "revision" INTEGER NOT NULL, "source_account_id" TEXT NULL, "source_untracked_label" TEXT NULL, "destination_account_id" TEXT NULL, "destination_untracked_label" TEXT NULL, "is_complete" INTEGER NOT NULL CHECK ("is_complete" IN (0, 1)), "source_amount_minor" INTEGER NOT NULL, "source_amount_currency" TEXT NOT NULL, "destination_amount_minor" INTEGER NOT NULL, "destination_amount_currency" TEXT NOT NULL, "implied_rate_base" TEXT NULL, "implied_rate_quote" TEXT NULL, "implied_rate_numerator" TEXT NULL, "implied_rate_denominator" TEXT NULL, "supplied_rate_id" TEXT NULL, "fee_minor" INTEGER NULL, "fee_currency" TEXT NULL, "fee_account_id" TEXT NULL, "sale_kind" TEXT NULL, "sale_pre_minor" INTEGER NULL, "sale_pre_currency" TEXT NULL, "sale_removed_minor" INTEGER NULL, "sale_removed_currency" TEXT NULL, "sale_gross_minor" INTEGER NULL, "sale_gross_currency" TEXT NULL, "sale_net_minor" INTEGER NULL, "sale_net_currency" TEXT NULL, "sale_fee_confirmed" INTEGER NULL CHECK ("sale_fee_confirmed" IN (0, 1)), PRIMARY KEY ("operation_id", "revision"), CHECK ((source_account_id IS NULL) <> (source_untracked_label IS NULL)), CHECK ((destination_account_id IS NULL) <> (destination_untracked_label IS NULL)), CHECK (source_account_id IS NOT NULL OR destination_account_id IS NOT NULL), CHECK (source_account_id IS NULL OR destination_account_id IS NULL OR source_account_id <> destination_account_id), CHECK (is_complete = (source_account_id IS NOT NULL AND destination_account_id IS NOT NULL)), CHECK (source_amount_minor > 0 AND destination_amount_minor > 0), CHECK (source_amount_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (destination_amount_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK ((implied_rate_base IS NULL) = (implied_rate_quote IS NULL) AND (implied_rate_quote IS NULL) = (implied_rate_numerator IS NULL) AND (implied_rate_numerator IS NULL) = (implied_rate_denominator IS NULL)), CHECK (implied_rate_numerator IS NULL OR (implied_rate_numerator <> '' AND implied_rate_numerator NOT GLOB '*[^0-9]*' AND implied_rate_denominator <> '' AND implied_rate_denominator NOT GLOB '*[^0-9]*')), CHECK ((fee_minor IS NULL) = (fee_currency IS NULL) AND (fee_minor IS NULL) = (fee_account_id IS NULL)), CHECK (fee_minor IS NULL OR fee_minor > 0), CHECK (sale_kind IS NULL OR sale_kind IN ('full', 'partial')), CHECK ((sale_kind IS NULL) = (sale_pre_minor IS NULL) AND (sale_kind IS NULL) = (sale_pre_currency IS NULL) AND (sale_kind IS NULL) = (sale_removed_minor IS NULL) AND (sale_kind IS NULL) = (sale_removed_currency IS NULL) AND (sale_kind IS NULL) = (sale_gross_minor IS NULL) AND (sale_kind IS NULL) = (sale_gross_currency IS NULL) AND (sale_kind IS NULL) = (sale_fee_confirmed IS NULL)), CHECK ((sale_net_minor IS NULL) = (sale_net_currency IS NULL) AND (sale_net_minor IS NULL OR sale_kind IS NOT NULL)), FOREIGN KEY (operation_id, revision) REFERENCES operation_revisions (operation_id, revision), FOREIGN KEY (source_account_id) REFERENCES accounts (id), FOREIGN KEY (destination_account_id) REFERENCES accounts (id), FOREIGN KEY (fee_account_id) REFERENCES accounts (id), FOREIGN KEY (supplied_rate_id) REFERENCES fx_evidence (id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table observations
  r'''CREATE TABLE "observations" ("operation_id" TEXT NOT NULL, "revision" INTEGER NOT NULL, "account_id" TEXT NOT NULL, "target_minor" INTEGER NOT NULL, "target_currency" TEXT NOT NULL, "kind" TEXT NOT NULL, "prior_observation_id" TEXT NULL, PRIMARY KEY ("operation_id", "revision"), CHECK (target_minor >= 0), CHECK (target_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (kind IN ('valuation', 'reconciliation')), FOREIGN KEY (operation_id, revision) REFERENCES operation_revisions (operation_id, revision), FOREIGN KEY (account_id) REFERENCES accounts (id)) STRICT''',
  // table observation_coverage
  r'''CREATE TABLE "observation_coverage" ("operation_id" TEXT NOT NULL, "revision" INTEGER NOT NULL, "scope" TEXT NOT NULL, "disposition" TEXT NOT NULL, "position" INTEGER NOT NULL, "covered_operation_id" TEXT NOT NULL, "pinned_revision" INTEGER NULL, PRIMARY KEY ("operation_id", "revision", "scope", "disposition", "position"), CHECK (scope IN ('observation', 'opening')), CHECK (disposition IN ('included', 'excluded')), CHECK (position >= 0), CHECK (length(covered_operation_id) BETWEEN 1 AND 64 AND covered_operation_id NOT GLOB '*[^A-Za-z0-9_-]*'), FOREIGN KEY (operation_id, revision) REFERENCES operation_revisions (operation_id, revision)) STRICT''',
  // table ownership_evidence
  r'''CREATE TABLE "ownership_evidence" ("operation_id" TEXT NOT NULL, "revision" INTEGER NOT NULL, "account_id" TEXT NOT NULL, "whole_minor" INTEGER NOT NULL, "whole_currency" TEXT NOT NULL, "share_numerator" TEXT NOT NULL, "share_denominator" TEXT NOT NULL, "owned_minor" INTEGER NOT NULL, "owned_currency" TEXT NOT NULL, "exact_numerator" TEXT NOT NULL, "exact_denominator" TEXT NOT NULL, "was_rounded" INTEGER NOT NULL CHECK ("was_rounded" IN (0, 1)), PRIMARY KEY ("operation_id", "revision"), CHECK (whole_minor >= 0 AND owned_minor >= 0), CHECK (whole_currency = owned_currency), CHECK (owned_currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (share_numerator <> '' AND share_numerator NOT GLOB '*[^0-9]*' AND share_denominator <> '' AND share_denominator NOT GLOB '*[^0-9]*'), FOREIGN KEY (operation_id, revision) REFERENCES operation_revisions (operation_id, revision), FOREIGN KEY (account_id) REFERENCES accounts (id)) STRICT''',
  // table selection_revisions
  r'''CREATE TABLE "selection_revisions" ("id" TEXT NOT NULL, "account_id" TEXT NOT NULL, "currency" TEXT NOT NULL, "effective_date" TEXT NOT NULL, "time_zone_id" TEXT NOT NULL, "date_source" TEXT NOT NULL, "time_precision" TEXT NOT NULL, "local_time_seconds" INTEGER NULL, "utc_offset_minutes" INTEGER NULL, "instant_utc_micros" INTEGER NULL, "interpretation_calendar" TEXT NULL, "interpretation_order" TEXT NULL, "interpretation_text" TEXT NULL, "mode" TEXT NOT NULL, "specified_minor" INTEGER NULL, "rationale" TEXT NULL, "prior_revision_id" TEXT NULL, "has_fingerprint" INTEGER NOT NULL CHECK ("has_fingerprint" IN (0, 1)), "fingerprint_currency" TEXT NULL, "fingerprint_owned_minor" INTEGER NULL, "fingerprint_contributors" TEXT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (effective_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (length(time_zone_id) > 0), CHECK (date_source IN ('quickEntryDefault', 'userEntered', 'pasted', 'template')), CHECK ((time_precision = 'dateOnly' AND local_time_seconds IS NULL AND utc_offset_minutes IS NULL AND instant_utc_micros IS NULL) OR (time_precision = 'instant' AND local_time_seconds BETWEEN 0 AND 86399 AND utc_offset_minutes BETWEEN -1080 AND 1080 AND instant_utc_micros IS NOT NULL)), CHECK ((interpretation_calendar IS NULL) = (interpretation_order IS NULL) AND (interpretation_order IS NULL) = (interpretation_text IS NULL)), CHECK (mode IN ('full', 'specified', 'excluded', 'undecided')), CHECK ((mode = 'specified') = (specified_minor IS NOT NULL)), CHECK (specified_minor IS NULL OR specified_minor >= 0), CHECK (has_fingerprint = (fingerprint_currency IS NOT NULL) AND has_fingerprint = (fingerprint_owned_minor IS NOT NULL) AND has_fingerprint = (fingerprint_contributors IS NOT NULL)), FOREIGN KEY (account_id) REFERENCES accounts (id), FOREIGN KEY (prior_revision_id) REFERENCES selection_revisions (id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table aggregation_groups
  r'''CREATE TABLE "aggregation_groups" ("id" TEXT NOT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table aggregation_members
  r'''CREATE TABLE "aggregation_members" ("group_id" TEXT NOT NULL, "account_id" TEXT NOT NULL, "role" TEXT NOT NULL, "position" INTEGER NOT NULL, PRIMARY KEY ("group_id", "account_id"), UNIQUE ("account_id"), UNIQUE ("group_id", "role", "position"), CHECK (role IN ('total', 'holding')), CHECK (position >= 0), FOREIGN KEY (group_id) REFERENCES aggregation_groups (id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (account_id) REFERENCES accounts (id)) STRICT''',
  // table aggregation_revisions
  r'''CREATE TABLE "aggregation_revisions" ("id" TEXT NOT NULL, "group_id" TEXT NOT NULL, "effective_date" TEXT NOT NULL, "representation" TEXT NOT NULL, "prior_revision_id" TEXT NULL, "reason" TEXT NULL, "reconciled_minor" INTEGER NULL, "reconciled_currency" TEXT NULL, "adjustment_account_id" TEXT NULL, "adjustment_minor" INTEGER NULL, "adjustment_currency" TEXT NULL, "adjustment_reason" TEXT NULL, "adjustment_operation_id" TEXT NULL, "supersedes_id" TEXT NULL UNIQUE, "review_status" TEXT NOT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (effective_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (representation IN ('total', 'holdings')), CHECK ((reconciled_minor IS NULL) = (reconciled_currency IS NULL)), CHECK ((adjustment_account_id IS NULL) = (adjustment_minor IS NULL) AND (adjustment_minor IS NULL) = (adjustment_currency IS NULL) AND (adjustment_minor IS NULL) = (adjustment_reason IS NULL)), CHECK (adjustment_minor IS NULL OR reconciled_minor IS NOT NULL), CHECK (adjustment_operation_id IS NULL OR adjustment_minor IS NOT NULL), FOREIGN KEY (adjustment_operation_id) REFERENCES operations (id) DEFERRABLE INITIALLY DEFERRED, CHECK (supersedes_id IS NULL OR supersedes_id <> id), FOREIGN KEY (supersedes_id) REFERENCES aggregation_revisions (id), CHECK (review_status IN ('notRequired', 'reconciled')), CHECK ((review_status = 'reconciled') = (reconciled_minor IS NOT NULL)), FOREIGN KEY (group_id) REFERENCES aggregation_groups (id), FOREIGN KEY (prior_revision_id) REFERENCES aggregation_revisions (id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (adjustment_account_id) REFERENCES accounts (id), FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table fx_evidence_retirements
  r'''CREATE TABLE "fx_evidence_retirements" ("evidence_id" TEXT NOT NULL, "reason" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, "ledger_revision" INTEGER NOT NULL, PRIMARY KEY ("evidence_id"), CHECK (length(trim(reason)) > 0), CHECK (ledger_revision >= 1), FOREIGN KEY (evidence_id) REFERENCES fx_evidence (id)) STRICT''',
  // table templates
  r'''CREATE TABLE "templates" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "type" TEXT NOT NULL, "account_id" TEXT NULL, "amount_minor" INTEGER NULL, "amount_currency" TEXT NULL, "category_id" TEXT NULL, "note" TEXT NULL, "recurrence_day" INTEGER NULL, "recurrence_starts_on" TEXT NULL, "recurrence_ends_on" TEXT NULL, "archived" INTEGER NOT NULL CHECK ("archived" IN (0, 1)), "updated_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (length(trim(name)) > 0), CHECK (type IN ('income', 'expense')), CHECK ((amount_minor IS NULL) = (amount_currency IS NULL)), CHECK (amount_minor IS NULL OR amount_minor > 0), CHECK ((recurrence_day IS NULL) = (recurrence_starts_on IS NULL)), CHECK (recurrence_day IS NULL OR recurrence_day BETWEEN 1 AND 31), CHECK (recurrence_ends_on IS NULL OR (recurrence_starts_on IS NOT NULL AND recurrence_ends_on >= recurrence_starts_on)), FOREIGN KEY (account_id) REFERENCES accounts (id), FOREIGN KEY (category_id) REFERENCES categories (id)) STRICT''',
  // table drafts
  r'''CREATE TABLE "drafts" ("id" TEXT NOT NULL, "command_id" TEXT NOT NULL UNIQUE, "kind" TEXT NOT NULL, "format_version" INTEGER NOT NULL, "body" TEXT NOT NULL, "missing_fields" TEXT NOT NULL, "review_codes" TEXT NOT NULL, "template_id" TEXT NULL, "occurrence_id" TEXT NULL UNIQUE, "created_at_utc" INTEGER NOT NULL, "updated_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (length(command_id) BETWEEN 1 AND 64 AND command_id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (kind IN ('entry', 'command', 'form')), CHECK (format_version >= 1), CHECK (json_valid(body)), CHECK (updated_at_utc >= created_at_utc), FOREIGN KEY (template_id) REFERENCES templates (id)) STRICT''',
  // table template_occurrences
  r'''CREATE TABLE "template_occurrences" ("occurrence_id" TEXT NOT NULL, "template_id" TEXT NOT NULL, "state" TEXT NOT NULL, "handled_at_utc" INTEGER NOT NULL, PRIMARY KEY ("occurrence_id"), CHECK (state IN ('drafted', 'dismissed')), CHECK (occurrence_id GLOB template_id || '@[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), FOREIGN KEY (template_id) REFERENCES templates (id)) STRICT''',
  // table receipt_operations
  r'''CREATE TABLE "receipt_operations" ("command_id" TEXT NOT NULL, "position" INTEGER NOT NULL, "operation_id" TEXT NOT NULL, PRIMARY KEY ("command_id", "position"), UNIQUE ("command_id", "operation_id"), CHECK (position >= 0), FOREIGN KEY (command_id) REFERENCES command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (operation_id) REFERENCES operations (id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table balance_projection
  r'''CREATE TABLE "balance_projection" ("account_id" TEXT NOT NULL, "as_of" TEXT NOT NULL, "input_revision" INTEGER NOT NULL, "stale" INTEGER NOT NULL CHECK ("stale" IN (0, 1)), "known" INTEGER NOT NULL CHECK ("known" IN (0, 1)), "balance_minor" INTEGER NULL, "balance_currency" TEXT NULL, "unknown_reason" TEXT NULL, PRIMARY KEY ("account_id", "as_of"), CHECK (as_of GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (input_revision >= 0), CHECK (known = (balance_minor IS NOT NULL) AND known = (balance_currency IS NOT NULL) AND known = (unknown_reason IS NULL)), FOREIGN KEY (account_id) REFERENCES accounts (id)) STRICT''',
  // table review_items
  r'''CREATE TABLE "review_items" ("id" INTEGER NOT NULL, "as_of" TEXT NOT NULL, "code" TEXT NOT NULL, "subjects" TEXT NOT NULL, "input_revision" INTEGER NOT NULL, "stale" INTEGER NOT NULL CHECK ("stale" IN (0, 1)), PRIMARY KEY ("id"), CHECK (as_of GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (length(code) > 0), CHECK (input_revision >= 0)) STRICT''',
  // table settings
  r'''CREATE TABLE "settings" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"), CHECK ("key" IN ('language', 'displayCurrency', 'lastAccountId', 'lastCategoryId'))) STRICT''',
  // table planning_meta
  r'''CREATE TABLE "planning_meta" ("singleton" INTEGER NOT NULL, "planning_revision" INTEGER NOT NULL, "created_at_utc" INTEGER NOT NULL, PRIMARY KEY ("singleton"), CHECK (singleton = 1), CHECK (planning_revision >= 0)) STRICT''',
  // table planning_command_receipts
  r'''CREATE TABLE "planning_command_receipts" ("command_id" TEXT NOT NULL, "kind" TEXT NOT NULL, "payload_digest" TEXT NOT NULL, "resulting_planning_revision" INTEGER NOT NULL UNIQUE, "ledger_command_id" TEXT NULL UNIQUE, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("command_id"), CHECK (length(command_id) BETWEEN 1 AND 64 AND command_id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (kind IN ('recordBenchmarkPrice', 'replaceBenchmarkPrice', 'retireBenchmarkPrice', 'assertStartDate', 'reviseStartAssertion', 'withdrawStartAssertion', 'saveSnapshot', 'withdrawSnapshot', 'recordPayment', 'recordPaymentWithExpense', 'revisePayment', 'voidPayment', 'allocatePayment', 'withdrawAllocation')), CHECK (length(payload_digest) > 0), CHECK (resulting_planning_revision >= 1), CHECK ((ledger_command_id IS NOT NULL) = (kind = 'recordPaymentWithExpense')), FOREIGN KEY (ledger_command_id) REFERENCES command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table benchmark_prices
  r'''CREATE TABLE "benchmark_prices" ("id" TEXT NOT NULL, "price_date" TEXT NOT NULL, "currency" TEXT NOT NULL, "price_minor" INTEGER NOT NULL, "unit_code" TEXT NOT NULL, "unit_mass_mg" INTEGER NOT NULL, "purity_numerator" TEXT NOT NULL, "purity_denominator" TEXT NOT NULL, "source" TEXT NOT NULL, "user_supplied" INTEGER NOT NULL CHECK ("user_supplied" IN (0, 1)), "replaces_id" TEXT NULL UNIQUE, "replacement_reason" TEXT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (price_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (currency GLOB 'THB:2:[0-9]*'), CHECK (price_minor > 0), CHECK (unit_code IN ('fineGram', 'thaiBar965')), CHECK (unit_mass_mg > 0), CHECK (purity_numerator <> '' AND purity_numerator NOT GLOB '*[^0-9]*' AND purity_numerator NOT GLOB '0*' AND purity_denominator <> '' AND purity_denominator NOT GLOB '*[^0-9]*' AND purity_denominator NOT GLOB '0*' AND length(purity_numerator) <= 18 AND length(purity_denominator) <= 18 AND CAST(purity_numerator AS INTEGER) <= CAST(purity_denominator AS INTEGER)), CHECK (length(trim(source)) > 0), CHECK (user_supplied = 1), CHECK (replaces_id IS NULL OR replaces_id <> id), CHECK ((replaces_id IS NULL) = (replacement_reason IS NULL)), CHECK (replacement_reason IS NULL OR length(trim(replacement_reason)) > 0), FOREIGN KEY (replaces_id) REFERENCES benchmark_prices (id), FOREIGN KEY (command_id) REFERENCES planning_command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table benchmark_price_retirements
  r'''CREATE TABLE "benchmark_price_retirements" ("price_id" TEXT NOT NULL, "reason" TEXT NOT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("price_id"), CHECK (length(trim(reason)) > 0), FOREIGN KEY (price_id) REFERENCES benchmark_prices (id), FOREIGN KEY (command_id) REFERENCES planning_command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table start_assertions
  r'''CREATE TABLE "start_assertions" ("id" TEXT NOT NULL, "prior_id" TEXT NULL UNIQUE, "state" TEXT NOT NULL, "kind" TEXT NOT NULL, "start_date" TEXT NOT NULL, "end_date" TEXT NULL, "entered_calendar" TEXT NOT NULL, "entered_hijri" TEXT NULL, "entered_hijri_end" TEXT NULL, "convention_id" TEXT NOT NULL, "evidence_source" TEXT NOT NULL, "reason" TEXT NOT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (prior_id IS NULL OR prior_id <> id), CHECK (state IN ('active', 'withdrawn')), CHECK (state = 'active' OR prior_id IS NOT NULL), CHECK (kind IN ('exactDate', 'dateRange')), CHECK (start_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK ((kind = 'dateRange') = (end_date IS NOT NULL)), CHECK (end_date IS NULL OR (end_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' AND end_date >= start_date)), CHECK (entered_calendar IN ('gregorian', 'hijri')), CHECK ((entered_calendar = 'hijri') = (entered_hijri IS NOT NULL)), CHECK (entered_hijri IS NULL OR entered_hijri GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (entered_hijri_end IS NULL OR (kind = 'dateRange' AND entered_hijri_end GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')), CHECK (length(convention_id) > 0), CHECK (evidence_source IN ('recordedEvidence', 'recollection', 'estimate')), CHECK (length(trim(reason)) > 0), FOREIGN KEY (prior_id) REFERENCES start_assertions (id), FOREIGN KEY (command_id) REFERENCES planning_command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table assessment_snapshots
  r'''CREATE TABLE "assessment_snapshots" ("id" TEXT NOT NULL, "supersedes_id" TEXT NULL UNIQUE, "as_of_date" TEXT NOT NULL, "anniversary_date" TEXT NOT NULL, "anniversary_hijri" TEXT NOT NULL, "hawl_start_date" TEXT NULL, "hawl_start_hijri" TEXT NULL, "hawl_start_evidence" TEXT NULL, "convention_id" TEXT NOT NULL, "policy_id" TEXT NOT NULL, "policy_status" TEXT NOT NULL, "policy_status_code" TEXT NULL, "display_status" TEXT NOT NULL, "evidence" TEXT NULL, "reasons" TEXT NOT NULL, "input_issues" TEXT NOT NULL, "base_kind" TEXT NOT NULL, "base_minor" INTEGER NULL, "known_subtotal_minor" INTEGER NULL, "threshold_minor" INTEGER NULL, "threshold_exact_numerator" TEXT NULL, "threshold_exact_denominator" TEXT NULL, "amount_kind" TEXT NOT NULL, "zakat_minor" INTEGER NULL, "zakat_exact_numerator" TEXT NULL, "zakat_exact_denominator" TEXT NULL, "was_rounded" INTEGER NOT NULL CHECK ("was_rounded" IN (0, 1)), "formula_key" TEXT NOT NULL, "currency" TEXT NOT NULL, "ledger_revision" INTEGER NOT NULL, "planning_revision" INTEGER NOT NULL, "inputs_encoding" BLOB NOT NULL, "inputs_digest" TEXT NOT NULL, "explanation" TEXT NOT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (supersedes_id IS NULL OR supersedes_id <> id), CHECK (as_of_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (anniversary_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (anniversary_hijri GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK ((hawl_start_date IS NULL) = (hawl_start_hijri IS NULL) AND (hawl_start_date IS NULL) = (hawl_start_evidence IS NULL)), CHECK (hawl_start_evidence IS NULL OR hawl_start_evidence IN ('supportedByRecords', 'userAttested', 'estimated', 'incomplete')), CHECK (length(convention_id) > 0), CHECK (length(policy_id) > 0), CHECK (policy_status IN ('unapproved', 'approved')), CHECK (policy_status_code IS NULL OR policy_status_code IN ('belowNisab', 'hawlRunning', 'dueProvisional', 'needsReview')), CHECK (display_status IN ('belowNisab', 'hawlRunning', 'dueProvisional', 'needsReview')), CHECK (evidence IS NULL OR evidence IN ('supportedByRecords', 'userAttested', 'estimated', 'incomplete')), CHECK (base_kind IN ('complete', 'subtotal', 'unknown')), CHECK ((base_kind = 'complete') = (base_minor IS NOT NULL) AND (base_kind = 'subtotal') = (known_subtotal_minor IS NOT NULL)), CHECK ((threshold_minor IS NULL) = (threshold_exact_numerator IS NULL) AND (threshold_minor IS NULL) = (threshold_exact_denominator IS NULL)), CHECK (amount_kind IN ('provisional', 'illustrative', 'none')), CHECK ((amount_kind = 'none') = (zakat_minor IS NULL)), CHECK ((zakat_minor IS NULL) = (zakat_exact_numerator IS NULL) AND (zakat_minor IS NULL) = (zakat_exact_denominator IS NULL)), CHECK (amount_kind <> 'provisional' OR (policy_status_code = 'dueProvisional' AND display_status = 'dueProvisional')), CHECK (amount_kind <> 'none' OR was_rounded = 0), CHECK (length(formula_key) > 0), CHECK (currency GLOB 'THB:2:[0-9]*'), CHECK (ledger_revision >= 0 AND planning_revision >= 0), CHECK (length(inputs_encoding) > 0), CHECK (length(inputs_digest) = 64 AND inputs_digest NOT GLOB '*[^0-9a-f]*'), CHECK (length(explanation) > 0), FOREIGN KEY (supersedes_id) REFERENCES assessment_snapshots (id), FOREIGN KEY (command_id) REFERENCES planning_command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table assessment_contributions
  r'''CREATE TABLE "assessment_contributions" ("snapshot_id" TEXT NOT NULL, "account_id" TEXT NOT NULL, "position" INTEGER NOT NULL, "account_name_at_save" TEXT NOT NULL, "account_type" TEXT NOT NULL, "currency" TEXT NOT NULL, "owned_minor" INTEGER NULL, "owned_status" TEXT NOT NULL, "selection_mode" TEXT NULL, "specified_minor" INTEGER NULL, "selection_freshness" TEXT NOT NULL, "contribution_minor" INTEGER NULL, "contribution_status" TEXT NOT NULL, "fx_evidence_id" TEXT NULL, "fx_rate_numerator" TEXT NULL, "fx_rate_denominator" TEXT NULL, "was_rounded" INTEGER NOT NULL CHECK ("was_rounded" IN (0, 1)), "last_valuation_date" TEXT NULL, "anniversary_confirmation" TEXT NOT NULL, PRIMARY KEY ("snapshot_id", "account_id"), UNIQUE ("snapshot_id", "position"), CHECK (position >= 0), CHECK (length(trim(account_name_at_save)) > 0), CHECK (account_type IN ('cash', 'bank', 'eWallet', 'investment')), CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (owned_status IN ('known', 'unknown')), CHECK ((owned_status = 'known') = (owned_minor IS NOT NULL)), CHECK (selection_mode IS NULL OR selection_mode IN ('full', 'specified', 'excluded', 'undecided')), CHECK (selection_freshness IN ('fresh', 'stale', 'none')), CHECK (contribution_status IN ('included', 'excluded', 'undecided', 'stale', 'unknown', 'missingFx')), CHECK (contribution_minor IS NULL OR contribution_status IN ('included', 'excluded')), CHECK ((fx_rate_numerator IS NULL) = (fx_rate_denominator IS NULL)), CHECK (last_valuation_date IS NULL OR last_valuation_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (anniversary_confirmation IN ('observedOnDate', 'userConfirmed', 'notRequired', 'unresolved')), FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id), FOREIGN KEY (account_id) REFERENCES accounts (id)) STRICT''',
  // table assessment_benchmarks_used
  r'''CREATE TABLE "assessment_benchmarks_used" ("snapshot_id" TEXT NOT NULL, "point_date" TEXT NOT NULL, "benchmark_price_id" TEXT NOT NULL, "price_date" TEXT NOT NULL, "price_minor" INTEGER NOT NULL, "price_currency" TEXT NOT NULL, "unit_code" TEXT NOT NULL, "unit_mass_mg" INTEGER NOT NULL, "purity_numerator" TEXT NOT NULL, "purity_denominator" TEXT NOT NULL, "source" TEXT NOT NULL, "user_supplied" INTEGER NOT NULL CHECK ("user_supplied" IN (0, 1)), PRIMARY KEY ("snapshot_id", "point_date"), CHECK (point_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (price_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (price_minor > 0), CHECK (price_currency GLOB 'THB:2:[0-9]*'), CHECK (unit_code IN ('fineGram', 'thaiBar965')), CHECK (unit_mass_mg > 0), CHECK (purity_numerator <> '' AND purity_numerator NOT GLOB '*[^0-9]*' AND purity_denominator <> '' AND purity_denominator NOT GLOB '*[^0-9]*'), CHECK (length(trim(source)) > 0), FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id), FOREIGN KEY (benchmark_price_id) REFERENCES benchmark_prices (id)) STRICT''',
  // table assessment_receipts
  r'''CREATE TABLE "assessment_receipts" ("snapshot_id" TEXT NOT NULL, "position" INTEGER NOT NULL, "operation_id" TEXT NOT NULL, "effective_date" TEXT NOT NULL, "amount_minor" INTEGER NOT NULL, "currency" TEXT NOT NULL, PRIMARY KEY ("snapshot_id", "position"), CHECK (position >= 0), CHECK (effective_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id), FOREIGN KEY (operation_id) REFERENCES operations (id)) STRICT''',
  // table snapshot_annotations
  r'''CREATE TABLE "snapshot_annotations" ("id" TEXT NOT NULL, "snapshot_id" TEXT NOT NULL, "kind" TEXT NOT NULL, "reason" TEXT NOT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), UNIQUE ("snapshot_id", "kind"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (kind IN ('withdrawn')), CHECK (length(trim(reason)) > 0), FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id), FOREIGN KEY (command_id) REFERENCES planning_command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table zakat_payments
  r'''CREATE TABLE "zakat_payments" ("id" TEXT NOT NULL, "current_revision" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (current_revision >= 1)) STRICT''',
  // table zakat_payment_revisions
  r'''CREATE TABLE "zakat_payment_revisions" ("payment_id" TEXT NOT NULL, "revision" INTEGER NOT NULL, "prior_revision" INTEGER NULL, "state" TEXT NOT NULL, "amount_minor" INTEGER NOT NULL, "currency" TEXT NOT NULL, "effective_date" TEXT NOT NULL, "time_zone_id" TEXT NOT NULL, "date_source" TEXT NOT NULL, "time_precision" TEXT NOT NULL, "local_time_seconds" INTEGER NULL, "utc_offset_minutes" INTEGER NULL, "instant_utc_micros" INTEGER NULL, "interpretation_calendar" TEXT NULL, "interpretation_order" TEXT NULL, "interpretation_text" TEXT NULL, "note" TEXT NULL, "ledger_link" TEXT NOT NULL, "linked_operation_id" TEXT NULL, "reason" TEXT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("payment_id", "revision"), CHECK ((revision = 1 AND prior_revision IS NULL) OR prior_revision = revision - 1), CHECK (state IN ('confirmed', 'void')), CHECK (amount_minor > 0), CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (effective_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'), CHECK (length(time_zone_id) > 0), CHECK (date_source IN ('quickEntryDefault', 'userEntered', 'pasted', 'template')), CHECK ((time_precision = 'dateOnly' AND local_time_seconds IS NULL AND utc_offset_minutes IS NULL AND instant_utc_micros IS NULL) OR (time_precision = 'instant' AND local_time_seconds BETWEEN 0 AND 86399 AND utc_offset_minutes BETWEEN -1080 AND 1080 AND instant_utc_micros IS NOT NULL)), CHECK ((interpretation_calendar IS NULL) = (interpretation_order IS NULL) AND (interpretation_order IS NULL) = (interpretation_text IS NULL)), CHECK (ledger_link IN ('none', 'existingExpense', 'createdExpense')), CHECK ((ledger_link = 'none') = (linked_operation_id IS NULL)), CHECK (revision = 1 OR (reason IS NOT NULL AND length(trim(reason)) > 0)), FOREIGN KEY (payment_id) REFERENCES zakat_payments (id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (payment_id, prior_revision) REFERENCES zakat_payment_revisions (payment_id, revision), FOREIGN KEY (linked_operation_id) REFERENCES operations (id) DEFERRABLE INITIALLY DEFERRED, FOREIGN KEY (command_id) REFERENCES planning_command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // table payment_allocations
  r'''CREATE TABLE "payment_allocations" ("id" TEXT NOT NULL, "payment_id" TEXT NOT NULL, "snapshot_id" TEXT NOT NULL, "amount_minor" INTEGER NOT NULL, "currency" TEXT NOT NULL, "state" TEXT NOT NULL, "prior_id" TEXT NULL UNIQUE, "review_note" TEXT NULL, "command_id" TEXT NOT NULL, "recorded_at_utc" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (length(id) BETWEEN 1 AND 64 AND id NOT GLOB '*[^A-Za-z0-9_-]*'), CHECK (amount_minor > 0), CHECK (currency GLOB '[A-Z][A-Z][A-Z]:[0-6]:[0-9]*'), CHECK (state IN ('active', 'withdrawn')), CHECK ((state = 'withdrawn') = (prior_id IS NOT NULL)), CHECK (prior_id IS NULL OR prior_id <> id), CHECK (review_note IS NULL OR review_note IN ('advancePayment')), FOREIGN KEY (payment_id) REFERENCES zakat_payments (id), FOREIGN KEY (snapshot_id) REFERENCES assessment_snapshots (id), FOREIGN KEY (prior_id) REFERENCES payment_allocations (id), FOREIGN KEY (command_id) REFERENCES planning_command_receipts (command_id) DEFERRABLE INITIALLY DEFERRED) STRICT''',
  // index operation_revisions_display
  r'''CREATE INDEX operation_revisions_display ON operation_revisions (display_key)''',
  // index operation_revisions_date
  r'''CREATE INDEX operation_revisions_date ON operation_revisions (effective_date)''',
  // index movements_account
  r'''CREATE INDEX movements_account ON movements (account_id)''',
  // index aggregation_members_one_total
  r"""CREATE UNIQUE INDEX aggregation_members_one_total ON aggregation_members (group_id) WHERE role = 'total'""",
  // trigger account_revisions_no_update
  r'''CREATE TRIGGER account_revisions_no_update BEFORE UPDATE ON account_revisions BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger account_revisions_no_delete
  r'''CREATE TRIGGER account_revisions_no_delete BEFORE DELETE ON account_revisions BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger operation_revisions_no_update
  r'''CREATE TRIGGER operation_revisions_no_update BEFORE UPDATE ON operation_revisions BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger operation_revisions_no_delete
  r'''CREATE TRIGGER operation_revisions_no_delete BEFORE DELETE ON operation_revisions BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger movements_no_update
  r'''CREATE TRIGGER movements_no_update BEFORE UPDATE ON movements BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger movements_no_delete
  r'''CREATE TRIGGER movements_no_delete BEFORE DELETE ON movements BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger transfer_details_no_update
  r'''CREATE TRIGGER transfer_details_no_update BEFORE UPDATE ON transfer_details BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger transfer_details_no_delete
  r'''CREATE TRIGGER transfer_details_no_delete BEFORE DELETE ON transfer_details BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger observations_no_update
  r'''CREATE TRIGGER observations_no_update BEFORE UPDATE ON observations BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger observations_no_delete
  r'''CREATE TRIGGER observations_no_delete BEFORE DELETE ON observations BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger observation_coverage_no_update
  r'''CREATE TRIGGER observation_coverage_no_update BEFORE UPDATE ON observation_coverage BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger observation_coverage_no_delete
  r'''CREATE TRIGGER observation_coverage_no_delete BEFORE DELETE ON observation_coverage BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger ownership_evidence_no_update
  r'''CREATE TRIGGER ownership_evidence_no_update BEFORE UPDATE ON ownership_evidence BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger ownership_evidence_no_delete
  r'''CREATE TRIGGER ownership_evidence_no_delete BEFORE DELETE ON ownership_evidence BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger selection_revisions_no_update
  r'''CREATE TRIGGER selection_revisions_no_update BEFORE UPDATE ON selection_revisions BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger selection_revisions_no_delete
  r'''CREATE TRIGGER selection_revisions_no_delete BEFORE DELETE ON selection_revisions BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger aggregation_groups_no_update
  r'''CREATE TRIGGER aggregation_groups_no_update BEFORE UPDATE ON aggregation_groups BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger aggregation_groups_no_delete
  r'''CREATE TRIGGER aggregation_groups_no_delete BEFORE DELETE ON aggregation_groups BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger aggregation_members_no_update
  r'''CREATE TRIGGER aggregation_members_no_update BEFORE UPDATE ON aggregation_members BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger aggregation_members_no_delete
  r'''CREATE TRIGGER aggregation_members_no_delete BEFORE DELETE ON aggregation_members BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger aggregation_revisions_no_update
  r'''CREATE TRIGGER aggregation_revisions_no_update BEFORE UPDATE ON aggregation_revisions BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger aggregation_revisions_no_delete
  r'''CREATE TRIGGER aggregation_revisions_no_delete BEFORE DELETE ON aggregation_revisions BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger fx_evidence_no_update
  r'''CREATE TRIGGER fx_evidence_no_update BEFORE UPDATE ON fx_evidence BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger fx_evidence_no_delete
  r'''CREATE TRIGGER fx_evidence_no_delete BEFORE DELETE ON fx_evidence BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger fx_evidence_retirements_no_update
  r'''CREATE TRIGGER fx_evidence_retirements_no_update BEFORE UPDATE ON fx_evidence_retirements BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger fx_evidence_retirements_no_delete
  r'''CREATE TRIGGER fx_evidence_retirements_no_delete BEFORE DELETE ON fx_evidence_retirements BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger command_receipts_no_update
  r'''CREATE TRIGGER command_receipts_no_update BEFORE UPDATE ON command_receipts BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger command_receipts_no_delete
  r'''CREATE TRIGGER command_receipts_no_delete BEFORE DELETE ON command_receipts BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger receipt_operations_no_update
  r'''CREATE TRIGGER receipt_operations_no_update BEFORE UPDATE ON receipt_operations BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger receipt_operations_no_delete
  r'''CREATE TRIGGER receipt_operations_no_delete BEFORE DELETE ON receipt_operations BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger accounts_no_delete
  r'''CREATE TRIGGER accounts_no_delete BEFORE DELETE ON accounts BEGIN SELECT RAISE(ABORT, 'ledger_no_delete'); END''',
  // trigger operations_no_delete
  r'''CREATE TRIGGER operations_no_delete BEFORE DELETE ON operations BEGIN SELECT RAISE(ABORT, 'ledger_no_delete'); END''',
  // trigger dataset_meta_no_delete
  r'''CREATE TRIGGER dataset_meta_no_delete BEFORE DELETE ON dataset_meta BEGIN SELECT RAISE(ABORT, 'ledger_no_delete'); END''',
  // trigger operations_pointer_insert
  r'''CREATE TRIGGER operations_pointer_insert BEFORE INSERT ON operations WHEN NOT EXISTS (SELECT 1 FROM operation_revisions r WHERE r.operation_id = NEW.id AND r.revision = NEW.current_revision) OR EXISTS (SELECT 1 FROM operation_revisions r WHERE r.operation_id = NEW.id AND r.revision > NEW.current_revision) BEGIN SELECT RAISE(ABORT, 'ledger_pointer'); END''',
  // trigger operations_pointer_update
  r'''CREATE TRIGGER operations_pointer_update BEFORE UPDATE ON operations WHEN NOT EXISTS (SELECT 1 FROM operation_revisions r WHERE r.operation_id = NEW.id AND r.revision = NEW.current_revision) OR EXISTS (SELECT 1 FROM operation_revisions r WHERE r.operation_id = NEW.id AND r.revision > NEW.current_revision) BEGIN SELECT RAISE(ABORT, 'ledger_pointer'); END''',
  // trigger accounts_pointer_insert
  r'''CREATE TRIGGER accounts_pointer_insert BEFORE INSERT ON accounts WHEN NOT EXISTS (SELECT 1 FROM account_revisions r WHERE r.account_id = NEW.id AND r.revision = NEW.current_revision AND r.name = NEW.name AND r.type = NEW.type AND r.currency = NEW.currency AND r.archived = NEW.archived AND r.investment_subtype IS NEW.investment_subtype AND r.ticker_label IS NEW.ticker_label) OR EXISTS (SELECT 1 FROM account_revisions r WHERE r.account_id = NEW.id AND r.revision > NEW.current_revision) BEGIN SELECT RAISE(ABORT, 'ledger_pointer'); END''',
  // trigger accounts_pointer_update
  r'''CREATE TRIGGER accounts_pointer_update BEFORE UPDATE ON accounts WHEN NOT EXISTS (SELECT 1 FROM account_revisions r WHERE r.account_id = NEW.id AND r.revision = NEW.current_revision AND r.name = NEW.name AND r.type = NEW.type AND r.currency = NEW.currency AND r.archived = NEW.archived AND r.investment_subtype IS NEW.investment_subtype AND r.ticker_label IS NEW.ticker_label) OR EXISTS (SELECT 1 FROM account_revisions r WHERE r.account_id = NEW.id AND r.revision > NEW.current_revision) BEGIN SELECT RAISE(ABORT, 'ledger_pointer'); END''',
  // trigger movements_sealed
  r'''CREATE TRIGGER movements_sealed BEFORE INSERT ON movements WHEN EXISTS (SELECT 1 FROM operation_revisions r JOIN command_receipts c ON c.command_id = r.command_id WHERE r.operation_id = NEW.operation_id AND r.revision = NEW.revision) BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger transfer_details_sealed
  r'''CREATE TRIGGER transfer_details_sealed BEFORE INSERT ON transfer_details WHEN EXISTS (SELECT 1 FROM operation_revisions r JOIN command_receipts c ON c.command_id = r.command_id WHERE r.operation_id = NEW.operation_id AND r.revision = NEW.revision) BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger observations_sealed
  r'''CREATE TRIGGER observations_sealed BEFORE INSERT ON observations WHEN EXISTS (SELECT 1 FROM operation_revisions r JOIN command_receipts c ON c.command_id = r.command_id WHERE r.operation_id = NEW.operation_id AND r.revision = NEW.revision) BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger observation_coverage_sealed
  r'''CREATE TRIGGER observation_coverage_sealed BEFORE INSERT ON observation_coverage WHEN EXISTS (SELECT 1 FROM operation_revisions r JOIN command_receipts c ON c.command_id = r.command_id WHERE r.operation_id = NEW.operation_id AND r.revision = NEW.revision) BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger ownership_evidence_sealed
  r'''CREATE TRIGGER ownership_evidence_sealed BEFORE INSERT ON ownership_evidence WHEN EXISTS (SELECT 1 FROM operation_revisions r JOIN command_receipts c ON c.command_id = r.command_id WHERE r.operation_id = NEW.operation_id AND r.revision = NEW.revision) BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger aggregation_members_sealed
  r'''CREATE TRIGGER aggregation_members_sealed BEFORE INSERT ON aggregation_members WHEN EXISTS (SELECT 1 FROM aggregation_groups g JOIN command_receipts c ON c.command_id = g.command_id WHERE g.id = NEW.group_id) BEGIN SELECT RAISE(ABORT, 'ledger_append_only'); END''',
  // trigger command_receipts_next_revision
  r'''CREATE TRIGGER command_receipts_next_revision BEFORE INSERT ON command_receipts WHEN NEW.resulting_revision <> (SELECT ledger_revision FROM dataset_meta WHERE singleton = 1) + 1 BEGIN SELECT RAISE(ABORT, 'ledger_revision'); END''',
  // trigger dataset_meta_revision
  r'''CREATE TRIGGER dataset_meta_revision BEFORE UPDATE OF ledger_revision ON dataset_meta WHEN NEW.ledger_revision <> OLD.ledger_revision + 1 OR NOT EXISTS (SELECT 1 FROM command_receipts WHERE resulting_revision = NEW.ledger_revision) BEGIN SELECT RAISE(ABORT, 'ledger_revision'); END''',
  // trigger dataset_meta_identity
  r'''CREATE TRIGGER dataset_meta_identity BEFORE UPDATE OF dataset_id, generation ON dataset_meta BEGIN SELECT RAISE(ABORT, 'ledger_identity'); END''',
  // trigger planning_command_receipts_no_update
  r'''CREATE TRIGGER planning_command_receipts_no_update BEFORE UPDATE ON planning_command_receipts BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger planning_command_receipts_no_delete
  r'''CREATE TRIGGER planning_command_receipts_no_delete BEFORE DELETE ON planning_command_receipts BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger benchmark_prices_no_update
  r'''CREATE TRIGGER benchmark_prices_no_update BEFORE UPDATE ON benchmark_prices BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger benchmark_prices_no_delete
  r'''CREATE TRIGGER benchmark_prices_no_delete BEFORE DELETE ON benchmark_prices BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger benchmark_price_retirements_no_update
  r'''CREATE TRIGGER benchmark_price_retirements_no_update BEFORE UPDATE ON benchmark_price_retirements BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger benchmark_price_retirements_no_delete
  r'''CREATE TRIGGER benchmark_price_retirements_no_delete BEFORE DELETE ON benchmark_price_retirements BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger start_assertions_no_update
  r'''CREATE TRIGGER start_assertions_no_update BEFORE UPDATE ON start_assertions BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger start_assertions_no_delete
  r'''CREATE TRIGGER start_assertions_no_delete BEFORE DELETE ON start_assertions BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_snapshots_no_update
  r'''CREATE TRIGGER assessment_snapshots_no_update BEFORE UPDATE ON assessment_snapshots BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_snapshots_no_delete
  r'''CREATE TRIGGER assessment_snapshots_no_delete BEFORE DELETE ON assessment_snapshots BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_contributions_no_update
  r'''CREATE TRIGGER assessment_contributions_no_update BEFORE UPDATE ON assessment_contributions BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_contributions_no_delete
  r'''CREATE TRIGGER assessment_contributions_no_delete BEFORE DELETE ON assessment_contributions BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_benchmarks_used_no_update
  r'''CREATE TRIGGER assessment_benchmarks_used_no_update BEFORE UPDATE ON assessment_benchmarks_used BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_benchmarks_used_no_delete
  r'''CREATE TRIGGER assessment_benchmarks_used_no_delete BEFORE DELETE ON assessment_benchmarks_used BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_receipts_no_update
  r'''CREATE TRIGGER assessment_receipts_no_update BEFORE UPDATE ON assessment_receipts BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_receipts_no_delete
  r'''CREATE TRIGGER assessment_receipts_no_delete BEFORE DELETE ON assessment_receipts BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger snapshot_annotations_no_update
  r'''CREATE TRIGGER snapshot_annotations_no_update BEFORE UPDATE ON snapshot_annotations BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger snapshot_annotations_no_delete
  r'''CREATE TRIGGER snapshot_annotations_no_delete BEFORE DELETE ON snapshot_annotations BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger zakat_payment_revisions_no_update
  r'''CREATE TRIGGER zakat_payment_revisions_no_update BEFORE UPDATE ON zakat_payment_revisions BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger zakat_payment_revisions_no_delete
  r'''CREATE TRIGGER zakat_payment_revisions_no_delete BEFORE DELETE ON zakat_payment_revisions BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger payment_allocations_no_update
  r'''CREATE TRIGGER payment_allocations_no_update BEFORE UPDATE ON payment_allocations BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger payment_allocations_no_delete
  r'''CREATE TRIGGER payment_allocations_no_delete BEFORE DELETE ON payment_allocations BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger planning_meta_no_delete
  r'''CREATE TRIGGER planning_meta_no_delete BEFORE DELETE ON planning_meta BEGIN SELECT RAISE(ABORT, 'planning_no_delete'); END''',
  // trigger zakat_payments_no_delete
  r'''CREATE TRIGGER zakat_payments_no_delete BEFORE DELETE ON zakat_payments BEGIN SELECT RAISE(ABORT, 'planning_no_delete'); END''',
  // trigger zakat_payments_pointer_insert
  r'''CREATE TRIGGER zakat_payments_pointer_insert BEFORE INSERT ON zakat_payments WHEN NOT EXISTS (SELECT 1 FROM zakat_payment_revisions r WHERE r.payment_id = NEW.id AND r.revision = NEW.current_revision) OR EXISTS (SELECT 1 FROM zakat_payment_revisions r WHERE r.payment_id = NEW.id AND r.revision > NEW.current_revision) BEGIN SELECT RAISE(ABORT, 'planning_pointer'); END''',
  // trigger zakat_payments_pointer_update
  r'''CREATE TRIGGER zakat_payments_pointer_update BEFORE UPDATE ON zakat_payments WHEN NOT EXISTS (SELECT 1 FROM zakat_payment_revisions r WHERE r.payment_id = NEW.id AND r.revision = NEW.current_revision) OR EXISTS (SELECT 1 FROM zakat_payment_revisions r WHERE r.payment_id = NEW.id AND r.revision > NEW.current_revision) BEGIN SELECT RAISE(ABORT, 'planning_pointer'); END''',
  // trigger assessment_contributions_sealed
  r'''CREATE TRIGGER assessment_contributions_sealed BEFORE INSERT ON assessment_contributions WHEN EXISTS (SELECT 1 FROM assessment_snapshots s JOIN planning_command_receipts c ON c.command_id = s.command_id WHERE s.id = NEW.snapshot_id) BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_benchmarks_used_sealed
  r'''CREATE TRIGGER assessment_benchmarks_used_sealed BEFORE INSERT ON assessment_benchmarks_used WHEN EXISTS (SELECT 1 FROM assessment_snapshots s JOIN planning_command_receipts c ON c.command_id = s.command_id WHERE s.id = NEW.snapshot_id) BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger assessment_receipts_sealed
  r'''CREATE TRIGGER assessment_receipts_sealed BEFORE INSERT ON assessment_receipts WHEN EXISTS (SELECT 1 FROM assessment_snapshots s JOIN planning_command_receipts c ON c.command_id = s.command_id WHERE s.id = NEW.snapshot_id) BEGIN SELECT RAISE(ABORT, 'planning_append_only'); END''',
  // trigger planning_command_receipts_next_revision
  r'''CREATE TRIGGER planning_command_receipts_next_revision BEFORE INSERT ON planning_command_receipts WHEN NEW.resulting_planning_revision <> (SELECT planning_revision FROM planning_meta WHERE singleton = 1) + 1 BEGIN SELECT RAISE(ABORT, 'planning_revision'); END''',
  // trigger planning_meta_revision
  r'''CREATE TRIGGER planning_meta_revision BEFORE UPDATE OF planning_revision ON planning_meta WHEN NEW.planning_revision <> OLD.planning_revision + 1 OR NOT EXISTS (SELECT 1 FROM planning_command_receipts WHERE resulting_planning_revision = NEW.planning_revision) BEGIN SELECT RAISE(ABORT, 'planning_revision'); END''',
  // trigger planning_meta_identity
  r'''CREATE TRIGGER planning_meta_identity BEFORE UPDATE OF singleton, created_at_utc ON planning_meta BEGIN SELECT RAISE(ABORT, 'planning_identity'); END''',
];

/// Replays the captured DDL; nothing else (no Drift table definitions).
final class _SchemaV2Database extends GeneratedDatabase {
  _SchemaV2Database(super.executor, this.identity, this.createdAtUtc);

  final LedgerDatasetIdentity identity;
  final int createdAtUtc;

  @override
  int get schemaVersion => schemaV2Version;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => transaction(() async {
      await customStatement('PRAGMA foreign_keys = ON');
      for (final statement in schemaV2Statements) {
        await customStatement(statement);
      }
      await customStatement(
        'INSERT INTO dataset_meta (singleton, dataset_id, generation, '
        'schema_version, ledger_revision, created_at_utc) '
        'VALUES (1, ?, ?, ?, 0, ?)',
        [
          identity.datasetId,
          identity.generation,
          schemaV2Version,
          createdAtUtc,
        ],
      );
      await customStatement(
        'INSERT INTO planning_meta (singleton, planning_revision, '
        'created_at_utc) VALUES (1, 0, ?)',
        [createdAtUtc],
      );
    }),
  );
}

/// Creates a new encrypted schema-v2 database at [ds] (empty ledger and
/// planning revision 0).
Future<void> createSchemaV2Database(
  TempDataset ds, {
  LedgerDatasetIdentity identity = testIdentity,
}) async {
  final opened = await const NativeEncryptedDatabaseOpener().open(
    ds.path,
    testKey(),
    EncryptedOpenMode.createNew,
  );
  expect(opened, isA<EncryptedOpenSuccess>(), reason: '$opened');
  final handle = (opened as EncryptedOpenSuccess).connection;
  final db = _SchemaV2Database(
    handle.connection,
    identity,
    encodeMicros(fixedClock()),
  );
  final version = await db.customSelect('PRAGMA user_version').getSingle();
  expect(version.data.values.first, schemaV2Version);
  await db.close();
  await handle.close();
}

/// Fills every v2 table with synthetic rows: the v1 fixture's 002 rows, an
/// FX-03-shaped account, then planning commands of every single-transaction
/// kind (prices, a replacement and a retirement, a start assertion and its
/// withdrawal, a saved estimate, a revised and voided payment with an
/// allocation and its withdrawal, a revised estimate itemising a receipt,
/// and its withdrawal). The database must be at schema v2; it is opened under
/// [schemaV2Plan] throughout.
Future<void> seedSchemaV2Database(TempDataset ds) async {
  await seedSchemaV1Database(ds, plan: schemaV2Plan);
  final store = TestStore(ds, plan: schemaV2Plan);
  await store.open();
  final ledger = LedgerService(
    store: store,
    clock: FixedClock(),
    ids: CounterIds(),
  );
  final h = PlanningHarness.attached(ledger, store.session!.repository);
  // An FX-03-shaped account whose history spans a full hawl before the v1
  // rows begin (2026-03), so the saved estimate has a provisional amount.
  await h.ledgerOk(
    'acc_zbank',
    const CreateAccountPayload(
      accountId: AccountId('zbank'),
      name: 'Synthetic zakat bank',
      typeCode: 'bank',
      currencyCode: 'THB',
    ),
  );
  await h.ledgerOk(
    'open_zbank',
    OpeningPayload(
      accountId: const AccountId('zbank'),
      amount: satang(20000000),
      effectiveDate: dateOnlyOn('2025-01-05'),
    ),
  );
  await h.ledgerOk(
    'sel_zbank',
    ConfirmSelectionPayload(
      selectionId: 'sel_zbank',
      accountId: const AccountId('zbank'),
      effectiveDate: dateOnlyOn('2025-01-05'),
      mode: SelectionMode.full,
    ),
  );
  await h.ledgerOk(
    'income_zbank',
    EntryPayload(
      type: RoutineEntryType.income,
      accountId: const AccountId('zbank'),
      amount: satang(20000000),
      effectiveDate: dateOnlyOn('2025-02-01'),
    ),
  );
  for (final (id, date) in [
    ('p_start', '2025-01-05'),
    ('p_mid', '2025-02-01'),
    ('p_receipt', '2025-06-01'),
    ('p_end', '2026-01-21'),
  ]) {
    await h.ok(
      'c_$id',
      RecordBenchmarkPricePayload(
        priceId: id,
        priceDate: d(date),
        priceText: '4000.00',
        unit: BenchmarkUnitCode.fineGram,
        source: 'Synthetic board',
      ),
    );
  }
  await h.ok(
    'c_replace',
    ReplaceBenchmarkPricePayload(
      priceId: 'p_mid2',
      replacesId: 'p_mid',
      reason: 'Synthetic typo',
      priceDate: d('2025-02-01'),
      priceText: '4000.00',
      unit: BenchmarkUnitCode.fineGram,
      source: 'Synthetic board',
    ),
  );
  await h.ok(
    'c_extra',
    RecordBenchmarkPricePayload(
      priceId: 'p_extra',
      priceDate: d('2025-07-01'),
      priceText: '4000.00',
      unit: BenchmarkUnitCode.fineGram,
      source: 'Synthetic board',
    ),
  );
  await h.ok(
    'c_retire',
    const RetireBenchmarkPricePayload(priceId: 'p_extra', reason: 'Synthetic'),
  );
  await h.ok(
    'c_assert',
    AssertStartDatePayload(
      assertionId: 'a1',
      assertionKind: AssertionKind.exactDate,
      start: GregorianEntry(d('2025-02-01')),
      evidenceSource: AssertionEvidenceSource.recollection,
      reason: 'Synthetic start',
    ),
  );
  await h.ok(
    'c_withdraw_assert',
    const WithdrawStartAssertionPayload(
      assertionId: 'a2',
      priorId: 'a1',
      reason: 'Synthetic withdrawal',
    ),
  );
  final snapshot = await h.preview('snap1');
  final saved = await h.save('c_save', snapshot);
  expect(saved, isA<PlanningCommitted>(), reason: describePlanning(saved));
  await h.ok(
    'c_pay',
    RecordPaymentPayload(
      paymentId: 'pay1',
      amountText: '1000.00',
      currencyCode: 'THB',
      effectiveDate: dateOnlyOn('2026-01-25'),
    ),
  );
  await h.ok(
    'c_revise_pay',
    const RevisePaymentPayload(
      paymentId: 'pay1',
      baseRevision: 1,
      reason: 'Synthetic typo',
      amountText: '900.00',
    ),
  );
  await h.ok(
    'c_alloc',
    const AllocatePaymentPayload(
      allocationId: 'al1',
      paymentId: 'pay1',
      snapshotId: 'snap1',
      amountText: '500.00',
    ),
  );
  await h.ok(
    'c_withdraw_alloc',
    const WithdrawAllocationPayload(withdrawalId: 'al1w', allocationId: 'al1'),
  );
  await h.ok(
    'c_void_pay',
    const VoidPaymentPayload(
      paymentId: 'pay1',
      baseRevision: 2,
      reason: 'Synthetic duplicate',
    ),
  );
  // A backdated receipt during the hawl, then a revised estimate that
  // itemises it (RCP-01) and supersedes the first one.
  await h.ledgerOk(
    'income2_zbank',
    EntryPayload(
      type: RoutineEntryType.income,
      accountId: const AccountId('zbank'),
      amount: satang(1000000),
      effectiveDate: dateOnlyOn('2025-06-01'),
    ),
  );
  final revised = await h.preview('snap2', supersedesId: 'snap1');
  final savedRevision = await h.save('c_save2', revised);
  expect(
    savedRevision,
    isA<PlanningCommitted>(),
    reason: describePlanning(savedRevision),
  );
  await h.ok(
    'c_withdraw_snap',
    const WithdrawSnapshotPayload(
      annotationId: 'w1',
      snapshotId: 'snap2',
      reason: 'Synthetic withdrawal',
    ),
  );
  final db = store.ledger.db;
  for (final table in schemaV2Tables) {
    final count = await db
        .customSelect('SELECT count(*) AS c FROM $table')
        .getSingle();
    expect(count.read<int>('c'), greaterThan(0), reason: table);
  }
  await store.close();
}
