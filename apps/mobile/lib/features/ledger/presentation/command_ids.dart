import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../../../core/time/effective_date.dart';
import '../data/draft_repository.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';

/// One stable command ID per distinct payload: a retry of the same
/// submission (double tap, storage hiccup, crash) reuses its ID, while a
/// changed payload is a new command.
final class StableCommandIds {
  StableCommandIds(this._newId);

  final String Function() _newId;
  final Map<String, (String, CommandId)> _byStep = {};

  CommandId forPayload(String step, CommandPayload payload) {
    final digest = canonicalEncode([payload.kind, payload]);
    final known = _byStep[step];
    if (known != null && known.$1 == digest) return known.$2;
    final id = CommandId(_newId());
    _byStep[step] = (digest, id);
    return id;
  }

  /// Restores [id] as the ID of [payload] at [step] (a resumed draft keeps
  /// the command ID it was saved with).
  void seed(String step, CommandPayload payload, CommandId id) {
    _byStep[step] = (canonicalEncode([payload.kind, payload]), id);
  }
}

/// A complete command kept as an encrypted draft while it is reviewed:
/// every submission first saves the payload under the draft's stable
/// command ID, then submits that draft against the revision the user saw.
/// A rejection (for example coverage or a removed value still to confirm)
/// leaves the draft in place to resume later; a commit removes it.
final class DraftedCommand {
  DraftedCommand({
    required this._service,
    required this._clock,
    LedgerDraft? resumed,
  }) : draftId = resumed?.id ?? _service.newId(),
       commandId = resumed?.commandId ?? CommandId(_service.newId()),
       _createdAtUtc = resumed?.createdAtUtc ?? _clock.nowUtc(),
       _stored = resumed != null;

  final LedgerService _service;
  final Clock _clock;
  final String draftId;
  final CommandId commandId;
  final DateTime _createdAtUtc;
  bool _stored;

  /// The draft's ID while it is kept in storage (resumed or saved here and
  /// not yet committed), else null.
  String? get storedDraftId => _stored ? draftId : null;

  /// Keeps [payload] as the draft without submitting it.
  Future<DraftSaveResult> save(CommandPayload payload) async {
    final saved = await _service.saveDraft(
      LedgerDraft(
        id: draftId,
        commandId: commandId,
        body: CommandDraftBody(payload),
        createdAtUtc: _createdAtUtc,
        updatedAtUtc: _clock.nowUtc(),
      ),
    );
    if (saved != DraftSaveResult.storageUnavailable) _stored = true;
    return saved;
  }

  Future<CommandResult> submit(
    CommandPayload payload, {
    required LedgerRevision expectedRevision,
  }) async {
    if (await save(payload) == DraftSaveResult.storageUnavailable) {
      return const StorageUnavailable();
    }
    final result = await _service.submitDraft(
      draftId,
      expectedRevision: expectedRevision,
    );
    // A commit removes the draft.
    if (result is Committed || result is AlreadyCommitted) _stored = false;
    return result;
  }

  /// Keeps the half-filled form as this draft (never submitted); a later
  /// submission replaces it with the typed command under the same IDs.
  Future<DraftSaveResult> saveForm(
    FormEditorKind editor,
    Map<String, String> fields,
  ) async {
    final kept = formDraftFields(fields);
    // Fields are bounded by PrivateTextField, so this only guards misuse:
    // nothing is cut; the previous draft stays.
    if (kept == null) return DraftSaveResult.saved;
    final saved = await _service.saveDraft(
      LedgerDraft(
        id: draftId,
        commandId: commandId,
        body: FormDraftBody(editor: editor, fields: kept),
        createdAtUtc: _createdAtUtc,
        updatedAtUtc: _clock.nowUtc(),
      ),
    );
    if (saved != DraftSaveResult.storageUnavailable) _stored = true;
    return saved;
  }

  /// The command as it would be submitted, for a preview.
  LedgerCommand command(
    CommandPayload payload, {
    required LedgerRevision expectedRevision,
  }) => LedgerCommand(
    id: commandId,
    expectedRevision: expectedRevision,
    payload: payload,
  );
}

/// An editor's half-filled form kept as an encrypted [FormDraftBody] while
/// the dataset closes (backgrounding) or the app is stopped (ACC-10). It
/// is the user's text, never a command.
final class KeptForm {
  KeptForm(this._service, this._clock, this.editor, {LedgerDraft? resumed})
    : _id = resumed?.id,
      _commandId = resumed?.commandId,
      _createdAtUtc = resumed?.createdAtUtc;

  final LedgerService _service;
  final Clock _clock;
  final FormEditorKind editor;
  String? _id;
  CommandId? _commandId;
  DateTime? _createdAtUtc;

  /// The kept draft, or null while nothing is stored.
  String? get draftId => _id;
  DateTime? get createdAtUtc => _createdAtUtc;

  /// The command ID the form's typed command is submitted under once a
  /// draft is kept.
  CommandId? get commandId => _id == null ? null : _commandId;

  /// Saves [fields] (skipped when every value is empty). [commandId] is
  /// the ID of an earlier attempt whose outcome is unknown: the kept form
  /// is later submitted under it, so a landed attempt is never repeated.
  Future<void> keep(Map<String, String> fields, {CommandId? commandId}) async {
    // Fields are bounded by PrivateTextField, so this only guards misuse:
    // nothing is cut; the previous draft stays.
    final filled = formDraftFields(fields);
    if (filled == null) return;
    if (filled.isEmpty && _id == null) return;
    final now = _clock.nowUtc();
    final id = _id ?? _service.newId();
    final saved = await _service.saveDraft(
      LedgerDraft(
        id: id,
        commandId: _commandId ??= commandId ?? CommandId(_service.newId()),
        body: FormDraftBody(editor: editor, fields: filled),
        createdAtUtc: _createdAtUtc ?? now,
        updatedAtUtc: now,
      ),
    );
    if (saved != DraftSaveResult.storageUnavailable) {
      _id = id;
      _createdAtUtc ??= now;
    }
  }

  /// Forgets the kept draft after its command committed (the commit
  /// already removed it) or deletes it when the form was abandoned.
  Future<void> discard({bool alreadyRemoved = false}) async {
    final id = _id;
    _id = null;
    if (id != null && !alreadyRemoved) await _service.discardDraft(id);
  }
}

/// Form field text for a date (`YYYY-MM-DD`).
String dateField(CalendarDate date) => date.toIso();

/// The non-empty [fields] when they fit [FormDraftBody]'s limits, else
/// null (never truncated).
Map<String, String>? formDraftFields(Map<String, String> fields) {
  final filled = {
    for (final e in fields.entries)
      if (e.value.isNotEmpty) e.key: e.value,
  };
  var total = 0;
  for (final e in filled.entries) {
    if (e.value.length > FormDraftBody.maxValueLength) return null;
    total += e.key.length + e.value.length;
  }
  if (filled.length > FormDraftBody.maxFields ||
      total > FormDraftBody.maxTotalLength) {
    return null;
  }
  return filled;
}
