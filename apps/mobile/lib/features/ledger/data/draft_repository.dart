/// Encrypted local state outside the ledger revision: drafts, settings,
/// category labels, entry templates and handled template occurrences.
///
/// None of these writes is a ledger command: they change no ledger revision
/// and no balance, and need no receipt (data model: categories and templates
/// are local labels). Each write is idempotent by ID and runs in one
/// transaction in the encrypted database. Categories and templates are
/// archived, never deleted, so history keeps its labels.
///
/// Drafts live in the encrypted database, never in platform preferences or
/// OS state restoration. Saving a draft never changes the ledger revision or
/// any balance. A draft keeps the stable command ID of its eventual
/// submission, so a retry after a crash or reopen reuses that ID and the
/// receipt makes it complete exactly once. The draft is deleted in the same
/// transaction that commits its command (see `LedgerRepository.submit`).
///
/// Draft bodies are versioned JSON decoded strictly; malformed content
/// raises [LedgerDataCorrupt] instead of being repaired. No Flutter import.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../domain/entries.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/observations.dart';
import '../domain/revisions.dart';
import '../domain/sales.dart';
import '../domain/templates.dart';
import '../domain/transfers.dart';
import 'ledger_database.dart';
import 'ledger_mapping.dart';
import 'ledger_repository.dart';

/// Version 2 adds the entry draft's full date evidence (precision,
/// confirmed time, pasted text and reading) and pending date candidates.
/// Version 1 drafts still decode (those fields absent).
const int _formatVersion = 2;
const Set<int> _readableVersions = {1, 2};

/// What a draft holds.
sealed class DraftBody {
  const DraftBody();
}

/// A routine entry being filled in (possibly incomplete).
final class EntryDraftBody extends DraftBody {
  EntryDraftBody(
    this.draft, {
    this.pendingDateText,
    List<DateCandidate> pendingCandidates = const [],
    this.pendingSuggested,
  }) : pendingCandidates = List.unmodifiable(pendingCandidates);

  final EntryDraft draft;

  /// Pasted date text still awaiting an explicit reading; while set the
  /// draft cannot be submitted.
  final String? pendingDateText;

  /// The readings offered for [pendingDateText] (empty when none were
  /// stored). Confirm one with `EntryDraft.confirmPastedDate`.
  final List<DateCandidate> pendingCandidates;

  /// A locale-derived hint among [pendingCandidates]; never a confirmation.
  final DateCandidate? pendingSuggested;
}

/// A complete command payload kept for review or retry (for example after
/// `needsReview` or `storageUnavailable`).
final class CommandDraftBody extends DraftBody {
  const CommandDraftBody(this.payload);

  final CommandPayload payload;
}

/// Editors whose half-filled forms may be kept as [FormDraftBody].
enum FormEditorKind { transfer, fxEvidence, untrackedLink, sale, observation }

final RegExp _formKey = RegExp(r'^[A-Za-z0-9_.-]{1,64}$');

/// The raw, half-filled state of an editor form (ACC-10: a relaunch must
/// not lose it), kept encrypted like any draft. It is the user's text, not
/// a command: it is never submitted directly. The editor rebuilds its form
/// from [fields] and submits a typed command itself. [version] is the
/// editor's own field-layout version.
final class FormDraftBody extends DraftBody {
  FormDraftBody({
    required this.editor,
    required Map<String, String> fields,
    this.version = 1,
  }) : fields = Map.unmodifiable(fields) {
    if (version < 1 || version > 1000) {
      throw ArgumentError.value(version, 'version');
    }
    if (fields.length > maxFields) {
      throw ArgumentError.value(fields.length, 'fields', 'too many');
    }
    var total = 0;
    for (final e in fields.entries) {
      if (!_formKey.hasMatch(e.key)) {
        throw ArgumentError.value(e.key, 'fields', 'invalid key');
      }
      if (e.value.length > maxValueLength) {
        throw ArgumentError.value(e.key, 'fields', 'value too long');
      }
      total += e.key.length + e.value.length;
    }
    if (total > maxTotalLength) {
      throw ArgumentError.value(total, 'fields', 'too large');
    }
  }

  static const int maxFields = 64;
  static const int maxValueLength = 2000;
  static const int maxTotalLength = 16000;

  final FormEditorKind editor;
  final Map<String, String> fields;
  final int version;
}

/// One persisted draft. [commandId] is the stable retry identity.
final class LedgerDraft {
  LedgerDraft({
    required this.id,
    required this.commandId,
    required this.body,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    List<ReviewIssueCode> reviewCodes = const [],
  }) : reviewCodes = List.unmodifiable(reviewCodes);

  final String id;
  final CommandId commandId;
  final DraftBody body;

