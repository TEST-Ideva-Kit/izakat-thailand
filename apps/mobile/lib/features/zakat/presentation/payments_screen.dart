/// Payments and allocations (004 T021, story 5; FR-017 to FR-019; Journey
/// E 6).
///
/// A payment is the user's own declaration, not proof of distribution or
/// acceptance. It can stay unlinked ("Not reflected in your balances"),
/// link an expense already recorded, or also record the spending: the 002
/// expense and the payment then commit in one transaction, and a retry
/// reuses both command IDs. Allocation offers only saved estimates in the
/// payment's currency; a payment dated before the anniversary needs an
/// explicit confirmation and is marked for review. Remaining amounts are
/// shown only as "Remaining after your allocations (provisional)".
library;

import 'package:flutter/material.dart';

import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/application/ledger_service.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/data/ledger_queries.dart' show HistoryFilter, HistoryPage;
import '../../ledger/domain/entries.dart';
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/issue_text.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../../ledger/presentation/private_text_field.dart';
import '../application/payments.dart';
import '../application/planning_commands.dart';
import '../application/planning_models.dart';
import '../application/planning_service.dart';
import 'planning_scaffold.dart';
import 'planning_text.dart';
import 'planning_view_models.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class PaymentsKeys {
  static const amount = ValueKey<String>('payment-amount');
  static const currency = ValueKey<String>('payment-currency');
  static const note = ValueKey<String>('payment-note');
  static const save = ValueKey<String>('payment-save');
  static const declaration = ValueKey<String>('payment-declaration');
  static const allocationAmount = ValueKey<String>('allocation-amount');
  static const advance = ValueKey<String>('allocation-advance');
  static const saveAllocation = ValueKey<String>('allocation-save');
  static const foreign = ValueKey<String>('allocation-foreign');

  static ValueKey<String> link(PaymentLedgerLink l) =>
      ValueKey<String>('payment-link-${l.name}');

  static ValueKey<String> expense(OperationId id) =>
      ValueKey<String>('payment-expense-${id.value}');

  static ValueKey<String> account(AccountId id) =>
      ValueKey<String>('payment-account-${id.value}');

  static ValueKey<String> payment(String id) =>
      ValueKey<String>('payment-item-$id');

  static ValueKey<String> allocate(String id) =>
      ValueKey<String>('payment-allocate-$id');

  static ValueKey<String> target(String snapshotId) =>
      ValueKey<String>('allocation-target-$snapshotId');
}

class PaymentsViewModel extends ChangeNotifier {
  PaymentsViewModel({
    required this._planning,
    required this._ledger,
    required this._clock,
  }) : _ids = PlanningCommandIds(_planning.newId),
       date = _clock.today() {
    _paymentId = _planning.newId();
    _allocationId = _planning.newId();
  }

  final ZakatPlanningService _planning;
  final LedgerService _ledger;
  final Clock _clock;
  final PlanningCommandIds _ids;
  late String _paymentId;
  late String _allocationId;
  bool _disposed = false;

  bool loading = true;
  bool busy = false;
  bool saved = false;
  PlanningUnavailableCode? unavailable;
  PlanningFeedback feedback = const PlanningFeedback();
  int? _revision;

  List<PaymentView> payments = const [];
  List<SnapshotListItem> estimates = const [];
  List<AccountView> accounts = const [];
  List<OperationRevision> expenses = const [];

  /// The payment form.
  String amountText = '';
  String currencyCode = 'THB';
  CalendarDate date;
  String note = '';
  PaymentLedgerLink link = PaymentLedgerLink.none;
  OperationId? expenseId;
  AccountId? accountId;

  /// The allocation form of one payment.
  String? allocating;
  String? targetId;
  String allocationText = '';
  bool confirmAdvance = false;
  PlanningFeedback allocationFeedback = const PlanningFeedback();

  CalendarDate get today => _clock.today();

  /// Currencies offered: THB and every account currency.
  List<String> get currencies =>
      {'THB', for (final a in accounts) a.account.currency.code}.toList()
        ..sort();

