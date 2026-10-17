/// Selling all or part of an investment into an owned cash account. One
/// operation bundles the value just before the sale, the transfer of the
/// proceeds and any fee as an expense; the difference between the value
/// removed and the proceeds is a valuation change, never income. A partial
/// sale needs the recorded value of the part sold, and net-only proceeds
/// need the fee confirmed; until then it stays a draft. Units, prices and
/// cost basis are not asked for.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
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
import '../domain/sales.dart';
import 'command_ids.dart';
import 'issue_text.dart';
import 'ledger_format.dart';
import 'open_editors.dart';
import 'observation_screen.dart'
    show CoverageChooser, CoverageState, coverageFields, restoreCoverageFields;
import 'transfer_screen.dart' show ChangePreviewCard;
import 'private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class SaleKeys {
  static const removed = ValueKey<String>('sale-removed');
  static const gross = ValueKey<String>('sale-gross');
  static const net = ValueKey<String>('sale-net');
  static const fee = ValueKey<String>('sale-fee');
  static const feeConfirmed = ValueKey<String>('sale-fee-confirmed');
  static const cashProceeds = ValueKey<String>('sale-cash-proceeds');
  static const preview = ValueKey<String>('sale-preview');
  static const confirm = ValueKey<String>('sale-confirm');

  static ValueKey<String> investment(AccountId id) =>
      ValueKey<String>('sale-investment-${id.value}');
  static ValueKey<String> cash(AccountId id) =>
      ValueKey<String>('sale-cash-${id.value}');
  static ValueKey<String> kind(SaleKind k) =>
      ValueKey<String>('sale-kind-${k.name}');
}

class SaleViewModel extends ChangeNotifier {
  SaleViewModel({required this._service, required this._clock, this.draftId})
    : date = _clock.today();

  final LedgerService _service;
  final Clock _clock;
  final String? draftId;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  late DraftedCommand _drafted;
  LedgerView? _view;
  bool loading = true;
  bool unavailable = false;
  bool busy = false;
  bool done = false;
  bool _disposed = false;
  FormFeedback feedback = const FormFeedback();

  AccountId? investmentId;
  AccountId? cashId;
  SaleKind kind = SaleKind.full;
  String removedText = '';
  String grossText = '';
  String netText = '';
  String feeText = '';
  bool feeConfirmed = false;
  String cashProceedsText = '';
  CalendarDate date;
  final CoverageState coverage = CoverageState();
  CorrectionPreview? preview;

  /// The investment's value just before the sale, from the user's records
  /// (earlier history plus the same-day movements placed before it), as
  /// the service checks it. The user confirms this value with the sale.
  CoveredBalance? covered;
  int _coveredRequest = 0;
  int _viewRequest = 0;

  OperationId get saleId => OperationId(_drafted.commandId.value);

  List<Account> get investments => [
    for (final a in _view?.routineAccounts ?? const <AccountView>[])
      if (a.account.type == AccountType.investment) a.account,
  ]..sort((a, b) => a.name.compareTo(b.name));

  List<Account> get cashAccounts => [
    for (final a in _view?.routineAccounts ?? const <AccountView>[])
      if (a.account.id != investmentId) a.account,
  ]..sort((a, b) => a.name.compareTo(b.name));

  AccountView? get investment =>
      investmentId == null ? null : _view?.account(investmentId!);
  Account? get cash => cashId == null ? null : _view?.account(cashId!)?.account;

  bool get crossCurrency =>
      investment != null &&
      cash != null &&
      investment!.account.currency != cash!.currency;

  Map<String, String> get names => {
    for (final a in _view?.accounts ?? const <AccountView>[])
      a.account.id.value: a.account.name,
  };