  /// Review items that kept it a draft, if any.
  final List<ReviewIssueCode> reviewCodes;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  List<String> get missingFields => switch (body) {
    EntryDraftBody(:final draft, :final pendingDateText) => [
      ...draft.missingFields,
      if (pendingDateText != null) 'effectiveDate',
    ],
    CommandDraftBody() || FormDraftBody() => const [],
  };
}

/// Outcome of looking up one draft.
sealed class DraftLookup {
  const DraftLookup();
}

final class DraftFound extends DraftLookup {
  const DraftFound(this.draft);

  final LedgerDraft draft;
}

final class DraftMissing extends DraftLookup {
  const DraftMissing();
}

/// The draft exists but this build cannot read it. Carries only its ID.
final class DraftUnreadable extends DraftLookup {
  const DraftUnreadable(this.id);

  final String id;
}

/// Raised by [DraftRepository.load] for an unreadable draft. Not a storage
/// failure: the ledger stays available.
final class UnreadableDraft implements Exception {
  const UnreadableDraft(this.id);

  final String id;

  @override
  String toString() => 'UnreadableDraft(<opaque>)';
}

/// A local category label. Archived labels stay readable for history.
final class CategoryLabel {
  const CategoryLabel({
    required this.id,
    required this.name,
    required this.archived,
  });

  final String id;
  final String name;
  final bool archived;
}

/// A stored template and whether it is archived (hidden from new drafts).
final class TemplateView {
  const TemplateView(this.template, {required this.archived});

  final EntryTemplate template;
  final bool archived;
}

/// Readable templates plus the IDs of rows this build cannot read.
final class TemplateListing {
  TemplateListing(List<TemplateView> templates, List<String> unreadableIds)
    : templates = List.unmodifiable(templates),
      unreadableIds = List.unmodifiable(unreadableIds);

  final List<TemplateView> templates;
  final List<String> unreadableIds;
}

/// Allowlisted local settings (non-financial or encrypted-only values).
enum LocalSetting { language, displayCurrency, lastAccountId, lastCategoryId }

class DraftRepository {
  DraftRepository(this._repository);

  final LedgerRepository _repository;

  /// Inserts or replaces [draft]. The ledger revision is untouched.
  Future<void> save(LedgerDraft draft) {
    final body = draft.body;
    if (body is EntryDraftBody &&
        (body.draft.id != draft.id ||
            body.draft.commandId != draft.commandId)) {
      throw ArgumentError.value(draft.id, 'draft', 'identity mismatch');
    }
    return _save(draft);
  }

  Future<void> _save(LedgerDraft draft) => _repository.exclusiveLocal(
    (db) => db.into(db.drafts).insertOnConflictUpdate(_draftRow(draft)),
  );

  static DraftsCompanion _draftRow(LedgerDraft draft) {
    final (kind, body) = switch (draft.body) {
      EntryDraftBody() => (
        'entry',
        _encodeEntryDraft(draft.body as EntryDraftBody),
      ),
      CommandDraftBody(:final payload) => ('command', encodePayload(payload)),
      FormDraftBody(:final editor, :final fields, :final version) => (
        'form',
        <String, Object?>{
          'editor': editor.name,
          'version': version,
          'fields': fields,
        },
      ),
    };
    final entry = draft.body is EntryDraftBody
        ? (draft.body as EntryDraftBody).draft
        : null;
    return DraftsCompanion.insert(
      id: draft.id,
      commandId: draft.commandId.value,
      kind: kind,
      formatVersion: _formatVersion,
      body: jsonEncode(body),
      missingFields: draft.missingFields.join(','),
      reviewCodes: [for (final c in draft.reviewCodes) c.name].join(','),
      templateId: Value(entry?.templateId),
      occurrenceId: Value(entry?.occurrenceId),
      createdAtUtc: encodeInstant(draft.createdAtUtc),
      updatedAtUtc: encodeInstant(draft.updatedAtUtc),
    );
  }

  /// Saves a draft created from a template occurrence and records the
  /// occurrence as drafted, in one transaction. Returns false (and writes
  /// nothing) when the occurrence was already drafted or dismissed.
  Future<bool> saveOccurrenceDraft(LedgerDraft draft, DateTime nowUtc) {
    final body = draft.body;
    final entry = body is EntryDraftBody ? body.draft : null;
    final templateId = entry?.templateId;
    final occurrenceId = entry?.occurrenceId;
    if (entry == null || templateId == null || occurrenceId == null) {
      throw ArgumentError.value(draft.id, 'draft', 'not an occurrence draft');
    }
    if (entry.id != draft.id || entry.commandId != draft.commandId) {
      throw ArgumentError.value(draft.id, 'draft', 'identity mismatch');
    }
    return _repository.exclusiveLocal((db) async {
      final handled = await (db.select(
        db.templateOccurrences,
      )..where((o) => o.occurrenceId.equals(occurrenceId))).getSingleOrNull();
      if (handled != null) return false;
      await db
          .into(db.templateOccurrences)
          .insert(
            TemplateOccurrencesCompanion.insert(
              occurrenceId: occurrenceId,
              templateId: templateId,
              state: 'drafted',
              handledAtUtc: encodeInstant(nowUtc),
            ),
          );
      await db.into(db.drafts).insert(_draftRow(draft));
      return true;
    });
  }

