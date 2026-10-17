/// Selection choices that need the user's attention: a specified amount
/// whose balance changed since it was confirmed (shown as out of date,
/// never rescaled and never counted as current), conflicting or missing
/// choices, and undecided ones. Every fix is an explicit, dated choice.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../domain/accounts.dart';
import '../domain/ledger_command.dart';
import '../domain/ledger_models.dart';
import '../domain/selections.dart';
import 'command_ids.dart';
import 'ledger_format.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class SelectionReviewKeys {
  static ValueKey<String> row(AccountId id) =>
      ValueKey<String>('review-${id.value}');
  static ValueKey<String> keep(AccountId id) =>
      ValueKey<String>('review-${id.value}-keep');
  static ValueKey<String> full(AccountId id) =>
      ValueKey<String>('review-${id.value}-full');
  static ValueKey<String> change(AccountId id) =>
      ValueKey<String>('review-${id.value}-change');
}

class SelectionReviewViewModel extends ChangeNotifier {
  SelectionReviewViewModel({required this._service, required this._clock})
    : _ids = StableCommandIds(_service.newId);

  final LedgerService _service;
  final Clock _clock;
  final StableCommandIds _ids;
  final Map<String, String> _selectionIds = {};

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  LedgerView? _view;
  bool loading = true;
  bool unavailable = false;
  bool busy = false;
  bool _disposed = false;
  FormFeedback feedback = const FormFeedback();

  /// Accounts whose choice is not a current selected amount or exclusion.
  List<AccountView> get needingReview => [
    for (final a in _view?.accounts ?? const <AccountView>[])
      if (a.selectionValue is! SelectedAmount &&
          a.selectionValue is! ExcludedByUser)
        a,
  ]..sort((a, b) => a.account.name.compareTo(b.account.name));

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      _view = await _service.readLedgerView(asOf: today);
      unavailable = false;
    } on LedgerStoreUnavailable {
      unavailable = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// The stale amount may be confirmed again only if it still fits.
  bool canKeep(AccountView a) {
    final value = a.selectionValue;
    final balance = a.balance;
    return value is StaleSpecified &&
        balance is KnownBalance &&
        value.lastConfirmed.currency == balance.amount.currency &&
        value.lastConfirmed.compareTo(balance.amount) <= 0;
  }

  /// Confirms the out-of-date amount again, against today's balance.
  Future<bool> keep(AccountView a) {
    final value = a.selectionValue;
    if (value is! StaleSpecified) return Future.value(false);
    return _confirm(a, SelectionMode.specified, value.lastConfirmed);
  }

  Future<bool> useFull(AccountView a) => _confirm(a, SelectionMode.full, null);

  Future<bool> _confirm(
    AccountView a,
    SelectionMode mode,
    Money? specified,
  ) async {
    final view = _view;
    if (view == null || busy) return false;
    busy = true;
    feedback = const FormFeedback();
    _notify();
    try {
      final key = 'reconfirm-${a.account.id.value}-${mode.name}';
      final payload = ConfirmSelectionPayload(
        // One selection ID per account and choice until it commits.
        selectionId: _selectionIds.putIfAbsent(key, _service.newId),
        accountId: a.account.id,
        effectiveDate: EffectiveDate.dateOnly(
          date: today,
          timeZoneId: _clock.timeZoneId,
          source: DateEvidenceSource.userEntered,
        ),
        mode: mode,
        specifiedAmount: specified,
        // Replaces the governing choice explicitly (also on the same day).
        priorRevisionId: a.governingSelection?.id,
      );
      final result = await _service.submit(
        LedgerCommand(
          id: _ids.forPayload('$key-command', payload),
          expectedRevision: view.revision,
          payload: payload,
        ),
      );
      if (result is Committed || result is AlreadyCommitted) {
        _selectionIds.remove(key);
        busy = false;
        await load();
        return true;
      }
      feedback = FormFeedback.fromResult(result);
      if (result is Conflict) {
        busy = false;
        await load();
      }
      return false;
    } on LedgerStoreUnavailable {
      feedback = const FormFeedback(storageUnavailable: true);
      return false;
    } finally {
      busy = false;
      _notify();
    }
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

class SelectionReviewScreen extends StatefulWidget {
  const SelectionReviewScreen({
    super.key,
    required this.service,
    required this.clock,
    required this.onChange,
  });

  final LedgerService service;
  final Clock clock;

  /// Opens the selection editor of an account; completes when it closes.
  final Future<void> Function(AccountId id) onChange;

  @override
  State<SelectionReviewScreen> createState() => _SelectionReviewScreenState();
}

class _SelectionReviewScreenState extends State<SelectionReviewScreen> {
  late final SelectionReviewViewModel _vm = SelectionReviewViewModel(
    service: widget.service,
    clock: widget.clock,
  )..load();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewTitle)),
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

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    if (vm.loading && vm.needingReview.isEmpty) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    if (vm.unavailable) return ErrorLine(l10n.storageReadFailed);
    final rows = vm.needingReview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.reviewIntro),
        const SizedBox(height: 12),
        FeedbackList(vm.feedback.generalMessages(l10n)),
        if (rows.isEmpty) Text(l10n.reviewEmpty),
        for (final a in rows)
          Card(
            key: SelectionReviewKeys.row(a.account.id),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    a.account.name,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(l10n.ownedBalanceText(balanceText(context, a.balance))),
                  Text(selectionValueText(context, a.selectionValue)),
                  if (a.selectionValue is StaleSpecified)
                    Text(l10n.reviewStaleNotCounted),
                  // Why "confirm again" is unavailable.
                  if (a.selectionValue is StaleSpecified && !vm.canKeep(a))
                    Text(l10n.reviewKeepTooHigh),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (a.selectionValue case StaleSpecified(
                        :final lastConfirmed,
                      ))
                        TextButton(
                          key: SelectionReviewKeys.keep(a.account.id),
                          onPressed: vm.busy || !vm.canKeep(a)
                              ? null
                              : () => whenSubmissionAllowed(
                                  context,
                                  () => vm.keep(a),
                                ),
                          child: Text(
                            l10n.reviewKeepAction(
                              formatMoney(context, lastConfirmed),
                            ),
                          ),
                        ),
                      if (a.balance is KnownBalance)
                        TextButton(
                          key: SelectionReviewKeys.full(a.account.id),
                          onPressed: vm.busy
                              ? null
                              : () => whenSubmissionAllowed(
                                  context,
                                  () => vm.useFull(a),
                                ),
                          child: Text(l10n.reviewFullAction),
                        ),
                      TextButton(
                        key: SelectionReviewKeys.change(a.account.id),
                        onPressed: vm.busy
                            ? null
                            : () async {
                                await widget.onChange(a.account.id);
                                await vm.load();
                              },
                        child: Text(l10n.reviewChangeAction),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
