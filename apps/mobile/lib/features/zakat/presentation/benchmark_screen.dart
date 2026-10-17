/// Benchmark gold price entry and history (004 T018, story 1; FR-004,
/// FR-006; NIS-03 to NIS-06).
///
/// A price needs a date (typed, with Buddhist-era and ambiguous readings
/// confirmed by the user), a quote unit, a positive THB price and a
/// source. The derived nisab threshold is shown before saving, and the
/// screen warns that an ornament quote is not a bar quote. Corrections
/// replace or retire a price with a reason; the history keeps every
/// record. A retry of the same submission reuses its command ID.
library;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/date_confirmation.dart';
import '../../ledger/presentation/issue_text.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../../ledger/presentation/private_text_field.dart';
import '../application/benchmark_records.dart';
import '../application/planning_commands.dart';
import '../application/planning_service.dart';
import 'planning_scaffold.dart';
import 'planning_text.dart';
import 'planning_view_models.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class BenchmarkKeys {
  static const price = ValueKey<String>('benchmark-price');
  static const source = ValueKey<String>('benchmark-source');
  static const reason = ValueKey<String>('benchmark-reason');
  static const save = ValueKey<String>('benchmark-save');
  static const preview = ValueKey<String>('benchmark-preview');
  static const ornament = ValueKey<String>('benchmark-ornament');
  static const cancelReplace = ValueKey<String>('benchmark-cancel-replace');

  static ValueKey<String> unit(BenchmarkUnitCode u) =>
      ValueKey<String>('benchmark-unit-${u.name}');

  static ValueKey<String> record(String id) =>
      ValueKey<String>('benchmark-record-$id');

  static ValueKey<String> replace(String id) =>
      ValueKey<String>('benchmark-replace-$id');

  static ValueKey<String> retire(String id) =>
      ValueKey<String>('benchmark-retire-$id');
}

String unitText(AppLocalizations l10n, BenchmarkUnitCode unit) =>
    switch (unit) {
      BenchmarkUnitCode.fineGram => l10n.zakatPlanningUnitFineGram,
      BenchmarkUnitCode.thaiBar965 => l10n.zakatPlanningUnitThaiBar,
    };

String unitShortText(AppLocalizations l10n, BenchmarkUnitCode unit) =>
    switch (unit) {
      BenchmarkUnitCode.fineGram => l10n.zakatPlanningUnitShortFineGram,
      BenchmarkUnitCode.thaiBar965 => l10n.zakatPlanningUnitShortThaiBar,
    };

class BenchmarkViewModel extends ChangeNotifier {
  BenchmarkViewModel({required this._planning, required this._clock})
    : _ids = PlanningCommandIds(_planning.newId) {
    _priceId = _planning.newId();
  }

  final ZakatPlanningService _planning;
  final Clock _clock;
  final PlanningCommandIds _ids;
  late String _priceId;
  bool _disposed = false;

  List<BenchmarkPriceView> prices = const [];
  int? _revision;
  bool loading = true;
  PlanningUnavailableCode? unavailable;
  bool busy = false;
  bool saved = false;
  PlanningFeedback feedback = const PlanningFeedback();

  /// The form.
  DateTextState dateText = const DateTextState();
  BenchmarkUnitCode? unit;
  String priceText = '';
  String source = '';
  String reason = '';

  /// The active record being replaced, if any.
  BenchmarkPriceView? replacing;

  CalendarDate get today => _clock.today();

  CalendarDate? get date => dateText.confirmed?.date;

  bool get futureDate => date?.isAfter(today) ?? false;

  /// The threshold the entered price gives on its date (003 rule).
  Money? get preview => futureDate
      ? null
      : thresholdPreview(
          date: date,
          unit: unit,
          priceText: priceText,
          policy: _planning.policy,
        );

  /// Why a replaced record was replaced: the replacement's reason.
  String? replacementReasonOf(BenchmarkPriceView view) {
    for (final p in prices) {
      if (p.stored.record.id == view.replacedById) {
        return p.stored.replacementReason;
      }
    }
    return null;
  }