  /// The draft [id], told apart from a missing one and from one this build
  /// cannot read (for example written by a newer format or naming a
  /// retired code). Decoding happens outside the storage queue: an
  /// unreadable draft is never a storage failure and never makes the
  /// dataset unavailable.
  Future<DraftLookup> lookup(String id) async {
    final row = await _repository.exclusiveLocal(
      (db) => (db.select(
        db.drafts,
      )..where((d) => d.id.equals(id))).getSingleOrNull(),
    );
    if (row == null) return const DraftMissing();
    final draft = _tryDecode(row);
    return draft == null ? DraftUnreadable(row.id) : DraftFound(draft);
  }

  /// The draft [id], or null when there is none. Throws [UnreadableDraft]
  /// (non-fatal) when it exists but cannot be read.
  Future<LedgerDraft?> load(String id) async => switch (await lookup(id)) {
    DraftFound(:final draft) => draft,
    DraftMissing() => null,
    DraftUnreadable(:final id) => throw UnreadableDraft(id),
  };

  Future<List<DraftRow>> _rows() => _repository.exclusiveLocal(
    (db) =>
        (db.select(db.drafts)..orderBy([
              (d) => OrderingTerm.asc(d.createdAtUtc),
              (d) => OrderingTerm.asc(d.id),
            ]))
            .get(),
  );

  /// Every readable draft, oldest first. Unreadable drafts are skipped here
  /// and listed by [unreadableIds] so the UI can offer to discard them.
  Future<List<LedgerDraft>> list() async => [
    for (final row in await _rows()) ?_tryDecode(row),
  ];

  /// IDs of drafts this build cannot read, oldest first.
  Future<List<String>> unreadableIds() async => [
    for (final row in await _rows())
      if (_tryDecode(row) == null) row.id,
  ];

  Future<void> delete(String id) => _repository.exclusiveLocal(
    (db) => (db.delete(db.drafts)..where((d) => d.id.equals(id))).go(),
  );

  Future<String?> readSetting(LocalSetting key) =>
      _repository.exclusiveLocal((db) async {
        final row = await (db.select(
          db.settings,
        )..where((s) => s.key.equals(key.name))).getSingleOrNull();
        return row?.value;
      });

  Future<void> writeSetting(LocalSetting key, String value) =>
      _repository.exclusiveLocal(
        (db) => db
            .into(db.settings)
            .insertOnConflictUpdate(
              SettingsCompanion.insert(key: key.name, value: value),
            ),
      );

  static LedgerDraft? _tryDecode(DraftRow row) {
    try {
      return _decode(row);
    } on Object {
      // Any decoding failure means "unreadable draft", nothing more.
      return null;
    }
  }

  static LedgerDraft _decode(DraftRow row) {
    if (!_readableVersions.contains(row.formatVersion)) {
      throw const LedgerDataCorrupt('draftVersion');
    }
    final Object? json;
    try {
      json = jsonDecode(row.body);
    } on FormatException {
      throw const LedgerDataCorrupt('draftBody');
    }
    final body = switch (row.kind) {
      'entry' => _decodeEntryDraft(_map(json), row),
      'command' => CommandDraftBody(decodePayload(_map(json))),
      'form' => _decodeForm(_map(json)),
      _ => throw const LedgerDataCorrupt('draftKind'),
    };
    final draft = LedgerDraft(
      id: row.id,
      commandId: CommandId(row.commandId),
      body: body,
      reviewCodes: [
        if (row.reviewCodes.isNotEmpty)
          for (final c in row.reviewCodes.split(','))
            decodeEnum(ReviewIssueCode.values, c),
      ],
      createdAtUtc: decodeInstant(row.createdAtUtc),
      updatedAtUtc: decodeInstant(row.updatedAtUtc),
    );
    if (body is EntryDraftBody && body.draft.commandId.value != row.commandId) {
      throw const LedgerDataCorrupt('draftCommand');
    }
    return draft;
  }

  // -------------------------------------------------------------------------
  // Category labels

  /// Creates [id] or renames it. The archived flag is kept. Writes through
  /// `exclusive()` because the ledger snapshot carries the category IDs.
  Future<void> saveCategory(String id, String name, DateTime nowUtc) =>
      _repository.exclusive(
        (db) => db.customStatement(
          'INSERT INTO categories (id, name, archived, created_at_utc) '
          'VALUES (?, ?, 0, ?) ON CONFLICT (id) DO UPDATE SET name = '
          'excluded.name',
          [id, name, encodeInstant(nowUtc)],
        ),
      );

