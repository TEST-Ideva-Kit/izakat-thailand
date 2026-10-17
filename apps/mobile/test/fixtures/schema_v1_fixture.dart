// A real schema-v1 database fixture for the planning migration (004 T011;
// shared with 005 T003, data-model "Schema version ordering", rule 3).
//
// [schemaV1Statements] is the exact `sqlite_master` DDL (tables, indexes and
// triggers, in creation order) of a database created by the shipped v1 code
// (`LedgerMigrationPlan.current` with `targetVersion: 1`, commit 35b9776),
// captured on 2026-10-17 by opening a fresh database through the production
// opener and reading `SELECT type, name, sql FROM sqlite_master ORDER BY
// rowid`. It is regenerated only by repeating that capture against the v1
// code, never edited by hand. `migrations_planning_test.dart` checks that
// every statement is byte-identical to the same object in a fresh database
// created by the current code, so the fixture cannot drift from v1.
//
// [createSchemaV1Database] replays the DDL into a new encrypted file and
// [seedSchemaV1Database] fills every v1 table with synthetic rows through
// the 002 code path (LedgerService, LedgerRepository, DraftRepository), with
// the database opened under the v1 plan. Synthetic data only.
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/templates.dart';
import 'package:mobile/features/ledger/domain/transfers.dart';

import '../support/ledger_harness.dart';
import '../support/service_harness.dart';
import 'ledger_cases.dart';

/// The schema version the fixture was captured from.
const int schemaV1Version = 1;

/// The v1 plan, used only to open the fixture without upgrading it.
const LedgerMigrationPlan schemaV1Plan = LedgerMigrationPlan(
  targetVersion: schemaV1Version,
);

/// Every v1 table (the fixture seeds each one).
const List<String> schemaV1Tables = [
  'dataset_meta',
  'accounts',
  'command_receipts',
  'account_revisions',
  'operations',
  'categories',
  'operation_revisions',
  'movements',
  'fx_evidence',
  'transfer_details',
  'observations',
  'observation_coverage',
  'ownership_evidence',
  'selection_revisions',
  'aggregation_groups',
  'aggregation_members',
  'aggregation_revisions',
  'fx_evidence_retirements',
  'templates',
  'drafts',
  'template_occurrences',
  'receipt_operations',
  'balance_projection',
  'review_items',
  'settings',
];

/// Captured v1 DDL; see the library comment.
const List<String> schemaV1Statements = [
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
];

/// Replays the captured DDL; nothing else (no Drift table definitions).
final class _SchemaV1Database extends GeneratedDatabase {
  _SchemaV1Database(super.executor, this.identity, this.createdAtUtc);

  final LedgerDatasetIdentity identity;
  final int createdAtUtc;

  @override
  int get schemaVersion => schemaV1Version;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => transaction(() async {
      await customStatement('PRAGMA foreign_keys = ON');
      for (final statement in schemaV1Statements) {
        await customStatement(statement);
      }
      await customStatement(
        'INSERT INTO dataset_meta (singleton, dataset_id, generation, '
        'schema_version, ledger_revision, created_at_utc) '
        'VALUES (1, ?, ?, ?, 0, ?)',
        [
          identity.datasetId,
          identity.generation,
          schemaV1Version,
          createdAtUtc,
        ],
      );
    }),
  );
}

/// Creates a new encrypted schema-v1 database at [ds] (empty ledger).
Future<void> createSchemaV1Database(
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
  final db = _SchemaV1Database(
    handle.connection,
    identity,
    encodeMicros(fixedClock()),
  );
  final version = await db.customSelect('PRAGMA user_version').getSingle();
  expect(version.data.values.first, schemaV1Version);
  await db.close();
  await handle.close();
}

int encodeMicros(DateTime t) => t.toUtc().microsecondsSinceEpoch;