  Future<void> load() async {
    loading = true;
    _notify();
    final list = await _planning.listBenchmarkPrices();
    final revision = await _planning.currentPlanningRevision();
    switch ((list, revision)) {
      case (PlanningAvailable(:final value), PlanningAvailable(value: final r)):
        prices = value;
        _revision = r;
        unavailable = null;
      case (PlanningUnavailable(:final code), _):
      case (_, PlanningUnavailable(:final code)):
        unavailable = code;
    }
    loading = false;
    _notify();
  }

  void update(void Function(BenchmarkViewModel vm) change) {
    change(this);
    saved = false;
    _notify();
  }

  void startReplace(BenchmarkPriceView view) {
    replacing = view;
    unit = view.stored.record.unitCode;
    reason = '';
    saved = false;
    feedback = const PlanningFeedback();
    _notify();
  }

  void cancelReplace() {
    replacing = null;
    reason = '';
    _notify();
  }

  Future<bool> save() async {
    final revision = _revision;
    if (busy || revision == null) return false;
    final errors = <String, FieldErrorCode>{
      if (date == null) 'priceDate': FieldErrorCode.required,
      if (futureDate) 'priceDate': FieldErrorCode.invalidDate,
      if (unit == null) 'unit': FieldErrorCode.required,
      if (priceText.trim().isEmpty) 'price': FieldErrorCode.required,
      if (source.trim().isEmpty) 'source': FieldErrorCode.required,
      if (replacing != null && reason.trim().isEmpty)
        'reason': FieldErrorCode.required,
    };
    if (errors.isNotEmpty) {
      feedback = PlanningFeedback(fields: errors);
      _notify();
      return false;
    }
    final replaced = replacing;
    final PlanningPayload payload = replaced == null
        ? RecordBenchmarkPricePayload(
            priceId: _priceId,
            priceDate: date,
            priceText: priceText.trim(),
            unit: unit,
            source: source.trim(),
          )
        : ReplaceBenchmarkPricePayload(
            priceId: _priceId,
            replacesId: replaced.stored.record.id,
            reason: reason.trim(),
            priceDate: date,
            priceText: priceText.trim(),
            unit: unit,
            source: source.trim(),
          );
    busy = true;
    feedback = const PlanningFeedback();
    _notify();
    try {
      final result = await _planning.submit(
        PlanningCommand(
          id: _ids.forPayload('price', payload),
          expectedPlanningRevision: revision,
          payload: payload,
        ),
      );
      if (result is PlanningCommitted || result is PlanningAlreadyCommitted) {
        _ids.clear('price');
        _priceId = _planning.newId();
        replacing = null;
        reason = '';
        saved = true;
        await load();
        return true;
      }
      feedback = PlanningFeedback.fromResult(result);
      if (feedback.isStale) await load();
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<bool> retire(BenchmarkPriceView view, String why) async {
    final revision = _revision;
    if (busy || revision == null) return false;
    final payload = RetireBenchmarkPricePayload(
      priceId: view.stored.record.id,
      reason: why,
    );
    busy = true;
    _notify();
    try {
      final result = await _planning.submit(
        PlanningCommand(
          id: _ids.forPayload('retire', payload),
          expectedPlanningRevision: revision,
          payload: payload,
        ),
      );
      feedback = PlanningFeedback.fromResult(result);
      if (result is PlanningCommitted || result is PlanningAlreadyCommitted) {
        _ids.clear('retire');
        await load();
        return true;
      }
      if (feedback.isStale) await load();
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

class BenchmarkScreen extends StatefulWidget {
  const BenchmarkScreen({
    super.key,
    required this.planning,
    required this.clock,
  });

  final ZakatPlanningService planning;
  final Clock clock;

  @override
  State<BenchmarkScreen> createState() => _BenchmarkScreenState();
}

class _BenchmarkScreenState extends State<BenchmarkScreen> {
  late final BenchmarkViewModel _vm = BenchmarkViewModel(
    planning: widget.planning,
    clock: widget.clock,
  )..load();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _source = TextEditingController();
  final TextEditingController _reason = TextEditingController();

  /// A new key resets the date field after a save.
  int _dateGeneration = 0;

  @override
  void dispose() {
    _vm.dispose();
    _price.dispose();
    _source.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() => whenSubmissionAllowed(context, () async {
    final ok = await _vm.save();
    if (ok) {
      _price.clear();
      _source.clear();
      _reason.clear();
      setState(() {
        _dateGeneration++;
        _vm.dateText = const DateTextState();
        _vm.priceText = '';
        _vm.source = '';
        _vm.unit = null;
      });
    }
    return ok;
  });

  Future<void> _retire(BenchmarkPriceView view) async {
    final l10n = AppLocalizations.of(context);
    final reason = await askReason(
      context,
      title: l10n.zakatPlanningRetireTitle,
      body: l10n.zakatPlanningRetireBody,
      action: l10n.zakatPlanningRetireAction,
    );
    if (reason == null || !mounted) return;
    await whenSubmissionAllowed(context, () => _vm.retire(view, reason));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PlanningScaffold(
      title: l10n.zakatPlanningPricesTitle,
      policyId: widget.planning.policy.id,
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _body(context, l10n),
      ),
    );
  }

  String? _error(AppLocalizations l10n, String field) {
    final code = _vm.feedback.fields[field];
    if (code == null) return null;
    if (field == 'priceDate' && code == FieldErrorCode.invalidDate) {
      return _vm.futureDate
          ? l10n.zakatPlanningPriceFutureDate
          : l10n.zakatPlanningPriceDateInvalid;
    }
    if (field == 'unit' && code == FieldErrorCode.required) {
      return l10n.zakatPlanningUnitRequired;
    }
    if (field == 'reason' && code == FieldErrorCode.required) {
      return l10n.zakatPlanningReasonRequired;
    }
    return fieldErrorText(l10n, code);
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
    if (vm.loading && vm.prices.isEmpty) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l10n.loading),
      );
    }
    final preview = vm.preview;
    final replacing = vm.replacing;
    final dateError = _error(l10n, 'priceDate');
    final unitError = _error(l10n, 'unit');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.zakatPlanningPricesIntro),
        const SizedBox(height: 12),
        SectionHeading(
          replacing == null
              ? l10n.zakatPlanningPriceNewHeading
              : l10n.zakatPlanningPriceReplaceHeading(
                  formatDate(context, replacing.stored.record.priceDate),
                ),
        ),
        FeedbackList(
          vm.feedback.generalMessages(
            l10n,
            shownFields: const {
              'priceDate',
              'unit',
              'price',
              'source',
              'reason',
            },
          ),
        ),
        if (vm.saved) Text(l10n.zakatPlanningSaved),
        DateTextField(
          key: ValueKey<int>(_dateGeneration),
          state: vm.dateText,
          enabled: !vm.busy,
          onChanged: (s) => vm.update((v) => v.dateText = s),
        ),
        if (dateError != null) ErrorLine(dateError),
        const SizedBox(height: 8),
        Text(l10n.zakatPlanningPriceUnitHeading),
        if (unitError != null) ErrorLine(unitError),
        RadioGroup<BenchmarkUnitCode>(
          groupValue: vm.unit,
          onChanged: (u) {
            if (!vm.busy && u != null) vm.update((v) => v.unit = u);
          },
          child: Column(
            children: [
              for (final u in BenchmarkUnitCode.values)
                RadioListTile<BenchmarkUnitCode>(
                  key: BenchmarkKeys.unit(u),
                  value: u,
                  enabled: !vm.busy,
                  contentPadding: EdgeInsets.zero,
                  title: Text(unitText(l10n, u)),
                ),
            ],
          ),
        ),
        PlanningStatusLine(
          key: BenchmarkKeys.ornament,
          icon: Icons.warning_amber_outlined,
          text: l10n.zakatPlanningOrnamentWarning,
        ),
        PrivateTextField(
          key: BenchmarkKeys.price,
          controller: _price,
          enabled: !vm.busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.zakatPlanningPriceLabel,
            suffixText: 'THB',
            errorText: _error(l10n, 'price'),
          ),
          onChanged: (t) => vm.update((v) => v.priceText = t),
        ),
        PrivateTextField(
          key: BenchmarkKeys.source,
          controller: _source,
          enabled: !vm.busy,
          decoration: InputDecoration(
            labelText: l10n.zakatPlanningPriceSourceLabel,
            errorText: _error(l10n, 'source'),
          ),
          onChanged: (t) => vm.update((v) => v.source = t),
        ),
        if (replacing != null)
          PrivateTextField(
            key: BenchmarkKeys.reason,
            controller: _reason,
            enabled: !vm.busy,
            decoration: InputDecoration(
              labelText: l10n.zakatPlanningReasonLabel,
              errorText: _error(l10n, 'reason'),
            ),
            onChanged: (t) => vm.update((v) => v.reason = t),
          ),
        if (preview != null && vm.date != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                l10n.zakatPlanningThresholdPreview(
                  formatDate(context, vm.date!),
                  formatMoney(context, preview),
                ),
                key: BenchmarkKeys.preview,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton(
          key: BenchmarkKeys.save,
          onPressed: vm.busy ? null : _save,
          child: Text(
            replacing == null
                ? l10n.zakatPlanningSavePriceAction
                : l10n.zakatPlanningReplaceAction,
          ),
        ),
        if (replacing != null)
          TextButton(
            key: BenchmarkKeys.cancelReplace,
            onPressed: vm.busy ? null : vm.cancelReplace,
            child: Text(l10n.zakatPlanningCancelAction),
          ),
        const SizedBox(height: 16),
        SectionHeading(l10n.zakatPlanningPriceHistoryHeading),
        if (vm.prices.isEmpty) Text(l10n.zakatPlanningNoPrices),
        for (final p in vm.prices) _record(context, l10n, p),
      ],
    );
  }

  Widget _record(
    BuildContext context,
    AppLocalizations l10n,
    BenchmarkPriceView view,
  ) {
    final record = view.stored.record;
    final active = view.status == BenchmarkRecordStatus.active;
    return Card(
      key: BenchmarkKeys.record(record.id),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.zakatPlanningPriceLine(
                formatDate(context, record.priceDate),
                formatMoney(context, record.price),
                unitShortText(l10n, record.unitCode),
              ),
            ),
            Text(l10n.zakatPlanningPriceSource(record.source)),
            PlanningStatusLine(
              icon: switch (view.status) {
                BenchmarkRecordStatus.active => Icons.check_circle_outline,
                BenchmarkRecordStatus.replaced => Icons.swap_horiz,
                BenchmarkRecordStatus.retired => Icons.block,
              },
              text: switch (view.status) {
                BenchmarkRecordStatus.active => l10n.zakatPlanningInUse,
                BenchmarkRecordStatus.replaced => l10n.zakatPlanningReplaced(
                  _vm.replacementReasonOf(view) ?? '',
                ),
                BenchmarkRecordStatus.retired => l10n.zakatPlanningRetired(
                  view.retirementReason ?? '',
                ),
              },
            ),
            if (active)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    key: BenchmarkKeys.replace(record.id),
                    onPressed: _vm.busy ? null : () => _vm.startReplace(view),
                    child: Text(l10n.zakatPlanningReplaceAction),
                  ),
                  OutlinedButton(
                    key: BenchmarkKeys.retire(record.id),
                    onPressed: _vm.busy ? null : () => _retire(view),
                    child: Text(l10n.zakatPlanningRetireAction),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