  /// Sets the archived flag; false when [id] does not exist. History keeps
  /// referencing the label.
  Future<bool> archiveCategory(String id, {required bool archived}) =>
      _repository.exclusive((db) async {
        final changed =
            await (db.update(db.categories)..where((c) => c.id.equals(id)))
                .write(CategoriesCompanion(archived: Value(archived)));
        return changed == 1;
      });

  /// Every category label, active and archived, by name then ID.
  Future<List<CategoryLabel>> listCategories() async {
    final rows = await _repository.exclusiveLocal(
      (db) =>
          (db.select(db.categories)..orderBy([
                (c) => OrderingTerm.asc(c.name),
                (c) => OrderingTerm.asc(c.id),
              ]))
              .get(),
    );
    return [
      for (final r in rows)
        CategoryLabel(id: r.id, name: r.name, archived: r.archived),
    ];
  }

  // -------------------------------------------------------------------------
  // Templates and occurrences

  /// Creates or edits [template] (keyed by its ID); the archived flag is
  /// kept. Returns false when its account or category does not exist.
  Future<bool> saveTemplate(
    EntryTemplate template,
    DateTime nowUtc,
  ) => _repository.exclusiveLocal((db) async {
    final account = template.accountId;
    if (account != null &&
        await (db.select(
              db.accounts,
            )..where((a) => a.id.equals(account.value))).getSingleOrNull() ==
            null) {
      return false;
    }
    final category = template.categoryId;
    if (category != null &&
        await (db.select(
              db.categories,
            )..where((c) => c.id.equals(category))).getSingleOrNull() ==
            null) {
      return false;
    }
    final r = template.recurrence;
    final amount = template.amount;
    await db.customStatement(
      'INSERT INTO templates (id, name, type, account_id, amount_minor, '
      'amount_currency, category_id, note, recurrence_day, '
      'recurrence_starts_on, recurrence_ends_on, archived, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?) ON CONFLICT (id) DO '
      'UPDATE SET name = excluded.name, type = excluded.type, account_id = '
      'excluded.account_id, amount_minor = excluded.amount_minor, '
      'amount_currency = excluded.amount_currency, category_id = '
      'excluded.category_id, note = excluded.note, recurrence_day = '
      'excluded.recurrence_day, recurrence_starts_on = '
      'excluded.recurrence_starts_on, recurrence_ends_on = '
      'excluded.recurrence_ends_on, updated_at_utc = excluded.updated_at_utc',
      [
        template.id,
        template.name,
        template.type.name,
        account?.value,
        amount?.minorUnits,
        amount == null ? null : encodeCurrency(amount.currency),
        category,
        template.note,
        r?.dayOfMonth,
        r?.startsOn.toIso(),
        r?.endsOn?.toIso(),
        encodeInstant(nowUtc),
      ],
    );
    return true;
  });

  /// Sets the archived flag; false when [id] does not exist.
  Future<bool> archiveTemplate(String id, {required bool archived}) =>
      _repository.exclusiveLocal((db) async {
        final changed =
            await (db.update(db.templates)..where((t) => t.id.equals(id)))
                .write(TemplatesCompanion(archived: Value(archived)));
        return changed == 1;
      });

  /// Every template (active and archived). Rows this build cannot read are
  /// listed by ID instead, never fatal.
  Future<TemplateListing> listTemplates() async {
    final rows = await _repository.exclusiveLocal(
      (db) =>
          (db.select(db.templates)..orderBy([
                (t) => OrderingTerm.asc(t.name),
                (t) => OrderingTerm.asc(t.id),
              ]))
              .get(),
    );
    final templates = <TemplateView>[];
    final unreadable = <String>[];
    for (final row in rows) {
      final decoded = _tryDecodeTemplate(row);
      if (decoded == null) {
        unreadable.add(row.id);
      } else {
        templates.add(TemplateView(decoded, archived: row.archived));
      }
    }
    return TemplateListing(templates, unreadable);
  }

  static EntryTemplate? _tryDecodeTemplate(TemplateRow row) {
    try {
      final hasRecurrence = row.recurrenceDay != null;
      final result = validateTemplate(
        id: row.id,
        name: row.name,
        type: decodeEnum(RoutineEntryType.values, row.type),
        accountId: row.accountId == null ? null : AccountId(row.accountId!),
        amount: decodeOptionalMoney(row.amountMinor, row.amountCurrency),
        categoryId: row.categoryId,
        note: row.note,
        recurrence: hasRecurrence
            ? MonthlyRecurrence(
                dayOfMonth: row.recurrenceDay!,
                startsOn: decodeIsoDate(row.recurrenceStartsOn!),
                endsOn: row.recurrenceEndsOn == null
                    ? null
                    : decodeIsoDate(row.recurrenceEndsOn!),
              )
            : null,
      );
      return result is Valid<EntryTemplate> ? result.value : null;
    } on Object {
      return null;
    }
  }

