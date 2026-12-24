/// Moving money between the user's own accounts (for example a monthly DCA
/// purchase). Both sides are recorded together; the principal is neither
/// income nor spending, and a fee is a separately labelled expense. Unlike
/// currencies keep both amounts and their exact implied rate; a manual rate
/// is kept only as dated evidence. One side may be an owned account that is
/// not tracked yet, which leaves the transfer incomplete for review. Every
/// transfer is previewed before it is confirmed.
library;

import 'package:flutter/material.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate_evidence.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../../platform/privacy_cover.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../data/draft_repository.dart';
import '../domain/accounts.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/revisions.dart';
import '../domain/transfers.dart';
import 'command_ids.dart';
import 'issue_text.dart';
import 'ledger_format.dart';
import 'open_editors.dart';
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class TransferKeys {
  static const sourceUntracked = ValueKey<String>('transfer-source-untracked');
  static const destinationUntracked = ValueKey<String>(
    'transfer-destination-untracked',
  );
  static const untrackedLabel = ValueKey<String>('transfer-untracked-label');
  static const sourceAmount = ValueKey<String>('transfer-source-amount');
  static const destinationAmount = ValueKey<String>(
    'transfer-destination-amount',
  );
  static const fee = ValueKey<String>('transfer-fee');
  static const rate = ValueKey<String>('transfer-rate');
  static const rateSource = ValueKey<String>('transfer-rate-source');
  static const note = ValueKey<String>('transfer-note');
  static const preview = ValueKey<String>('transfer-preview');
  static const confirm = ValueKey<String>('transfer-confirm');
  static const previewCard = ValueKey<String>('transfer-preview-card');

  static ValueKey<String> source(AccountId id) =>
      ValueKey<String>('transfer-source-${id.value}');
  static ValueKey<String> destination(AccountId id) =>
      ValueKey<String>('transfer-destination-${id.value}');
  static ValueKey<String> feeAccount(AccountId id) =>
      ValueKey<String>('transfer-fee-account-${id.value}');
}

/// The "owned account not tracked here" choice for one side (never a
/// valid account ID).
const untrackedSide = '';

class TransferViewModel extends ChangeNotifier {
  TransferViewModel({
    required this._service,
    required this._clock,
    this.draftId,
  }) : _ids = StableCommandIds(_service.newId),
       date = _clock.today();

  final LedgerService _service;
  final Clock _clock;
  final StableCommandIds _ids;

  /// The draft this form was resumed from, if any.
  final String? draftId;

  /// The encrypted draft that keeps this form across backgrounding and
  /// relaunch: the resumed one, or one saved by [flush].
  late KeptForm _kept = KeptForm(_service, _clock, FormEditorKind.transfer);

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  LedgerView? _view;
  bool loading = true;
  bool unavailable = false;
  bool busy = false;
  bool done = false;
  bool _disposed = false;
  FormFeedback feedback = const FormFeedback();

  /// An account ID value, or [untrackedSide].
  String? source;
  String? destination;
  String untrackedLabel = '';
  String sourceAmountText = '';
  String destinationAmountText = '';
  String feeText = '';
  AccountId? feeAccount;
  String rateText = '';
  String rateSource = '';
  CalendarDate date;
  String note = '';

  /// The preview of the current form, cleared by any edit.
  CorrectionPreview? preview;
  LedgerCommand? _previewed;

  List<Account> get accounts => [
    for (final a in _view?.routineAccounts ?? const <AccountView>[]) a.account,
  ]..sort((a, b) => a.name.compareTo(b.name));

  Account? _account(String? side) => side == null || side == untrackedSide
      ? null
      : _view?.account(AccountId(side))?.account;

  Account? get sourceAccount => _account(source);
  Account? get destinationAccount => _account(destination);

  bool get hasUntracked =>
      source == untrackedSide || destination == untrackedSide;

  /// Both sides tracked in different currencies: both amounts are needed.
  bool get crossCurrency {
    final s = sourceAccount;
    final d = destinationAccount;
    return s != null && d != null && s.currency != d.currency;
  }

  /// The currency of the amount typed for the source side.
  Currency? get sourceCurrency =>
      sourceAccount?.currency ?? destinationAccount?.currency;

  Map<String, String> get names => {
    for (final a in _view?.accounts ?? const <AccountView>[])
      a.account.id.value: a.account.name,
  };