  Future<void> load() async {
    try {
      LedgerDraft? resumed;
      if (draftId case final id?) {
        if (await _service.lookupDraft(id) case DraftFound(:final draft)) {
          resumed = draft;
          if (draft.body case CommandDraftBody(payload: final SalePayload p)) {
            investmentId = p.investmentAccountId;
            cashId = p.cashAccountId;
            kind = p.saleKind;
            removedText = p.removedValue?.toDecimalString() ?? '';
            grossText = p.grossProceeds?.toDecimalString() ?? '';
            netText = p.netProceeds?.toDecimalString() ?? '';
            feeText = p.fee?.toDecimalString() ?? '';
            feeConfirmed = p.feeConfirmed;
            cashProceedsText = p.cashProceeds?.toDecimalString() ?? '';
            date = p.effectiveDate.date;
            for (final id in p.coverage.included) {
              coverage.included[id] = true;
            }
            for (final id in p.coverage.excluded) {
              coverage.included[id] = false;
            }
          } else if (draft.body case FormDraftBody(
            editor: FormEditorKind.sale,
            :final fields,
          )) {
            AccountId? id(String key) => switch (fields[key]) {
              final v? => AccountId(v),
              null => null,
            };
            investmentId = id('investment');
            cashId = id('cash');
            kind =
                SaleKind.values
                    .where((k) => k.name == fields['kind'])
                    .firstOrNull ??
                kind;
            removedText = fields['removed'] ?? '';
            grossText = fields['gross'] ?? '';
            netText = fields['net'] ?? '';
            feeText = fields['fee'] ?? '';
            feeConfirmed = fields['feeConfirmed'] == 'true';
            cashProceedsText = fields['cashProceeds'] ?? '';
            date = CalendarDate.tryParseIso(fields['date'] ?? '') ?? date;
            restoreCoverageFields(coverage, fields);
          }
        }
      }
      _drafted = DraftedCommand(
        service: _service,
        clock: _clock,
        resumed: resumed,
      );
      _view = await _service.readLedgerView(asOf: date);
      unavailable = false;
      await _refreshCovered();
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  void update(VoidCallback change) {
    final (dateBefore, investmentBefore, feeBefore) = (
      date,
      investmentId,
      feeText,
    );
    final coverageBefore = _coverageKey;
    change();
    final moved = date != dateBefore || investmentId != investmentBefore;
    if (moved) {
      // Answers about same-day movements belong to one account and date.
      coverage.pending = const [];
      coverage.included.clear();
    }
    // A changed fee needs its own confirmation.
    if (feeText != feeBefore) feeConfirmed = false;
    preview = null;
    feedback = const FormFeedback();
    _notify();
    if (date != dateBefore) unawaited(_reloadView());
    if (moved || _coverageKey != coverageBefore) {
      unawaited(_refreshCovered());
    }
  }

  /// Reads the ledger as of the chosen date; an older response is ignored.
  Future<void> _reloadView() async {
    final request = ++_viewRequest;
    try {
      final v = await _service.readLedgerView(asOf: date);
      if (request != _viewRequest) return;
      _view = v;
      unavailable = false;
    } on LedgerStoreUnavailable {
      if (request == _viewRequest) unavailable = true;
    }
    _notify();
  }

  /// Reads the covered pre-sale value for the current account, date and
  /// coverage answers; asks about same-day movements it cannot place.
  Future<void> _refreshCovered() async {
    final request = ++_coveredRequest;
    final id = investmentId;
    if (id == null) {
      covered = null;
      _notify();
      return;
    }
    try {
      final result = await _service.readCoveredBalance(
        accountId: id,
        effectiveDate: _effectiveDate,
        coverage: coverage.coverage,
        pendingCommandId: _drafted.commandId,
      );
      if (request != _coveredRequest) return;
      covered = result;
      if (result.issues.any(
        (i) => i.code == ReviewIssueCode.unresolvedCoverage,
      )) {
        await coverage.askFor(_service, result.issues, saleId);
      }
    } on LedgerStoreUnavailable {
      if (request == _coveredRequest) unavailable = true;
    }
    _notify();
  }

  String get _coverageKey => ([
    for (final e in coverage.included.entries) '${e.key.value}=${e.value}',
  ]..sort()).join(',');

  EffectiveDate get _effectiveDate => EffectiveDate.dateOnly(
    date: date,
    timeZoneId: _clock.timeZoneId,
    source: DateEvidenceSource.userEntered,
  );

  SalePayload? _payload() {
    final inv = investment;
    final c = cash;
    final errors = <String, FieldErrorCode>{};
    if (inv == null) errors['investmentAccountId'] = FieldErrorCode.required;
    if (c == null) errors['cashAccountId'] = FieldErrorCode.required;
    final balance = covered?.balance;
    if (inv != null && balance is! KnownBalance) {
      errors['recordedPreSaleBalance'] = FieldErrorCode.unknownBalance;
    }
    Money? optional(String field, String text, Currency? currency) {
      if (currency == null || text.trim().isEmpty) return null;
      switch (Money.parseMagnitude(text, currency)) {
        case MoneyOk(:final value):
          return value;
        case MoneyFailure(:final code):
          errors[field] = fieldErrorFromMoney(code);
          return null;
      }
    }

    final invCurrency = inv?.account.currency;
    final removed = kind == SaleKind.partial
        ? optional('removedValue', removedText, invCurrency)
        : null;
    final gross = optional('grossProceeds', grossText, invCurrency);
    final net = optional('netProceeds', netText, c?.currency);
    final fee = optional('fee', feeText, c?.currency);
    final cashGross = crossCurrency
        ? optional('cashProceeds', cashProceedsText, c?.currency)
        : null;
    if (errors.isNotEmpty || inv == null || c == null) {
      feedback = FormFeedback(fields: errors);
      return null;
    }
    return SalePayload(
      saleKind: kind,
      investmentAccountId: inv.account.id,
      cashAccountId: c.id,
      recordedPreSaleBalance: (balance! as KnownBalance).amount,
      effectiveDate: _effectiveDate,
      removedValue: removed,
      grossProceeds: gross,
      netProceeds: net,
      fee: fee,
      feeConfirmed: fee != null && feeConfirmed,
      cashProceeds: cashGross,
      coverage: coverage.coverage,
    );
  }

  Future<void> runPreview() async {
    final view = _view;
    final payload = _payload();
    if (view == null || payload == null || busy) {
      _notify();
      return;
    }
    busy = true;
    _notify();
    try {
      preview = await _service.previewSubmission(
        _drafted.command(payload, expectedRevision: view.revision),
      );
      if (preview!.plan case PlanRejected(:final result)) {
        feedback = FormFeedback.fromResult(result);
        if (result case NeedsReview(:final issues)) {
          await coverage.askFor(_service, issues, saleId);
        }
      }
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Saves the sale (kept as a draft if it still needs review).
  Future<bool> confirm() async {
    final view = _view;
    final payload = _payload();
    if (view == null || payload == null || busy || done) return done;
    busy = true;
    _notify();
    try {
      final result = await _drafted.submit(
        payload,
        expectedRevision: view.revision,
      );
      switch (result) {
        case Committed() || AlreadyCommitted():
          done = true;
          return true;
        case NeedsReview(:final issues):
          feedback = FormFeedback.fromResult(result);
          await coverage.askFor(_service, issues, saleId);
          return false;
        case Conflict():
          feedback = FormFeedback.fromResult(result);
          _view = await _service.readLedgerView(asOf: date);
          // The preview belonged to the older ledger.
          preview = null;
          busy = false;
          await _refreshCovered();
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

  /// Before the dataset closes for the background: keeps a complete form
  /// as its draft (never submitted), so it can be reopened.
  Future<void> flush() async {
    if (loading || done || busy || _view == null) return;
    final touched =
        investmentId != null ||
        cashId != null ||
        [
          removedText,
          grossText,
          netText,
          feeText,
          cashProceedsText,
        ].any((v) => v.isNotEmpty) ||
        coverage.included.isNotEmpty;
    if (!touched && _drafted.storedDraftId == null) return;
    // Half-filled text too; a complete form is rebuilt and submitted
    // under this draft's command ID.
    await _drafted.saveForm(FormEditorKind.sale, {
      'investment': ?investmentId?.value,
      'cash': ?cashId?.value,
      'kind': kind.name,
      'removed': removedText,
      'gross': grossText,
      'net': netText,
      'fee': feeText,
      'feeConfirmed': feeConfirmed ? 'true' : '',
      'cashProceeds': cashProceedsText,
      'date': dateField(date),
      ...coverageFields(coverage),
    });
  }

  /// The draft to reopen after the dataset reopens, if one is kept.
  String? get reopenDraftId =>
      done ? null : (_view == null ? draftId : _drafted.storedDraftId);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class SaleScreen extends StatefulWidget {
  const SaleScreen({
    super.key,
    required this.service,
    required this.clock,
    this.draftId,
    this.editors,
    this.editorRoute,
  });

  final LedgerService service;
  final Clock clock;
  final String? draftId;

  /// Where the app saves and reopens this editor around backgrounding.
  final OpenEditors? editors;

  /// The route that reopens this editor on a draft ID.
  final String? editorRoute;

  @override
  State<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends State<SaleScreen> {
  late final SaleViewModel _vm = SaleViewModel(
    service: widget.service,
    clock: widget.clock,
    draftId: widget.draftId,
  )..load();
  final Map<Key, TextEditingController> _controllers = {};

  TextEditingController _controller(Key key, String initial) =>
      _controllers.putIfAbsent(key, () => TextEditingController(text: initial));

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
    for (final c in _controllers.values) {
      c.dispose();
    }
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
      appBar: AppBar(title: Text(l10n.saleTitle)),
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

  Widget _amount(
    AppLocalizations l10n, {
    required Key key,
    required String label,
    required String initial,
    required String? currency,
    required String field,
    required ValueChanged<String> onChanged,
  }) => PrivateTextField(
    key: key,
    controller: _controller(key, initial),
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      suffixText: currency,
      errorText: _error(l10n, field),
    ),
    onChanged: onChanged,
  );

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    if (vm.loading) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    final inv = vm.investment;
    final invCode = inv?.account.currency.code;
    final cashCode = vm.cash?.currency.code;
    final preview = vm.preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.saleExplanation),
        const SizedBox(height: 12),
        FeedbackList(
          vm.feedback.generalMessages(
            l10n,
            shownFields: const {
              'investmentAccountId',
              'cashAccountId',
              'removedValue',
              'grossProceeds',
              'netProceeds',
              'fee',
              'cashProceeds',
            },
            subjectNames: vm.names,
          ),
        ),
        SectionHeading(l10n.saleInvestmentLabel),
        if (_error(l10n, 'investmentAccountId') case final e?) ErrorLine(e),
        RadioGroup<AccountId>(
          groupValue: vm.investmentId,
          onChanged: (id) => vm.update(() => vm.investmentId = id),
          child: Column(
            children: [
              for (final a in vm.investments)
                RadioListTile<AccountId>(
                  key: SaleKeys.investment(a.id),
                  value: a.id,
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.name),
                ),
            ],
          ),
        ),
        if (inv != null && vm.covered != null)
          // The value the user confirms with the sale.
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.salePreSaleValue(
                formatDate(context, vm.date),
                balanceText(context, vm.covered!.balance),
              ),
            ),
          ),
        if (_error(l10n, 'recordedPreSaleBalance') case final e?) ErrorLine(e),
        SectionHeading(l10n.saleCashLabel),
        if (_error(l10n, 'cashAccountId') case final e?) ErrorLine(e),
        RadioGroup<AccountId>(
          groupValue: vm.cashId,
          onChanged: (id) => vm.update(() => vm.cashId = id),
          child: Column(
            children: [
              for (final a in vm.cashAccounts)
                RadioListTile<AccountId>(
                  key: SaleKeys.cash(a.id),
                  value: a.id,
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.name),
                ),
            ],
          ),
        ),
        SectionHeading(l10n.saleKindLabel),
        RadioGroup<SaleKind>(
          groupValue: vm.kind,
          onChanged: (k) {
            if (k != null) vm.update(() => vm.kind = k);
          },
          child: Column(
            children: [
              RadioListTile<SaleKind>(
                key: SaleKeys.kind(SaleKind.full),
                value: SaleKind.full,
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.saleFull),
              ),
              RadioListTile<SaleKind>(
                key: SaleKeys.kind(SaleKind.partial),
                value: SaleKind.partial,
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.salePartial),
              ),
            ],
          ),
        ),
        if (vm.kind == SaleKind.partial)
          _amount(
            l10n,
            key: SaleKeys.removed,
            label: l10n.saleRemovedLabel,
            initial: vm.removedText,
            currency: invCode,
            field: 'removedValue',
            onChanged: (v) => vm.update(() => vm.removedText = v),
          ),
        _amount(
          l10n,
          key: SaleKeys.gross,
          label: l10n.saleGrossLabel,
          initial: vm.grossText,
          currency: invCode,
          field: 'grossProceeds',
          onChanged: (v) => vm.update(() => vm.grossText = v),
        ),
        if (vm.crossCurrency)
          _amount(
            l10n,
            key: SaleKeys.cashProceeds,
            label: l10n.saleCashProceedsLabel,
            initial: vm.cashProceedsText,
            currency: cashCode,
            field: 'cashProceeds',
            onChanged: (v) => vm.update(() => vm.cashProceedsText = v),
          ),
        _amount(
          l10n,
          key: SaleKeys.net,
          label: l10n.saleNetLabel,
          initial: vm.netText,
          currency: cashCode,
          field: 'netProceeds',
          onChanged: (v) => vm.update(() => vm.netText = v),
        ),
        _amount(
          l10n,
          key: SaleKeys.fee,
          label: l10n.saleFeeLabel,
          initial: vm.feeText,
          currency: cashCode,
          field: 'fee',
          onChanged: (v) => vm.update(() => vm.feeText = v),
        ),
        CheckboxListTile(
          key: SaleKeys.feeConfirmed,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: vm.feeConfirmed,
          onChanged: (v) => vm.update(() => vm.feeConfirmed = v ?? false),
          title: Text(l10n.saleFeeConfirmLabel),
        ),
        DateChoiceTile(
          label: l10n.entryDateLabel,
          date: vm.date,
          today: vm.today,
          onChanged: (d) => vm.update(() => vm.date = d),
        ),
        if (vm.coverage.pending.isNotEmpty)
          CoverageChooser(
            movements: vm.coverage.pending,
            included: vm.coverage.included,
            names: vm.names,
            onChanged: (id, include) =>
                vm.update(() => vm.coverage.included[id] = include),
          ),
        const SizedBox(height: 16),
        Text(l10n.saleGainNote),
        OutlinedButton(
          key: SaleKeys.preview,
          onPressed: vm.busy ? null : vm.runPreview,
          child: Text(l10n.reviewChangesAction),
        ),
        if (preview != null) ...[
          const SizedBox(height: 12),
          ChangePreviewCard(preview: preview, names: vm.names),
        ],
        const SizedBox(height: 12),
        FilledButton(
          key: SaleKeys.confirm,
          onPressed: vm.busy ? null : _confirm,
          child: Text(l10n.saleSaveAction),
        ),
      ],
    );
  }
}