  /// Records [occurrenceId] (`<templateId>@<YYYY-MM-DD>`) as dismissed so
  /// it is never offered again. A drafted occurrence becomes dismissed.
  /// False when its template does not exist.
  Future<bool> dismissOccurrence(String occurrenceId, DateTime nowUtc) {
    final at = occurrenceId.lastIndexOf('@');
    if (at <= 0 ||
        CalendarDate.tryParseIso(occurrenceId.substring(at + 1)) == null) {
      throw ArgumentError.value(occurrenceId, 'occurrenceId');
    }
    final templateId = occurrenceId.substring(0, at);
    return _repository.exclusiveLocal((db) async {
      if (await (db.select(
            db.templates,
          )..where((t) => t.id.equals(templateId))).getSingleOrNull() ==
          null) {
        return false;
      }
      await db
          .into(db.templateOccurrences)
          .insertOnConflictUpdate(
            TemplateOccurrencesCompanion.insert(
              occurrenceId: occurrenceId,
              templateId: templateId,
              state: 'dismissed',
              handledAtUtc: encodeInstant(nowUtc),
            ),
          );
      return true;
    });
  }

  /// Occurrence IDs already drafted or dismissed (pass to
  /// `dueOccurrences(handled:)`).
  Future<Set<String>> handledOccurrenceIds() => _repository.exclusiveLocal(
    (db) async => {
      for (final o in await db.select(db.templateOccurrences).get())
        o.occurrenceId,
      for (final d in await db.select(db.drafts).get()) ?d.occurrenceId,
    },
  );
}

// ---------------------------------------------------------------------------
// Strict JSON helpers

Map<String, Object?> _map(Object? value) => value is Map<String, Object?>
    ? value
    : throw const LedgerDataCorrupt('json');

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) return value;
  throw const LedgerDataCorrupt('json');
}

T? _opt<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! T) throw const LedgerDataCorrupt('json');
  return value as T;
}

Map<String, Object?> _money(Money m) => {
  'minor': m.minorUnits,
  'currency': encodeCurrency(m.currency),
};

Money _decodeMoney(Object? value) {
  final json = _map(value);
  return decodeMoney(_req<int>(json, 'minor'), _req<String>(json, 'currency'));
}

Map<String, Object?>? _optMoney(Money? m) => m == null ? null : _money(m);

Money? _decodeOptMoney(Object? value) =>
    value == null ? null : _decodeMoney(value);

Map<String, Object?> _date(EffectiveDate d) {
  final c = encodeDate(d);
  return {
    'date': c.effectiveDate,
    'zone': c.timeZoneId,
    'source': c.dateSource,
    'precision': c.timePrecision,
    'time': c.localTimeSeconds,
    'offset': c.utcOffsetMinutes,
    'instant': c.instantUtcMicros,
    'calendar': c.interpretationCalendar,
    'order': c.interpretationOrder,
    'text': c.interpretationText,
  };
}

EffectiveDate _decodeDate(Object? value) {
  final j = _map(value);
  return decodeDate((
    effectiveDate: _req<String>(j, 'date'),
    timeZoneId: _req<String>(j, 'zone'),
    dateSource: _req<String>(j, 'source'),
    timePrecision: _req<String>(j, 'precision'),
    localTimeSeconds: _opt<int>(j, 'time'),
    utcOffsetMinutes: _opt<int>(j, 'offset'),
    instantUtcMicros: _opt<int>(j, 'instant'),
    interpretationCalendar: _opt<String>(j, 'calendar'),
    interpretationOrder: _opt<String>(j, 'order'),
    interpretationText: _opt<String>(j, 'text'),
  ));
}

Map<String, Object?> _coverage(ObservationCoverage c) => {
  'included': [for (final id in c.included) id.value],
  'excluded': [for (final id in c.excluded) id.value],
  'prior': c.priorObservation?.value,
};

ObservationCoverage _decodeCoverage(Object? value) {
  final j = _map(value);
  List<OperationId> ids(String key) => [
    for (final id in _req<List<Object?>>(j, key))
      OperationId(id is String ? id : throw const LedgerDataCorrupt('json')),
  ];
  final prior = _opt<String>(j, 'prior');
  return ObservationCoverage(
    included: ids('included'),
    excluded: ids('excluded'),
    priorObservation: prior == null ? null : OperationId(prior),
  );
}

Map<String, Object?> _endpoint(TransferEndpoint e) => switch (e) {
  TrackedEndpoint(:final accountId) => {'tracked': accountId.value},
  UntrackedEndpoint(:final label) => {'untracked': label},
};

TransferEndpoint _decodeEndpoint(Object? value) {
  final j = _map(value);
  final tracked = _opt<String>(j, 'tracked');
  final untracked = _opt<String>(j, 'untracked');
  if ((tracked == null) == (untracked == null)) {
    throw const LedgerDataCorrupt('endpoint');
  }
  return tracked != null
      ? TrackedEndpoint(AccountId(tracked))
      : UntrackedEndpoint(untracked!);
}