/// Fills every v1 table with synthetic rows through the 002 code path. The
/// database must be at schema v1; it is opened under [schemaV1Plan]. The
/// v2 fixture passes its own [plan] to seed the same 002 rows at v2.
Future<void> seedSchemaV1Database(
  TempDataset ds, {
  LedgerMigrationPlan plan = schemaV1Plan,
}) async {
  final ledger = (await ds.open(plan: plan))!;
  final repository = LedgerRepository(ledger.db);
  final session = LedgerSession(
    repository: repository,
    queries: LedgerQueries(repository),
    drafts: DraftRepository(repository),
    clock: FixedClock(),
  );
  final store = _Store(session);
  final service = LedgerService(
    store: store,
    clock: FixedClock(),
    ids: CounterIds(),
  );

  Future<void> ok(String id, CommandPayload payload) async {
    final result = await service.submit(
      LedgerCommand(
        id: CommandId(id),
        expectedRevision: await service.currentRevision(),
        payload: payload,
      ),
    );
    expect(result, isA<Committed>(), reason: describeResult(result));
  }

  Future<void> account(String id, String type, {String currency = 'THB'}) => ok(
    'acc_$id',
    CreateAccountPayload(
      accountId: AccountId(id),
      name: 'Synthetic $id',
      typeCode: type,
      currencyCode: currency,
    ),
  );

  expect(
    await service.saveCategory(id: 'groceries', name: 'Synthetic groceries'),
    LocalWriteResult.saved,
  );
  await account('cash', 'cash');
  await account('bank', 'bank');
  await account('fund', 'investment');
  await account('usd', 'bank', currency: 'USD');
  await account('joint', 'bank');
  for (final id in ['port', 'h1', 'h2']) {
    await account(id, 'investment');
  }
  await ok(
    'rename_bank',
    const UpdateAccountPayload(
      accountId: AccountId('bank'),
      baseRevision: 1,
      reason: 'Synthetic rename',
      name: 'Synthetic bank renamed',
    ),
  );
  for (final (id, amount) in [
    ('cash', baht(40000)),
    ('bank', baht(300000)),
    ('fund', baht(120000)),
    ('usd', dollars(1000)),
    ('port', baht(100000)),
    ('h1', baht(60000)),
    ('h2', baht(40000)),
  ]) {
    await ok(
      'open_$id',
      OpeningPayload(
        accountId: AccountId(id),
        amount: amount,
        effectiveDate: on(3, 1),
      ),
    );
  }
  await ok(
    'open_joint',
    ConfirmOwnershipPayload(
      opening: OpeningPayload(
        accountId: const AccountId('joint'),
        amount: baht(50000),
        effectiveDate: on(3, 1),
      ),
      wholeValue: baht(100000),
      share: Ratio.ints(1, 2),
    ),
  );
  await ok(
    'lunch',
    EntryPayload(
      type: RoutineEntryType.expense,
      accountId: const AccountId('cash'),
      amount: baht(120),
      effectiveDate: on(3, 5),
      categoryId: 'groceries',
    ),
  );
  await ok(
    'salary',
    EntryPayload(
      type: RoutineEntryType.income,
      accountId: const AccountId('bank'),
      amount: baht(30000),
      effectiveDate: on(3, 6),
    ),
  );
  await ok(
    'fix_lunch',
    ReviseOperationPayload(
      operationId: const OperationId('lunch'),
      baseRevision: 1,
      reason: 'Amount typo',
      replacement: EntryPayload(
        type: RoutineEntryType.expense,
        accountId: const AccountId('cash'),
        amount: baht(150),
        effectiveDate: on(3, 5),
        categoryId: 'groceries',
      ),
    ),
  );
  await ok(
    'coffee',
    EntryPayload(
      type: RoutineEntryType.expense,
      accountId: const AccountId('cash'),
      amount: baht(85),
      effectiveDate: on(3, 7),
    ),
  );
  await ok(
    'void_coffee',
    const VoidOperationPayload(
      operationId: OperationId('coffee'),
      baseRevision: 1,
      reason: 'Duplicate',
    ),
  );
  await ok(
    'dca',
    TransferPayload(
      source: const TrackedEndpoint(AccountId('bank')),
      destination: const TrackedEndpoint(AccountId('fund')),
      sourceAmount: baht(5000),
      fee: baht(50),
      effectiveDate: on(3, 10),
    ),
  );
  await ok(
    'value_fund',
    ObservationPayload(
      accountId: const AccountId('fund'),
      target: baht(128000),
      kind: ObservationKind.valuation,
      effectiveDate: on(3, 10),
      coverage: ObservationCoverage(included: const [OperationId('dca')]),
    ),
  );
  await ok(
    'sel_bank',
    ConfirmSelectionPayload(
      selectionId: 'sel_bank',
      accountId: const AccountId('bank'),
      effectiveDate: on(3, 2),
      mode: SelectionMode.full,
    ),
  );
  await ok(
    'grp',
    ConfigureAggregationPayload(
      groupId: 'grp',
      totalAccountId: const AccountId('port'),
      holdingAccountIds: const [AccountId('h1'), AccountId('h2')],
    ),
  );
  await ok(
    'agg1',
    SwitchAggregationPayload(
      revisionId: 'agg1',
      groupId: 'grp',
      effectiveDate: day(3, 2),
      representation: Representation.total,
    ),
  );
  for (final id in ['fx1', 'fx2']) {
    await ok(
      'rate_$id',
      RecordFxEvidencePayload(
        evidenceId: id,
        baseCode: 'USD',
        quoteCode: 'THB',
        quotePerBase: Ratio.ints(35, 1),
        asOf: day(3, id == 'fx1' ? 20 : 21),
        source: 'Synthetic bank board',
      ),
    );
  }
  await ok(
    'retire_fx2',
    const RetireFxEvidencePayload(evidenceId: 'fx2', reason: 'Synthetic'),
  );

  final template = (validateTemplate(
    id: 'tpl_salary',
    name: 'Synthetic salary',
    type: RoutineEntryType.income,
    accountId: const AccountId('bank'),
    amount: baht(30000),
    recurrence: MonthlyRecurrence(
      dayOfMonth: 25,
      startsOn: CalendarDate(2026, 1, 25),
    ),
  ) as Valid<EntryTemplate>).value;
  expect(await service.saveTemplate(template), LocalWriteResult.saved);
  expect(
    await service.dismissOccurrence('tpl_salary@2026-01-25'),
    LocalWriteResult.saved,
  );
  expect(
    await service.saveDraft(service.newEntryDraft(RoutineEntryType.expense)),
    DraftSaveResult.saved,
  );
  expect(
    await service.writeSetting(LocalSetting.language, 'th'),
    LocalWriteResult.saved,
  );
  expect(
    await repository.publishProjection(
      ProjectionRows(
        asOf: day(3, 31),
        balances: {
          const AccountId('cash'): KnownBalance(baht(39850), const [
            'open_cash',
          ]),
        },
        issues: const [
          ReviewIssue(ReviewIssueCode.unknownBalance, ['usd']),
        ],
      ),
      await repository.currentRevision(),
    ),
    isTrue,
  );

  for (final table in schemaV1Tables) {
    final count = await ledger.db
        .customSelect('SELECT count(*) AS c FROM $table')
        .getSingle();
    expect(count.read<int>('c'), greaterThan(0), reason: table);
  }
  await session.close();
  await ledger.close();
}

final class _Store implements LedgerStoreAccess {
  _Store(this.session);

  @override
  final LedgerSession? session;
}