  /// Confirmed expenses in [currencyCode] not linked to another payment.
  List<OperationRevision> get linkableExpenses {
    final linked = {
      for (final p in payments)
        if (p.current.isConfirmed) ?p.current.linkedOperationId,
    };
    return [
      for (final e in expenses)
        if (!linked.contains(e.operationId) &&
            e.movements.isNotEmpty &&
            e.movements.first.amount.currency.code == currencyCode)
          e,
    ];
  }

  /// Accounts the new expense can be recorded on.
  List<AccountView> get spendAccounts => [
    for (final a in accounts)
      if (!a.account.archived && a.account.currency.code == currencyCode) a,
  ];

  /// Saved estimates with an amount, in [currency], not withdrawn.
  List<SnapshotListItem> targetsFor(Currency currency) => [
    for (final e in estimates)
      if (!e.stored.isWithdrawn &&
          e.stored.snapshot.amountKind != AmountKind.none &&
          e.stored.snapshot.currency == currency)
        e,
  ];

  /// Saved estimates with an amount in any currency.
  bool get hasEstimates => estimates.any(
    (e) =>
        !e.stored.isWithdrawn &&
        e.stored.snapshot.amountKind != AmountKind.none,
  );

  SnapshotListItem? get target {
    for (final e in estimates) {
      if (e.stored.id == targetId) return e;
    }
    return null;
  }

  PaymentView? get allocatingPayment {
    for (final p in payments) {
      if (p.current.paymentId == allocating) return p;
    }
    return null;
  }