  /// The exact rate the two typed amounts imply (source per destination).
  FxRate? get impliedRate {
    final s = sourceAccount;
    final d = destinationAccount;
    if (!crossCurrency || s == null || d == null) return null;
    final a = Money.parseMagnitude(sourceAmountText, s.currency);
    final b = Money.parseMagnitude(destinationAmountText, d.currency);
    if (a is! MoneyOk<Money> || b is! MoneyOk<Money>) return null;
    final rate = FxRate.implied(baseAmount: b.value, quoteAmount: a.value);
    return rate is MoneyOk<FxRate> ? rate.value : null;
  }

  Future<void> load() async {
    try {
      if (draftId case final id?) await _restore(id);
      _view = await _service.readLedgerView(asOf: today);
      unavailable = false;
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Refills the form from a kept transfer draft: half-filled form text,
  /// or a complete transfer kept for retry (same command ID).
  Future<void> _restore(String id) async {
    if (await _service.lookupDraft(id) case DraftFound(:final draft)) {
      switch (draft.body) {
        case FormDraftBody(editor: FormEditorKind.transfer, :final fields):
          source = fields['source'];
          destination = fields['destination'];
          untrackedLabel = fields['untrackedLabel'] ?? '';
          sourceAmountText = fields['sourceAmount'] ?? '';
          destinationAmountText = fields['destinationAmount'] ?? '';
          feeText = fields['fee'] ?? '';
          feeAccount = switch (fields['feeAccount']) {
            final v? => AccountId(v),
            null => null,
          };
          rateText = fields['rate'] ?? '';
          rateSource = fields['rateSource'] ?? '';
          date = CalendarDate.tryParseIso(fields['date'] ?? '') ?? date;
          note = fields['note'] ?? '';
          _kept = KeptForm(
            _service,
            _clock,
            FormEditorKind.transfer,
            resumed: draft,
          );
        case CommandDraftBody(payload: final TransferPayload p):
          String side(TransferEndpoint e) => switch (e) {
            TrackedEndpoint(:final accountId) => accountId.value,
            UntrackedEndpoint(:final label) => () {
              untrackedLabel = label;
              return untrackedSide;
            }(),
          };
          source = side(p.source);
          destination = side(p.destination);
          sourceAmountText = p.sourceAmount.toDecimalString();
          destinationAmountText = p.destinationAmount?.toDecimalString() ?? '';
          feeText = p.fee?.toDecimalString() ?? '';
          feeAccount = p.feeAccountId;
          if (p.suppliedRate case final r?) {
            rateText = plainDecimal(r.rate.quotePerBase) ?? '';
            rateSource = r.source;
          }
          date = p.effectiveDate.date;
          note = p.note ?? '';
          _kept = KeptForm(
            _service,
            _clock,
            FormEditorKind.transfer,
            resumed: draft,
          );
          _ids.seed('transfer', _idPayload(p), draft.commandId);
        case _:
          break;
      }
    }
  }

  /// The payload the command ID is derived from (without rate evidence,
  /// whose ID derives from the command ID).
  static TransferPayload _idPayload(TransferPayload p) => TransferPayload(
    source: p.source,
    destination: p.destination,
    sourceAmount: p.sourceAmount,
    destinationAmount: p.destinationAmount,
    effectiveDate: p.effectiveDate,
    fee: p.fee,
    feeAccountId: p.feeAccountId,
    note: p.note,
  );

  /// The form's raw text, for a kept draft.
  Map<String, String> get _fields => {
    'source': ?source,
    'destination': ?destination,
    'untrackedLabel': untrackedLabel,
    'sourceAmount': sourceAmountText,
    'destinationAmount': destinationAmountText,
    'fee': feeText,
    'feeAccount': ?feeAccount?.value,
    'rate': rateText,
    'rateSource': rateSource,
    'date': dateField(date),
    'note': note,
  };

  bool get _touched =>
      source != null ||
      destination != null ||
      [
        untrackedLabel,
        sourceAmountText,
        destinationAmountText,
        feeText,
        rateText,
        rateSource,
        note,
      ].any((v) => v.isNotEmpty);

  /// Before the dataset closes for the background: keeps the form, even
  /// half-filled, as an encrypted draft (never submitted).
  Future<void> flush() async {
    if (loading || done || busy || _view == null) return;
    if (!_touched && _kept.draftId == null) return;
    await _kept.keep(_fields, commandId: _lastAttempt?.id);
  }

  /// The draft to reopen after the dataset reopens, if one is kept.
  String? get reopenDraftId => done ? null : _kept.draftId ?? draftId;

  void update(VoidCallback change) {
    change();
    // A fee is only ever paid from one of the transfer's tracked sides.
    final fee = feeAccount;
    if (fee != null &&
        fee != sourceAccount?.id &&
        fee != destinationAccount?.id) {
      feeAccount = null;
    }
    preview = null;
    _previewed = null;
    feedback = const FormFeedback();
    _notify();
  }

  /// Builds the command, or explains the missing fields.
  LedgerCommand? _command() {
    final view = _view;
    if (view == null) return null;
    final errors = <String, FieldErrorCode>{};
    TransferEndpoint? endpoint(String field, String? side) {
      if (side == null) {
        errors[field] = FieldErrorCode.required;
        return null;
      }
      if (side != untrackedSide) return TrackedEndpoint(AccountId(side));
      final label = untrackedLabel.trim();
      if (label.isEmpty) {
        errors['untrackedLabel'] = FieldErrorCode.required;
        return null;
      }
      return UntrackedEndpoint(label);
    }

    final from = endpoint('source', source);
    final to = endpoint('destination', destination);
    Money? parse(String field, String text, Currency? currency) {
      if (currency == null) return null;
      if (text.trim().isEmpty) {
        errors[field] = FieldErrorCode.required;
        return null;
      }
      switch (Money.parseMagnitude(text, currency)) {
        case MoneyOk(:final value):
          return value;
        case MoneyFailure(:final code):
          errors[field] = fieldErrorFromMoney(code);
          return null;
      }
    }

    final sourceAmount = parse(
      'sourceAmount',
      sourceAmountText,
      sourceCurrency,
    );
    final destinationAmount = crossCurrency
        ? parse(
            'destinationAmount',
            destinationAmountText,
            destinationAccount!.currency,
          )
        : null;
    Money? fee;
    final payer = feeAccount ?? sourceAccount?.id ?? destinationAccount?.id;
    if (feeText.trim().isNotEmpty) {
      fee = parse(
        'fee',
        feeText,
        payer == null ? null : view.account(payer)?.account.currency,
      );
    }
    FxRate? suppliedRate;
    if (crossCurrency && rateText.trim().isNotEmpty) {
      final parsed = Ratio.parseDecimal(rateText.trim());
      final rate = parsed is MoneyOk<Ratio>
          ? FxRate.of(
              destinationAccount!.currency,
              sourceAccount!.currency,
              parsed.value,
            )
          : null;
      if (rate is! MoneyOk<FxRate>) {
        errors['suppliedRate'] = FieldErrorCode.invalidFormat;
      } else if (rateSource.trim().isEmpty) {
        errors['rateSource'] = FieldErrorCode.required;
      } else {
        suppliedRate = rate.value;
      }
    }
    if (errors.isNotEmpty ||
        from == null ||
        to == null ||
        sourceAmount == null) {
      feedback = FormFeedback(fields: errors);
      return null;
    }
    final effectiveDate = EffectiveDate.dateOnly(
      date: date,
      timeZoneId: _clock.timeZoneId,
      source: DateEvidenceSource.userEntered,
    );
    final feePayer = fee == null ? null : payer;
    final trimmedNote = note.trim().isEmpty ? null : note.trim();
    // One command ID per transfer; the supplied rate's evidence ID derives
    // from it, so a retry (even after a relaunch) has the same payload.
    // A kept draft's command ID, else one per distinct payload.
    final id =
        _kept.commandId ??
        _ids.forPayload(
          'transfer',
          _idPayload(
            TransferPayload(
              source: from,
              destination: to,
              sourceAmount: sourceAmount,
              destinationAmount: destinationAmount,
              effectiveDate: effectiveDate,
              fee: fee,
              feeAccountId: feePayer,
              note: trimmedNote,
            ),
          ),
        );
    return LedgerCommand(
      id: id,
      expectedRevision: view.revision,
      payload: TransferPayload(
        source: from,
        destination: to,
        sourceAmount: sourceAmount,
        destinationAmount: destinationAmount,
        effectiveDate: effectiveDate,
        fee: fee,
        feeAccountId: feePayer,
        note: trimmedNote,
        suppliedRate: suppliedRate == null
            ? null
            : RateEvidence(
                id: '${id.value}fx',
                rate: suppliedRate,
                asOf: date,
                origin: RateOrigin.userSupplied,
                source: rateSource.trim(),
                recordedAtUtc: _clock.nowUtc(),
              ),
      ),
    );
  }

  /// Shows what the transfer would change. Writes nothing.
  Future<void> runPreview() async {
    if (busy) return;
    final command = _command();
    if (command == null) {
      _notify();
      return;
    }
    busy = true;
    _notify();
    try {
      preview = await _service.previewSubmission(command);
      _previewed = command;
      final plan = preview!.plan;
      feedback = plan is PlanRejected
          ? FormFeedback.fromResult(plan.result)
          : const FormFeedback();
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Confirms the previewed transfer. A newer ledger re-runs the preview.
  Future<bool> confirm() async {
    final command = _previewed;
    if (command == null || busy || done) return done;
    busy = true;
    _notify();
    try {
      final result = await _submit(command);
      switch (result) {
        case Committed() || AlreadyCommitted():
          done = true;
          return true;
        case Conflict(reason: ConflictReason.staleRevision):
          _view = await _service.readLedgerView(asOf: today);
          _previewed = null;
          busy = false;
          await runPreview();
          feedback = FormFeedback.fromResult(result);
          return false;
        default:
          feedback = FormFeedback.fromResult(result);
          return false;
      }
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// The last submitted command (its outcome may be unknown after a
  /// storage failure).
  LedgerCommand? _lastAttempt;

  @visibleForTesting
  LedgerCommand? get lastAttempt => _lastAttempt;

  /// A kept draft is submitted as that draft, so the commit removes it.
  Future<CommandResult> _submit(LedgerCommand command) async {
    _lastAttempt = command;
    final id = _kept.draftId;
    if (id == null) return _service.submit(command);
    final now = _clock.nowUtc();
    final saved = await _service.saveDraft(
      LedgerDraft(
        id: id,
        commandId: command.id,
        body: CommandDraftBody(command.payload),
        createdAtUtc: _kept.createdAtUtc ?? now,
        updatedAtUtc: now,
      ),
    );
    if (saved == DraftSaveResult.storageUnavailable) {
      return const StorageUnavailable();
    }
    return _service.submitDraft(id, expectedRevision: command.expectedRevision);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class TransferScreen extends StatefulWidget {
  const TransferScreen({
    super.key,
    required this.service,
    required this.clock,
    this.draftId,
    this.editors,
    this.editorRoute,
  });

  final LedgerService service;
  final Clock clock;

  /// A kept transfer draft to resume.
  final String? draftId;

  /// Where the app saves and reopens this editor around backgrounding.
  final OpenEditors? editors;

  /// The route that reopens this editor on a draft ID.
  final String? editorRoute;

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  late final TransferViewModel _vm = TransferViewModel(
    service: widget.service,
    clock: widget.clock,
    draftId: widget.draftId,
  )..load();
  void Function()? _unregister;

  @override
  void initState() {
    super.initState();
    final route = widget.editorRoute;
    if (route != null) {
      _unregister = widget.editors?.register(
        route: route,
        flush: _vm.flush,
        draftId: () => _vm.reopenDraftId,
      );
    }
  }

  @override
  void dispose() {
    _unregister?.call();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    // Never submit while content is concealed (backgrounding).
    if (!PrivacyCover.allowsSubmission(context)) return;
    if (await _vm.confirm() && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.transferTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: _body(context, l10n),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _error(AppLocalizations l10n, String field) =>
      switch (_vm.feedback.fields[field]) {
        final code? => fieldErrorText(l10n, code),
        null => null,
      };

  Widget _side(
    AppLocalizations l10n, {
    required String heading,
    required String field,
    required String? value,
    required ValueChanged<String?> onChanged,
    required Key untrackedKey,
    required Key Function(AccountId) keyFor,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeading(heading),
      if (_error(l10n, field) case final e?) ErrorLine(e),
      RadioGroup<String>(
        groupValue: value,
        onChanged: onChanged,
        child: Column(
          children: [
            for (final a in _vm.accounts)
              RadioListTile<String>(
                key: keyFor(a.id),
                value: a.id.value,
                contentPadding: EdgeInsets.zero,
                title: Text(a.name),
                subtitle: Text(a.currency.code),
              ),
            RadioListTile<String>(
              key: untrackedKey,
              value: untrackedSide,
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.transferUntrackedSide),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    if (vm.loading) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    final implied = vm.impliedRate;
    final preview = vm.preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.transferExplanation),
        const SizedBox(height: 12),
        FeedbackList(
          vm.feedback.generalMessages(
            l10n,
            shownFields: const {
              'source',
              'destination',
              'untrackedLabel',
              'sourceAmount',
              'destinationAmount',
              'fee',
              'suppliedRate',
              'rateSource',
            },
            subjectNames: vm.names,
          ),
        ),
        _side(
          l10n,
          heading: l10n.transferFromLabel,
          field: 'source',
          value: vm.source,
          onChanged: (v) => vm.update(() => vm.source = v),
          untrackedKey: TransferKeys.sourceUntracked,
          keyFor: TransferKeys.source,
        ),
        _side(
          l10n,
          heading: l10n.transferToLabel,
          field: 'destination',
          value: vm.destination,
          onChanged: (v) => vm.update(() => vm.destination = v),
          untrackedKey: TransferKeys.destinationUntracked,
          keyFor: TransferKeys.destination,
        ),
        if (vm.hasUntracked) ...[
          Text(l10n.transferUntrackedHint),
          PrivateTextField(
            key: TransferKeys.untrackedLabel,
            initialValue: vm.untrackedLabel,
            decoration: InputDecoration(
              labelText: l10n.transferUntrackedLabel,
              errorText: _error(l10n, 'untrackedLabel'),
            ),
            onChanged: (v) => vm.update(() => vm.untrackedLabel = v),
          ),
        ],
        const SizedBox(height: 8),
        PrivateTextField(
          key: TransferKeys.sourceAmount,
          initialValue: vm.sourceAmountText,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: vm.crossCurrency
                ? l10n.transferSentAmountLabel
                : l10n.transferAmountLabel,
            suffixText: vm.sourceCurrency?.code,
            errorText: _error(l10n, 'sourceAmount'),
          ),
          onChanged: (v) => vm.update(() => vm.sourceAmountText = v),
        ),
        if (vm.crossCurrency) ...[
          PrivateTextField(
            key: TransferKeys.destinationAmount,
            initialValue: vm.destinationAmountText,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.transferReceivedAmountLabel,
              suffixText: vm.destinationAccount!.currency.code,
              errorText: _error(l10n, 'destinationAmount'),
            ),
            onChanged: (v) => vm.update(() => vm.destinationAmountText = v),
          ),
          if (implied != null)
            Text(l10n.transferImpliedRate(fxRateText(context, implied))),
          const SizedBox(height: 8),
          Text(l10n.transferRateEvidenceHint),
          PrivateTextField(
            key: TransferKeys.rate,
            initialValue: vm.rateText,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.transferRateLabel(
                vm.sourceAccount!.currency.code,
                vm.destinationAccount!.currency.code,
              ),
              errorText: _error(l10n, 'suppliedRate'),
            ),
            onChanged: (v) => vm.update(() => vm.rateText = v),
          ),
          PrivateTextField(
            key: TransferKeys.rateSource,
            initialValue: vm.rateSource,
            decoration: InputDecoration(
              labelText: l10n.fxSourceLabel,
              errorText: _error(l10n, 'rateSource'),
            ),
            onChanged: (v) => vm.update(() => vm.rateSource = v),
          ),
        ],
        const SizedBox(height: 8),
        SectionHeading(l10n.transferFeeHeading),
        ExpansionTile(
          title: Text(
            Localizations.localeOf(context).languageCode == 'th'
                ? 'การโอนเงินนับอย่างไร'
                : 'How transfers count',
          ),
          children: [
            Text(
              Localizations.localeOf(context).languageCode == 'th'
                  ? 'การย้ายเงินระหว่างบัญชีของคุณเองจะทำให้ยอดคงเหลือรวมเท่าเดิม และไม่นับเป็นค่าใช้จ่าย'
                  : 'Moving money between your own accounts keeps your combined balance the same and is not counted as spending.',
            ),
          ],
        ),
        Text(l10n.transferFeeHint),
        PrivateTextField(
          key: TransferKeys.fee,
          initialValue: vm.feeText,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.transferFeeLabel,
            errorText: _error(l10n, 'fee'),
          ),
          onChanged: (v) => vm.update(() => vm.feeText = v),
        ),
        if (vm.feeText.trim().isNotEmpty)
          RadioGroup<AccountId>(
            groupValue:
                vm.feeAccount ??
                vm.sourceAccount?.id ??
                vm.destinationAccount?.id,
            onChanged: (id) => vm.update(() => vm.feeAccount = id),
            child: Column(
              children: [
                for (final a in [?vm.sourceAccount, ?vm.destinationAccount])
                  RadioListTile<AccountId>(
                    key: TransferKeys.feeAccount(a.id),
                    value: a.id,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.transferFeePaidFrom(a.name)),
                  ),
              ],
            ),
          ),
        DateChoiceTile(
          label: l10n.entryDateLabel,
          date: vm.date,
          today: vm.today,
          onChanged: (d) => vm.update(() => vm.date = d),
        ),
        PrivateTextField(
          key: TransferKeys.note,
          initialValue: vm.note,
          decoration: InputDecoration(labelText: l10n.rationaleLabel),
          onChanged: (v) => vm.update(() => vm.note = v),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          key: TransferKeys.preview,
          onPressed: vm.busy ? null : vm.runPreview,
          child: Text(l10n.reviewChangesAction),
        ),
        if (preview != null) ...[
          const SizedBox(height: 12),
          ChangePreviewCard(
            key: TransferKeys.previewCard,
            preview: preview,
            names: vm.names,
          ),
          if (preview.canSubmit) ...[
            const SizedBox(height: 12),
            FilledButton(
              key: TransferKeys.confirm,
              onPressed: vm.busy ? null : _confirm,
              child: Text(l10n.confirmTransferAction),
            ),
          ],
        ],
      ],
    );
  }
}

/// What a command would change, before it is confirmed: balances, the
/// recorded and selected totals, selection values and review items. An
/// explanation only; it draws no religious conclusion.
class ChangePreviewCard extends StatelessWidget {
  const ChangePreviewCard({
    super.key,
    required this.preview,
    required this.names,
  });

  final CorrectionPreview preview;
  final Map<String, String> names;

  /// Review items the change would add, from replay and from the totals
  /// (for example an incomplete transfer).
  List<String> _newIssueTexts(AppLocalizations l10n) {
    final before = {
      ...?preview.aggregateBefore?.wealthIssues,
      ...?preview.aggregateBefore?.selectionIssues,
    };
    return {
      for (final i in preview.newIssues) issueText(l10n, i, names),
      for (final i in [
        ...?preview.aggregateAfter?.wealthIssues,
        ...?preview.aggregateAfter?.selectionIssues,
      ])
        if (!before.contains(i)) issueText(l10n, i, names),
    }.toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final before = preview.aggregateBefore;
    final after = preview.aggregateAfter;
    String totals(Map<String, Money>? m) => m == null || m.isEmpty
        ? l10n.noAmountKnown
        : m.values.map((v) => formatMoney(context, v)).join(', ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.previewHeading),
            if (!preview.canSubmit) ErrorLine(l10n.previewCannotSubmit),
            for (final effect in preview.affectedAccounts)
              Text(
                l10n.previewBalance(
                  names[effect.accountId.value] ?? '',
                  balanceText(context, effect.before),
                  balanceText(context, effect.after),
                ),
              ),
            if (before != null && after != null) ...[
              const SizedBox(height: 8),
              Text(
                // Unknown amounts are never totals: say so.
                after.wealthIssues.isEmpty
                    ? l10n.previewWealth(
                        totals(before.recordedWealth),
                        totals(after.recordedWealth),
                      )
                    : l10n.previewWealthKnown(
                        totals(before.recordedWealth),
                        totals(after.recordedWealth),
                      ),
              ),
              Text(
                l10n.previewSelected(
                  totals(before.selectedKnownSubtotal),
                  totals(after.selectedKnownSubtotal),
                ),
              ),
              Text(l10n.selectedLabel),
            ],
            for (final change in preview.selectionChanges)
              Text(
                l10n.previewSelection(
                  names[change.accountId.value] ?? '',
                  selectionValueText(context, change.before),
                  selectionValueText(context, change.after),
                ),
              ),
            for (final text in _newIssueTexts(l10n))
              Text(l10n.previewNewIssue(text)),
          ],
        ),
      ),
    );
  }
}