Map<String, Object?>? _rate(RateEvidence? r) => r == null
    ? null
    : {
        'id': r.id,
        'base': encodeCurrency(r.rate.base),
        'quote': encodeCurrency(r.rate.quote),
        'num': r.rate.quotePerBase.numerator.toString(),
        'den': r.rate.quotePerBase.denominator.toString(),
        'asOf': r.asOf.toIso(),
        'origin': r.origin.name,
        'source': r.source,
        'recordedAt': encodeInstant(r.recordedAtUtc),
      };

RateEvidence? _decodeRate(Object? value) {
  if (value == null) return null;
  final j = _map(value);
  final rate = FxRate.of(
    decodeCurrency(_req<String>(j, 'base')),
    decodeCurrency(_req<String>(j, 'quote')),
    decodeRatio(_req<String>(j, 'num'), _req<String>(j, 'den')),
  );
  if (rate is! MoneyOk<FxRate>) throw const LedgerDataCorrupt('rate');
  return RateEvidence(
    id: _req<String>(j, 'id'),
    rate: rate.value,
    asOf: decodeIsoDate(_req<String>(j, 'asOf')),
    origin: decodeEnum(RateOrigin.values, _req<String>(j, 'origin')),
    source: _req<String>(j, 'source'),
    recordedAtUtc: decodeInstant(_req<int>(j, 'recordedAt')),
  );
}

OperationId? _optId(Map<String, Object?> j, String key) {
  final value = _opt<String>(j, key);
  return value == null ? null : OperationId(value);
}

AccountId? _optAccount(Map<String, Object?> j, String key) {
  final value = _opt<String>(j, key);
  return value == null ? null : AccountId(value);
}

// ---------------------------------------------------------------------------
// Payload codec (domain payloads only)

/// Encodes a domain command payload for draft storage.
Map<String, Object?> encodePayload(CommandPayload payload) => switch (payload) {
  EntryPayload p => {
    'type': 'entry',
    'entryType': p.type.name,
    'account': p.accountId.value,
    'amount': _money(p.amount),
    'date': _date(p.effectiveDate),
    'source': p.source.name,
    'category': p.categoryId,
    'note': p.note,
    'linked': p.linkedOperationId?.value,
    'offsets': p.offsetsEntryType?.name,
  },
  TransferPayload p => {
    'type': 'transfer',
    'from': _endpoint(p.source),
    'to': _endpoint(p.destination),
    'amount': _money(p.sourceAmount),
    'toAmount': _optMoney(p.destinationAmount),
    'date': _date(p.effectiveDate),
    'fee': _optMoney(p.fee),
    'feeAccount': p.feeAccountId?.value,
    'feeCategory': p.feeCategoryId,
    'rate': _rate(p.suppliedRate),
    'note': p.note,
    'rebase': [for (final a in p.confirmRebaseAccounts) a.value]..sort(),
    if (p.entrySource != EntrySource.manual) 'source': p.entrySource.name,
  },
  TransferReversalPayload p => {
    'type': 'transferReversal',
    'original': p.originalOperationId.value,
    'amount': _money(p.amount),
    'returned': _optMoney(p.returnedAmount),
    'date': _date(p.effectiveDate),
    'note': p.note,
  },
  ResolveTransferPayload p => {
    'type': 'resolveTransfer',
    'operation': p.operationId.value,
    'base': p.baseRevision,
    'account': p.accountId.value,
    'reason': p.reason,
    'counterpart': _optMoney(p.counterpartAmount),
    'rebase': p.confirmRebase,
  },
  ObservationPayload p => {
    'type': 'observation',
    'account': p.accountId.value,
    'target': _money(p.target),
    'kind': p.observationKind.name,
    'date': _date(p.effectiveDate),
    'coverage': _coverage(p.coverage),
    'reason': p.reason,
    'note': p.note,
  },
  OpeningPayload p => {
    'type': 'opening',
    'account': p.accountId.value,
    'amount': _money(p.amount),
    'date': _date(p.effectiveDate),
    'coverage': _coverage(p.coverage),
    'note': p.note,
  },
  SalePayload p => {
    'type': 'sale',
    'saleKind': p.saleKind.name,
    'investment': p.investmentAccountId.value,
    'cash': p.cashAccountId.value,
    'preSale': _money(p.recordedPreSaleBalance),
    'removed': _optMoney(p.removedValue),
    'gross': _optMoney(p.grossProceeds),
    'net': _optMoney(p.netProceeds),
    'fee': _optMoney(p.fee),
    'feeConfirmed': p.feeConfirmed,
    'cashProceeds': _optMoney(p.cashProceeds),
    'date': _date(p.effectiveDate),
    'coverage': _coverage(p.coverage),
    'feeCategory': p.feeCategoryId,
    'note': p.note,
  },
  ReviseOperationPayload p => {
    'type': 'revise',
    'operation': p.operationId.value,
    'base': p.baseRevision,
    'reason': p.reason,
    'replacement': encodePayload(p.replacement),
  },
  VoidOperationPayload p => {
    'type': 'void',
    'operation': p.operationId.value,
    'base': p.baseRevision,
    'reason': p.reason,
  },
  _ => throw ArgumentError.value(payload.kind, 'payload', 'not draftable'),
};