  /// The selected payment predates the selected estimate's anniversary.
  bool get isAdvance {
    final p = allocatingPayment;
    final t = target;
    if (p == null || t == null) return false;
    return p.current.effectiveDate.date.isBefore(t.stored.snapshot.asOfDate);
  }

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      final list = await _planning.listPayments(
        const PaymentQuery(includeVoided: true),
      );
      final saved = await _planning.listSnapshots();
      final revision = await _planning.currentPlanningRevision();
      final view = await _ledger.readLedgerView(asOf: today);
      final history = await _ledger.queryHistory(
        HistoryFilter(types: const {EntryType.expense}),
        pageSize: 200,
      );
      switch ((list, saved, revision)) {
        case (
          PlanningAvailable(value: final p),
          PlanningAvailable(value: final s),
          PlanningAvailable(value: final r),
        ):
          payments = p;
          estimates = s;
          _revision = r;
          unavailable = null;
        case (PlanningUnavailable(:final code), _, _):
        case (_, PlanningUnavailable(:final code), _):
        case (_, _, PlanningUnavailable(:final code)):
          unavailable = code;
      }
      accounts = view.routineAccounts;
      expenses = switch (history) {
        HistoryPage(:final entries) => entries,
        _ => const [],
      };
    } on LedgerStoreUnavailable {
      unavailable = PlanningUnavailableCode.storageUnavailable;
    } finally {
      loading = false;
      _notify();
    }
  }

  void update(void Function(PaymentsViewModel vm) change) {
    change(this);
    saved = false;
    _notify();
  }

  Future<bool> save() async {
    final revision = _revision;
    if (busy || revision == null) return false;
    final errors = <String, FieldErrorCode>{
      if (amountText.trim().isEmpty) 'amount': FieldErrorCode.required,
      if (link == PaymentLedgerLink.existingExpense && expenseId == null)
        'expense': FieldErrorCode.required,
      if (link == PaymentLedgerLink.createdExpense && accountId == null)
        'account': FieldErrorCode.required,
    };
    if (errors.isNotEmpty) {
      feedback = PlanningFeedback(fields: errors);
      _notify();
      return false;
    }
    final effective = EffectiveDate.dateOnly(
      date: date,
      timeZoneId: _clock.timeZoneId,
      source: DateEvidenceSource.userEntered,
    );
    final trimmedNote = note.trim().isEmpty ? null : note.trim();
    busy = true;
    feedback = const PlanningFeedback();
    _notify();
    try {
      final PlanningCommandResult result;
      if (link == PaymentLedgerLink.createdExpense) {
        final account = accounts
            .where((a) => a.account.id == accountId)
            .firstOrNull
            ?.account;
        final Money amount;
        switch (Money.parseMagnitude(
          amountText.trim(),
          account?.currency ?? CurrencyRegistry.bundled.lookup(currencyCode)!,
        )) {
          case MoneyOk(:final value) when value.isPositive:
            amount = value;
          case MoneyOk():
            feedback = const PlanningFeedback(
              fields: {'amount': FieldErrorCode.mustBePositive},
            );
            return false;
          case MoneyFailure(:final code):
            feedback = PlanningFeedback(
              fields: {'amount': fieldErrorFromMoney(code)},
            );
            return false;
        }
        final expense = EntryPayload(
          type: RoutineEntryType.expense,
          accountId: accountId!,
          amount: amount,
          effectiveDate: effective,
          note: trimmedNote,
        );
        // Both IDs are stable for an identical retry.
        final ledgerId = _ids.forDigest(
          'expense',
          canonicalEncode([expense.kind, expense]),
        );
        final payload = RecordPaymentWithExpensePayload(
          paymentId: _paymentId,
          amountText: amountText.trim(),
          currencyCode: currencyCode,
          effectiveDate: effective,
          expenseCommandId: ledgerId,
          note: trimmedNote,
        );
        result = await _planning.submitPaymentWithExpense(
          PlanningCommand(
            id: _ids.forPayload('payment', payload),
            expectedPlanningRevision: revision,
            payload: payload,
          ),
          LedgerCommand(
            id: ledgerId,
            expectedRevision: await _ledger.currentRevision(),
            payload: expense,
          ),
        );
      } else {
        final payload = RecordPaymentPayload(
          paymentId: _paymentId,
          amountText: amountText.trim(),
          currencyCode: currencyCode,
          effectiveDate: effective,
          note: trimmedNote,
          link: link,
          linkedOperationId: link == PaymentLedgerLink.existingExpense
              ? expenseId
              : null,
        );
        result = await _planning.submit(
          PlanningCommand(
            id: _ids.forPayload('payment', payload),
            expectedPlanningRevision: revision,
            payload: payload,
          ),
        );
      }
      if (result is PlanningCommitted || result is PlanningAlreadyCommitted) {
        _ids
          ..clear('payment')
          ..clear('expense');
        _paymentId = _planning.newId();
        amountText = '';
        note = '';
        link = PaymentLedgerLink.none;
        expenseId = null;
        saved = true;
        await load();
        return true;
      }
      feedback = PlanningFeedback.fromResult(result);
      if (feedback.isStale) await load();
      return false;
    } on LedgerStoreUnavailable {
      feedback = const PlanningFeedback(storageUnavailable: true);
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  void startAllocation(String paymentId) {
    allocating = allocating == paymentId ? null : paymentId;
    targetId = null;
    allocationText = '';
    confirmAdvance = false;
    allocationFeedback = const PlanningFeedback();
    _notify();
  }

  Future<bool> allocate() async {
    final revision = _revision;
    final payment = allocatingPayment;
    final t = target;
    if (busy || revision == null || payment == null) return false;
    if (t == null || allocationText.trim().isEmpty) {
      allocationFeedback = PlanningFeedback(
        fields: {
          if (t == null) 'snapshotId': FieldErrorCode.required,
          if (allocationText.trim().isEmpty) 'amount': FieldErrorCode.required,
        },
      );
      _notify();
      return false;
    }
    final payload = AllocatePaymentPayload(
      allocationId: _allocationId,
      paymentId: payment.current.paymentId,
      snapshotId: t.stored.id,
      amountText: allocationText.trim(),
      confirmAdvancePayment: confirmAdvance,
    );
    busy = true;
    allocationFeedback = const PlanningFeedback();
    _notify();
    try {
      final result = await _planning.submit(
        PlanningCommand(
          id: _ids.forPayload('allocate', payload),
          expectedPlanningRevision: revision,
          payload: payload,
        ),
      );
      if (result is PlanningCommitted || result is PlanningAlreadyCommitted) {
        _ids.clear('allocate');
        _allocationId = _planning.newId();
        allocating = null;
        await load();
        return true;
      }
      allocationFeedback = PlanningFeedback.fromResult(result);
      if (allocationFeedback.isStale) await load();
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

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({
    super.key,
    required this.planning,
    required this.service,
    required this.clock,
  });

  final ZakatPlanningService planning;
  final LedgerService service;
  final Clock clock;

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  late final PaymentsViewModel _vm = PaymentsViewModel(
    planning: widget.planning,
    ledger: widget.service,
    clock: widget.clock,
  )..load();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  final TextEditingController _allocation = TextEditingController();

  @override
  void dispose() {
    _vm.dispose();
    _amount.dispose();
    _note.dispose();
    _allocation.dispose();
    super.dispose();
  }

  Future<void> _save() => whenSubmissionAllowed(context, () async {
    final ok = await _vm.save();
    if (ok) {
      _amount.clear();
      _note.clear();
    }
    return ok;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlanningScaffold(
      title: l10n.zakatPlanningPaymentsTitle,
      policyId: widget.planning.policy.id,
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _body(context, l10n),
      ),
    );
  }

  String? _error(AppLocalizations l10n, PlanningFeedback f, String field) {
    final code = f.fields[field];
    return code == null ? null : fieldErrorText(l10n, code);
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    final code = vm.unavailable;
    if (code != null) {
      return ErrorLine(
        unavailableText(l10n, code),
        key: PlanningKeys.unavailable,
      );
    }
    if (vm.loading && vm.accounts.isEmpty && vm.payments.isEmpty) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlanningStatusLine(
          key: PaymentsKeys.declaration,
          icon: Icons.info_outline,
          text: l10n.zakatPlanningPaymentsIntro,
        ),
        const SizedBox(height: 12),
        SectionHeading(l10n.zakatPlanningPaymentNewHeading),
        FeedbackList(
          vm.feedback.generalMessages(
            l10n,
            shownFields: const {'amount', 'expense', 'account'},
          ),
        ),
        if (vm.saved) Text(l10n.zakatPlanningSaved),
        PrivateTextField(
          key: PaymentsKeys.amount,
          controller: _amount,
          enabled: !vm.busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.zakatPlanningPaymentAmountLabel,
            suffixText: vm.currencyCode,
            errorText: _error(l10n, vm.feedback, 'amount'),
          ),
          onChanged: (t) => vm.update((v) => v.amountText = t),
        ),
        DropdownButtonFormField<String>(
          key: PaymentsKeys.currency,
          initialValue: vm.currencyCode,
          decoration: InputDecoration(
            labelText: l10n.zakatPlanningPaymentCurrencyLabel,
          ),
          items: [
            for (final c in vm.currencies)
              DropdownMenuItem<String>(value: c, child: Text(c)),
          ],
          onChanged: vm.busy
              ? null
              : (c) => vm.update((v) {
                  v.currencyCode = c ?? v.currencyCode;
                  v.expenseId = null;
                  v.accountId = null;
                }),
        ),
        DateChoiceTile(
          label: l10n.zakatPlanningPaymentDateLabel,
          date: vm.date,
          today: vm.today,
          onChanged: vm.busy ? null : (d) => vm.update((v) => v.date = d),
        ),
        PrivateTextField(
          key: PaymentsKeys.note,
          controller: _note,
          enabled: !vm.busy,
          decoration: InputDecoration(
            labelText: l10n.zakatPlanningPaymentNoteLabel,
          ),
          onChanged: (t) => vm.update((v) => v.note = t),
        ),
        const SizedBox(height: 8),
        Text(l10n.zakatPlanningLinkHeading),
        RadioGroup<PaymentLedgerLink>(
          groupValue: vm.link,
          onChanged: (l) {
            if (!vm.busy && l != null) vm.update((v) => v.link = l);
          },
          child: Column(
            children: [
              for (final (l, text) in [
                (PaymentLedgerLink.none, l10n.zakatPlanningLinkNone),
                (
                  PaymentLedgerLink.existingExpense,
                  l10n.zakatPlanningLinkExisting,
                ),
                (
                  PaymentLedgerLink.createdExpense,
                  l10n.zakatPlanningLinkCreate,
                ),
              ])
                RadioListTile<PaymentLedgerLink>(
                  key: PaymentsKeys.link(l),
                  value: l,
                  contentPadding: EdgeInsets.zero,
                  title: Text(text),
                ),
            ],
          ),
        ),
        if (vm.link == PaymentLedgerLink.existingExpense)
          _expenses(context, l10n),
        if (vm.link == PaymentLedgerLink.createdExpense) _spendAccounts(l10n),
        const SizedBox(height: 12),
        FilledButton(
          key: PaymentsKeys.save,
          onPressed: vm.busy ? null : _save,
          child: Text(l10n.zakatPlanningSavePaymentAction),
        ),
        const SizedBox(height: 16),
        SectionHeading(l10n.zakatPlanningPaymentsTitle),
        if (vm.payments.isEmpty) Text(l10n.zakatPlanningNoPayments),
        for (final p in vm.payments) _payment(context, l10n, p),
      ],
    );
  }

  Widget _expenses(BuildContext context, AppLocalizations l10n) {
    final vm = _vm;
    final list = vm.linkableExpenses;
    final error = _error(l10n, vm.feedback, 'expense');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.zakatPlanningLinkExpenseLabel),
        if (error != null) ErrorLine(error),
        if (list.isEmpty) Text(l10n.zakatPlanningNoExpenses),
        RadioGroup<OperationId>(
          groupValue: vm.expenseId,
          onChanged: (id) {
            if (!vm.busy && id != null) vm.update((v) => v.expenseId = id);
          },
          child: Column(
            children: [
              for (final e in list)
                RadioListTile<OperationId>(
                  key: PaymentsKeys.expense(e.operationId),
                  value: e.operationId,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.zakatPlanningDatedAmount(
                      formatDate(context, e.effectiveDate.date),
                      formatMoney(
                        context,
                        Money(
                          e.movements.first.amount.currency,
                          minorUnits: -e.movements.first.amount.minorUnits,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _spendAccounts(AppLocalizations l10n) {
    final vm = _vm;
    final error = _error(l10n, vm.feedback, 'account');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.zakatPlanningLinkAccountLabel),
        if (error != null) ErrorLine(error),
        RadioGroup<AccountId>(
          groupValue: vm.accountId,
          onChanged: (id) {
            if (!vm.busy && id != null) vm.update((v) => v.accountId = id);
          },
          child: Column(
            children: [
              for (final a in vm.spendAccounts)
                RadioListTile<AccountId>(
                  key: PaymentsKeys.account(a.account.id),
                  value: a.account.id,
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.account.name),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _payment(BuildContext context, AppLocalizations l10n, PaymentView p) {
    final vm = _vm;
    final current = p.current;
    final active = [
      for (final a in activeAllocations(p.allocations))
        if (a.paymentId == current.paymentId) a,
    ];
    return Card(
      key: PaymentsKeys.payment(current.paymentId),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.zakatPlanningPaymentLine(
                formatMoney(context, current.amount),
                formatDate(context, current.effectiveDate.date),
              ),
            ),
            if (current.note case final n?) Text(n),
            if (!current.isConfirmed)
              PlanningStatusLine(
                icon: Icons.block,
                text: l10n.zakatPlanningVoided(current.reason ?? ''),
              ),
            if (p.ledger.linkedExpenseVoided)
              PlanningStatusLine(
                icon: Icons.link_off,
                text: l10n.zakatPlanningLinkedVoided,
              )
            else if (p.ledger.reflectedInBalances)
              PlanningStatusLine(
                icon: Icons.link,
                text: l10n.zakatPlanningReflected,
              )
            else
              PlanningStatusLine(
                icon: Icons.info_outline,
                text: l10n.zakatPlanningNotReflected,
              ),
            for (final a in active) _allocationLine(context, l10n, a),
            if (current.isConfirmed)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: PaymentsKeys.allocate(current.paymentId),
                  onPressed: vm.busy
                      ? null
                      : () {
                          _allocation.clear();
                          vm.startAllocation(current.paymentId);
                        },
                  child: Text(l10n.zakatPlanningAllocateAction),
                ),
              ),
            if (vm.allocating == current.paymentId)
              _allocationForm(context, l10n, p),
          ],
        ),
      ),
    );
  }

  Widget _allocationLine(
    BuildContext context,
    AppLocalizations l10n,
    PaymentAllocation a,
  ) {
    final target = _vm.estimates
        .where((e) => e.stored.id == a.snapshotId)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.zakatPlanningAllocationLine(
            formatMoney(context, a.amount),
            target == null
                ? '—'
                : planningDateText(context, target.stored.snapshot.anniversary),
          ),
        ),
        if (a.reviewNote == AllocationReviewNote.advancePayment)
          PlanningStatusLine(
            icon: Icons.help_outline,
            text: l10n.zakatPlanningAllocationAdvance,
          ),
      ],
    );
  }

  Widget _allocationForm(
    BuildContext context,
    AppLocalizations l10n,
    PaymentView p,
  ) {
    final vm = _vm;
    final currency = p.current.amount.currency;
    final targets = vm.targetsFor(currency);
    if (targets.isEmpty) {
      return PlanningStatusLine(
        key: PaymentsKeys.foreign,
        icon: Icons.info_outline,
        text: vm.hasEstimates
            ? l10n.zakatPlanningForeignCurrency(currency.code)
            : l10n.zakatPlanningNoEstimateToAllocate,
      );
    }
    final f = vm.allocationFeedback;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          l10n.zakatPlanningAllocateHeading(
            formatMoney(context, p.current.amount),
          ),
        ),
        FeedbackList(
          f.generalMessages(
            l10n,
            shownFields: const {
              'amount',
              'snapshotId',
              'advancePaymentConfirmation',
            },
          ),
        ),
        if (_error(l10n, f, 'snapshotId') case final e?) ErrorLine(e),
        RadioGroup<String>(
          groupValue: vm.targetId,
          onChanged: (id) {
            if (!vm.busy && id != null) {
              vm.update((v) {
                v.targetId = id;
                v.confirmAdvance = false;
              });
            }
          },
          child: Column(
            children: [
              for (final t in targets)
                RadioListTile<String>(
                  key: PaymentsKeys.target(t.stored.id),
                  value: t.stored.id,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.zakatPlanningEstimateFor(
                      planningDateText(context, t.stored.snapshot.anniversary),
                    ),
                  ),
                  subtitle: Text(
                    [
                      l10n.zakatPlanningAllocated(
                        formatMoney(context, t.allocations.allocatedTotal),
                      ),
                      if (t.allocations.remainingAfterYourAllocations
                          case final r?)
                        l10n.zakatPlanningRemaining(formatMoney(context, r)),
                    ].join('\n'),
                  ),
                ),
            ],
          ),
        ),
        PrivateTextField(
          key: PaymentsKeys.allocationAmount,
          controller: _allocation,
          enabled: !vm.busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.zakatPlanningAllocationAmountLabel,
            suffixText: currency.code,
            errorText: _error(l10n, f, 'amount'),
          ),
          onChanged: (t) => vm.update((v) => v.allocationText = t),
        ),
        if (vm.isAdvance) ...[
          PlanningStatusLine(
            icon: Icons.warning_amber_outlined,
            text: l10n.zakatPlanningAdvanceNote,
          ),
          CheckboxListTile(
            key: PaymentsKeys.advance,
            value: vm.confirmAdvance,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l10n.zakatPlanningAdvanceConfirm),
            onChanged: vm.busy
                ? null
                : (v) => vm.update((m) => m.confirmAdvance = v ?? false),
          ),
          if (f.fields.containsKey('advancePaymentConfirmation'))
            ErrorLine(l10n.zakatPlanningAdvanceRequired),
        ],
        FilledButton(
          key: PaymentsKeys.saveAllocation,
          onPressed: vm.busy
              ? null
              : () => whenSubmissionAllowed(context, vm.allocate),
          child: Text(l10n.zakatPlanningSaveAllocationAction),
        ),
      ],
    );
  }
}