/// Decodes a payload written by [encodePayload]. The result has the same
/// canonical digest, so a retried draft matches its receipt.
CommandPayload decodePayload(Map<String, Object?> j) {
  switch (_req<String>(j, 'type')) {
    case 'entry':
      return EntryPayload(
        type: decodeEnum(RoutineEntryType.values, _req<String>(j, 'entryType')),
        accountId: AccountId(_req<String>(j, 'account')),
        amount: _decodeMoney(j['amount']),
        effectiveDate: _decodeDate(j['date']),
        source: decodeEnum(EntrySource.values, _req<String>(j, 'source')),
        categoryId: _opt<String>(j, 'category'),
        note: _opt<String>(j, 'note'),
        linkedOperationId: _optId(j, 'linked'),
        offsetsEntryType: decodeOptionalEnum(
          EntryType.values,
          _opt<String>(j, 'offsets'),
        ),
      );
    case 'transfer':
      return TransferPayload(
        source: _decodeEndpoint(j['from']),
        destination: _decodeEndpoint(j['to']),
        sourceAmount: _decodeMoney(j['amount']),
        destinationAmount: _decodeOptMoney(j['toAmount']),
        effectiveDate: _decodeDate(j['date']),
        fee: _decodeOptMoney(j['fee']),
        feeAccountId: _optAccount(j, 'feeAccount'),
        feeCategoryId: _opt<String>(j, 'feeCategory'),
        suppliedRate: _decodeRate(j['rate']),
        note: _opt<String>(j, 'note'),
        confirmRebaseAccounts: {
          for (final id in _req<List<Object?>>(j, 'rebase'))
            AccountId(
              id is String ? id : throw const LedgerDataCorrupt('json'),
            ),
        },
        entrySource:
            decodeOptionalEnum(EntrySource.values, _opt<String>(j, 'source')) ??
            EntrySource.manual,
      );
    case 'transferReversal':
      return TransferReversalPayload(
        originalOperationId: OperationId(_req<String>(j, 'original')),
        amount: _decodeMoney(j['amount']),
        returnedAmount: _decodeOptMoney(j['returned']),
        effectiveDate: _decodeDate(j['date']),
        note: _opt<String>(j, 'note'),
      );
    case 'resolveTransfer':
      return ResolveTransferPayload(
        operationId: OperationId(_req<String>(j, 'operation')),
        baseRevision: _req<int>(j, 'base'),
        accountId: AccountId(_req<String>(j, 'account')),
        reason: _req<String>(j, 'reason'),
        counterpartAmount: _decodeOptMoney(j['counterpart']),
        confirmRebase: _req<bool>(j, 'rebase'),
      );
    case 'observation':
      return ObservationPayload(
        accountId: AccountId(_req<String>(j, 'account')),
        target: _decodeMoney(j['target']),
        kind: decodeEnum(ObservationKind.values, _req<String>(j, 'kind')),
        effectiveDate: _decodeDate(j['date']),
        coverage: _decodeCoverage(j['coverage']),
        reason: _opt<String>(j, 'reason'),
        note: _opt<String>(j, 'note'),
      );
    case 'opening':
      return OpeningPayload(
        accountId: AccountId(_req<String>(j, 'account')),
        amount: _decodeMoney(j['amount']),
        effectiveDate: _decodeDate(j['date']),
        coverage: _decodeCoverage(j['coverage']),
        note: _opt<String>(j, 'note'),
      );
    case 'sale':
      return SalePayload(
        saleKind: decodeEnum(SaleKind.values, _req<String>(j, 'saleKind')),
        investmentAccountId: AccountId(_req<String>(j, 'investment')),
        cashAccountId: AccountId(_req<String>(j, 'cash')),
        recordedPreSaleBalance: _decodeMoney(j['preSale']),
        removedValue: _decodeOptMoney(j['removed']),
        grossProceeds: _decodeOptMoney(j['gross']),
        netProceeds: _decodeOptMoney(j['net']),
        fee: _decodeOptMoney(j['fee']),
        feeConfirmed: _req<bool>(j, 'feeConfirmed'),
        cashProceeds: _decodeOptMoney(j['cashProceeds']),
        effectiveDate: _decodeDate(j['date']),
        coverage: _decodeCoverage(j['coverage']),
        feeCategoryId: _opt<String>(j, 'feeCategory'),
        note: _opt<String>(j, 'note'),
      );
    case 'revise':
      return ReviseOperationPayload(
        operationId: OperationId(_req<String>(j, 'operation')),
        baseRevision: _req<int>(j, 'base'),
        reason: _req<String>(j, 'reason'),
        replacement: decodePayload(_map(j['replacement'])),
      );
    case 'void':
      return VoidOperationPayload(
        operationId: OperationId(_req<String>(j, 'operation')),
        baseRevision: _req<int>(j, 'base'),
        reason: _req<String>(j, 'reason'),
      );
    default:
      throw const LedgerDataCorrupt('payloadType');
  }
}

FormDraftBody _decodeForm(Map<String, Object?> j) {
  final fields = <String, String>{};
  for (final e in _map(j['fields']).entries) {
    final value = e.value;
    if (value is! String) throw const LedgerDataCorrupt('json');
    fields[e.key] = value;
  }
  try {
    return FormDraftBody(
      editor: decodeEnum(FormEditorKind.values, _req<String>(j, 'editor')),
      fields: fields,
      version: _req<int>(j, 'version'),
    );
  } on ArgumentError {
    throw const LedgerDataCorrupt('draftForm');
  }
}

Map<String, Object?> _candidate(DateCandidate c) => {
  'date': c.date.toIso(),
  'calendar': c.interpretation.calendar.name,
  'order': c.interpretation.order.name,
  'text': c.interpretation.originalText,
};

DateCandidate _decodeCandidate(Object? value) {
  final j = _map(value);
  return DateCandidate(
    date: decodeIsoDate(_req<String>(j, 'date')),
    interpretation: DateInterpretation(
      calendar: decodeEnum(DateCalendar.values, _req<String>(j, 'calendar')),
      order: decodeEnum(DateFieldOrder.values, _req<String>(j, 'order')),
      originalText: _req<String>(j, 'text'),
    ),
  );
}

Map<String, Object?> _encodeEntryDraft(EntryDraftBody body) {
  final d = body.draft;
  return {
    'effectiveDate': _date(d.effectiveDate),
    'pendingCandidates': [
      for (final c in body.pendingCandidates) _candidate(c),
    ],
    'pendingSuggested': body.pendingSuggested == null
        ? null
        : _candidate(body.pendingSuggested!),
    'commandId': d.commandId.value,
    'entryType': d.type.name,
    'account': d.accountId?.value,
    'amount': _optMoney(d.amount),
    'date': d.date.toIso(),
    'zone': d.timeZoneId,
    'dateSource': d.dateSource.name,
    'source': d.source.name,
    'category': d.categoryId,
    'note': d.note,
    'template': d.templateId,
    'occurrence': d.occurrenceId,
    'pendingDateText': body.pendingDateText,
  };
}

EntryDraftBody _decodeEntryDraft(Map<String, Object?> j, DraftRow row) {
  final restored = EntryDraft.restore(
    id: row.id,
    commandId: CommandId(_req<String>(j, 'commandId')),
    type: decodeEnum(RoutineEntryType.values, _req<String>(j, 'entryType')),
    accountId: _optAccount(j, 'account'),
    amount: _decodeOptMoney(j['amount']),
    date: decodeIsoDate(_req<String>(j, 'date')),
    timeZoneId: _req<String>(j, 'zone'),
    dateSource: decodeEnum(
      DateEvidenceSource.values,
      _req<String>(j, 'dateSource'),
    ),
    source: decodeEnum(EntrySource.values, _req<String>(j, 'source')),
    categoryId: _opt<String>(j, 'category'),
    note: _opt<String>(j, 'note'),
    templateId: _opt<String>(j, 'template'),
    occurrenceId: _opt<String>(j, 'occurrence'),
  );
  // Version 2 stores the full date evidence; it must agree with the
  // summary fields (version 1 has only those).
  final full = j['effectiveDate'] == null
      ? null
      : _decodeDate(j['effectiveDate']);
  if (full != null &&
      (full.date != restored.date ||
          full.timeZoneId != restored.timeZoneId ||
          full.source != restored.dateSource)) {
    throw const LedgerDataCorrupt('draftDate');
  }
  final draft = full == null ? restored : restored.withEffectiveDate(full);
  if (draft.templateId != row.templateId ||
      draft.occurrenceId != row.occurrenceId) {
    throw const LedgerDataCorrupt('draftTemplate');
  }
  final candidates = _opt<List<Object?>>(j, 'pendingCandidates') ?? const [];
  return EntryDraftBody(
    draft,
    pendingDateText: _opt<String>(j, 'pendingDateText'),
    pendingCandidates: [for (final c in candidates) _decodeCandidate(c)],
    pendingSuggested: j['pendingSuggested'] == null
        ? null
        : _decodeCandidate(j['pendingSuggested']),
  );
}
