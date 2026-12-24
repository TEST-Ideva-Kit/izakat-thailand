/// Quick entry (009 US2): calculator keypad, category icon grid, account,
/// date and note; one tap saves one ledger command through
/// `LedgerService.submit`. Tags stay in the note.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/money/currency_registry.dart';
import '../../../core/money/money.dart';
import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../ledger/application/ledger_service.dart';
import '../../ledger/application/ports.dart';
import '../../ledger/data/draft_repository.dart';
import '../../ledger/data/ledger_queries.dart';
import '../../ledger/domain/accounts.dart';
import '../../ledger/domain/entries.dart';
import '../../ledger/domain/ledger_command.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/issue_text.dart';
import '../../ledger/presentation/ledger_format.dart';
import '../../ledger/presentation/private_text_field.dart';
import '../application/day_groups.dart';
import '../application/keypad.dart';
import '../application/tags.dart';
import 'category_style.dart';

abstract final class QuickEntryKeys {
  static const amount = ValueKey<String>('quick-amount');
  static const save = ValueKey<String>('quick-save');
  static const note = ValueKey<String>('quick-note');
  static const tag = ValueKey<String>('quick-tag');
  static ValueKey<String> tagChip(String t) => ValueKey<String>('quick-tag-$t');
  static const income = ValueKey<String>('quick-income');
  static const transfer = ValueKey<String>('quick-transfer');
  static const date = ValueKey<String>('quick-date');
  static ValueKey<String> key(String k) => ValueKey<String>('quick-key-$k');
  static ValueKey<String> category(String id) =>
      ValueKey<String>('quick-category-$id');
  static ValueKey<String> account(AccountId id) =>
      ValueKey<String>('quick-account-${id.value}');
}

final Currency _thb = CurrencyRegistry.bundled.lookup('THB')!;

/// The category of the newest earlier entry whose note matches [note]
/// (case, spacing and tags ignored), from [history] in any order.
String? suggestCategory(Iterable<OperationRevision> history, String note) {
  final wanted = _normal(noteText(note) ?? '');
  if (wanted.isEmpty) return null;
  OperationRevision? best;
  for (final e in history) {
    if (e.categoryId == null || _normal(noteText(e.note) ?? '') != wanted) {
      continue;
    }
    if (best == null || e.recordedAtUtc.isAfter(best.recordedAtUtc)) best = e;
  }
  return best?.categoryId;
}

String _normal(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

class QuickEntryScreen extends StatefulWidget {
  const QuickEntryScreen({
    super.key,
    required this.service,
    required this.clock,
    this.onTransfer,
    this.onAddAccount,
    this.onDetailed,
  });

  final LedgerService service;
  final Clock clock;

  /// Opens the existing transfer editor (own-account transfers).
  final VoidCallback? onTransfer;
  final Future<void> Function()? onAddAccount;
  final VoidCallback? onDetailed;

  @override
  State<QuickEntryScreen> createState() => _QuickEntryScreenState();
}

class _QuickEntryScreenState extends State<QuickEntryScreen> {
  final _note = TextEditingController();
  final _tag = TextEditingController();
  final List<String> _tags = [];
  late CommandId _commandId = CommandId(widget.service.newId());
  late CalendarDate _date = widget.clock.today();
  RoutineEntryType _type = RoutineEntryType.expense;
  String _expression = '';
  List<Account> _accounts = const [];
  List<CategoryLabel> _categories = const [];
  List<OperationRevision> _history = const [];
  LedgerRevision? _seen;
  AccountId? _account;
  String? _category;
  bool _categoryChosen = false;
  bool _suggested = false;
  bool _saving = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    await Future<void>.value();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    try {
      var categories = await widget.service.listCategories();
      final missing = builtInCategoryIcons.keys.where(
        (id) => !categories.any((c) => c.id == id),
      );
      if (missing.isNotEmpty) {
        for (final id in missing) {
          await widget.service.saveCategory(
            id: id,
            name: builtInCategoryName(l10n, id),
          );
        }
        categories = await widget.service.listCategories();
      }
      final view = await widget.service.readLedgerView(asOf: _date);
      final page = await widget.service.queryHistory(
        HistoryFilter(from: addDays(_date, -365), newestFirst: true),
        pageSize: 200,
      );
      final lastAccount = await widget.service.readSetting(
        LocalSetting.lastAccountId,
      );
      final lastCategory = await widget.service.readSetting(
        LocalSetting.lastCategoryId,
      );
      if (!mounted) return;
      setState(() {
        _seen = view.revision;
        _accounts = [
          for (final a in view.routineAccounts)
            if (a.account.currency.code == _thb.code) a.account,
        ];
        final active = {
          for (final c in categories)
            if (!c.archived) c.id: c,
        };
        _categories = [
          for (final id in builtInCategoryIcons.keys) ?active.remove(id),
          ...active.values,
        ];
        _history = page is HistoryPage ? page.entries : const [];
        _account =
            _accounts.where((a) => a.id.value == lastAccount).firstOrNull?.id ??
            _accounts.firstOrNull?.id;
        if (!_categoryChosen &&
            lastCategory != 'cat-salary' &&
            _categories.any((c) => c.id == lastCategory)) {
          _category = lastCategory;
        }
        _loading = false;
      });
    } on LedgerStoreUnavailable {
      if (mounted) setState(() => _error = 'unavailable');
    }
  }

  void _press(String key) => setState(() {
    _expression = keypadPress(_expression, key);
    _error = null;
  });

  void _onNoteChanged(String note) {
    if (_categoryChosen) return;
    final suggestion = suggestCategory(_history, note);
    if (suggestion != null &&
        suggestion != _category &&
        _categories.any((c) => c.id == suggestion)) {
      setState(() {
        _category = suggestion;
        _suggested = true;
      });
    }
  }

  void _addTag(String input) {
    final tag = normalTag(input);
    _tag.clear();
    if (tag == null || _tags.contains(tag)) return;
    setState(() => _tags.add(tag));
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final minor = keypadValue(_expression);
    if (minor == null) {
      setState(() => _error = l10n.dailyEntryNeedAmount);
      return;
    }
    final account = _account;
    if (account == null) {
      setState(() => _error = l10n.dailyEntryNeedAccount);
      return;
    }
    setState(() => _saving = true);
    if (_tag.text.isNotEmpty) _addTag(_tag.text);
    final note = composeNote(_note.text, _tags) ?? '';
    final result = await _submit(account, minor, note);
    if (!mounted) return;
    switch (result) {
      case Committed() || AlreadyCommitted():
        await widget.service.writeSetting(
          LocalSetting.lastAccountId,
          account.value,
        );
        if (_category case final category?) {
          await widget.service.writeSetting(
            LocalSetting.lastCategoryId,
            category,
          );
        }
        if (!mounted) return;
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.dailyEntrySaved)));
        Navigator.of(context).maybePop();
      case Conflict():
        // A newer ledger: read it and let the user save again.
        final view = await widget.service.readLedgerView(asOf: _date);
        if (!mounted) return;
        setState(() {
          _seen = view.revision;
          _commandId = CommandId(widget.service.newId());
          _saving = false;
          _error = l10n.dailyEntryFailed;
        });
      default:
        setState(() {
          _saving = false;
          _error = switch (result) {
            NeedsReview(:final issues) when issues.isNotEmpty =>
              reviewIssueText(l10n, issues.first.code),
            ValidationFailed(:final errors) when errors.isNotEmpty =>
              fieldErrorText(l10n, errors.first.code),
            _ => l10n.dailyEntryFailed,
          };
        });
    }
  }

  Future<CommandResult> _submit(AccountId account, int minor, String note) =>
      widget.service.submit(
        LedgerCommand(
          id: _commandId,
          expectedRevision: _seen ?? LedgerRevision.initial,
          payload: EntryPayload(
            type: _type,
            accountId: account,
            amount: Money(_thb, minorUnits: minor),
            effectiveDate: EffectiveDate.dateOnly(
              date: _date,
              timeZoneId: widget.clock.timeZoneId,
              source: DateEvidenceSource.userEntered,
            ),
            categoryId: _category,
            note: note.isEmpty ? null : note,
          ),
        ),
      );

  /// Tags as removable chips, a field to add one, and tags used before.
  Widget _accountChoices(AppLocalizations l10n, bool spending) {
    if (_accounts.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.dailyEntryNoAccounts),
          Wrap(
            spacing: 8,
            children: [
              if (widget.onAddAccount case final add?)
                OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addAccountAction),
                  onPressed: () async {
                    await add();
                    if (mounted) await _load();
                  },
                ),
              if (widget.onDetailed case final detailed?)
                TextButton(onPressed: detailed, child: Text(l10n.fullEntry)),
            ],
          ),
        ],
      );
    }
    final label = spending
        ? l10n.dailyEntryAccount
        : l10n.dailyEntryAccountIncome;
    if (_accounts.length <= 3) {
      return Semantics(
        container: true,
        label: label,
        child: Wrap(
          spacing: 8,
          children: [
            for (final a in _accounts)
              ChoiceChip(
                key: QuickEntryKeys.account(a.id),
                label: Text(a.name),
                avatar: a.id == _account
                    ? null
                    : Icon(switch (a.type) {
                        AccountType.cash => Icons.payments_outlined,
                        AccountType.bank => Icons.account_balance_outlined,
                        AccountType.eWallet =>
                          Icons.account_balance_wallet_outlined,
                        AccountType.investment => Icons.trending_up,
                      }, size: 18),
                selected: a.id == _account,
                onSelected: (_) => setState(() => _account = a.id),
              ),
          ],
        ),
      );
    }
    return DropdownButton<AccountId>(
      isExpanded: true,
      value: _account,
      hint: Text(label),
      focusColor: Theme.of(context).colorScheme.primaryContainer,
      selectedItemBuilder: (context) => [
        for (final a in _accounts)
          Align(
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                const Icon(Icons.account_balance_wallet_outlined, size: 18),
                const SizedBox(width: 8),
                Flexible(child: Text(a.name, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
      ],
      items: [
        for (final a in _accounts)
          DropdownMenuItem(
            key: QuickEntryKeys.account(a.id),
            value: a.id,
            child: Text(a.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (id) {
        if (id != null) setState(() => _account = id);
      },
    );
  }

  Widget _tagsField(AppLocalizations l10n) {
    final newestFirst = _history.toList()
      ..sort((a, b) => b.recordedAtUtc.compareTo(a.recordedAtUtc));
    final recent = recentTags([
      for (final e in newestFirst) e.note,
    ], limit: 6).where((t) => !_tags.contains(t));
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final t in _tags)
          InputChip(
            key: QuickEntryKeys.tagChip(t),
            label: Text(tagLabel(t)),
            deleteButtonTooltipMessage: l10n.dailyRemoveTag(t),
            onDeleted: () => setState(() => _tags.remove(t)),
          ),
        for (final t in recent)
          ActionChip(
            tooltip: l10n.dailyTag(t),
            avatar: const Icon(Icons.add, size: 16),
            label: Text(tagLabel(t)),
            onPressed: () => _addTag(t),
          ),
        SizedBox(
          width: 204,
          child: Row(
            children: [
              Expanded(
                child: PrivateTextField(
                  key: QuickEntryKeys.tag,
                  controller: _tag,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.dailyEntryAddTag,
                    prefixIcon: const Icon(Icons.sell_outlined),
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.dailyEntryAddTag,
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => _addTag(_tag.text),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final today = widget.clock.today();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_date.year, _date.month, _date.day),
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (picked != null) {
      setState(
        () => _date = CalendarDate(picked.year, picked.month, picked.day),
      );
    }
  }

  @override
  void dispose() {
    _note.dispose();
    _tag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final minor = keypadValue(_expression);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final spending = _type == RoutineEntryType.expense;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dailyEntryTitle)),
      body: SafeArea(
        child: _loading
            ? Center(
                child: _error != null
                    ? Text(l10n.storageReadFailed)
                    : CircularProgressIndicator(semanticsLabel: l10n.loading),
              )
            : LayoutBuilder(
                builder: (context, box) {
                  final inline = box.maxHeight < 440;
                  final keypad = _Keypad(
                    onKey: _press,
                    onSave: _saving || _accounts.isEmpty ? null : _save,
                  );
                  return Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SegmentedButton<int>(
                                showSelectedIcon: false,
                                style: SegmentedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                ),
                                segments: [
                                  ButtonSegment(
                                    value: 0,
                                    label: Text(l10n.dailyEntrySpending),
                                  ),
                                  ButtonSegment(
                                    value: 1,
                                    label: Text(
                                      l10n.dailyEntryIncome,
                                      key: QuickEntryKeys.income,
                                    ),
                                  ),
                                  if (widget.onTransfer != null)
                                    ButtonSegment(
                                      value: 2,
                                      label: Text(
                                        l10n.dailyEntryTransfer,
                                        key: QuickEntryKeys.transfer,
                                      ),
                                    ),
                                ],
                                selected: {spending ? 0 : 1},
                                onSelectionChanged: (s) {
                                  if (s.first == 2) return widget.onTransfer!();
                                  setState(() {
                                    _type = s.first == 0
                                        ? RoutineEntryType.expense
                                        : RoutineEntryType.income;
                                    _category = null;
                                    _categoryChosen = false;
                                    _suggested = false;
                                  });
                                },
                              ),
                              const SizedBox(height: 12),
                              Semantics(
                                label: l10n.dailyEntryAmountLabel,
                                liveRegion: true,
                                child: Container(
                                  key: QuickEntryKeys.amount,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color:
                                        theme.colorScheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.card,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      if (_expression.isNotEmpty &&
                                          _expression.contains(
                                            RegExp('[+−×÷]'),
                                          ))
                                        Text(
                                          _expression,
                                          style: const TextStyle(
                                            color: AppColors.secondaryText,
                                          ),
                                        ),
                                      Text(
                                        minor == null
                                            ? (_expression.isEmpty
                                                  ? l10n.dailyEntryAmountHint
                                                  : _expression)
                                            : formatMoney(
                                                context,
                                                Money(_thb, minorUnits: minor),
                                              ),
                                        textAlign: TextAlign.end,
                                        style:
                                            minor == null && _expression.isEmpty
                                            ? const TextStyle(
                                                color: AppColors.secondaryText,
                                              )
                                            : theme.textTheme.headlineMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                    color: spending
                                                        ? AppColors.spending
                                                        : AppColors.income,
                                                  ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              _accountChoices(l10n, spending),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    l10n.dailyEntryCategory,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  TextButton.icon(
                                    key: QuickEntryKeys.date,
                                    icon: const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 17,
                                    ),
                                    label: Text(formatDate(context, _date)),
                                    onPressed: _pickDate,
                                  ),
                                ],
                              ),
                              if (_suggested)
                                Text(
                                  l10n.dailyEntrySuggested,
                                  style: theme.textTheme.bodySmall,
                                ),
                              LayoutBuilder(
                                builder: (context, bounds) {
                                  final columns =
                                      (bounds.maxWidth /
                                              MediaQuery.textScalerOf(context)
                                                  .scale(90))
                                          .floor()
                                          .clamp(1, 5);
                                  return Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final c in [
                                        if (!spending)
                                          ..._categories.where(
                                            (c) => c.id == 'cat-salary',
                                          ),
                                        ..._categories.where(
                                          (c) =>
                                              spending || c.id != 'cat-salary',
                                        ),
                                      ])
                                        _CategoryTile(
                                          key: QuickEntryKeys.category(c.id),
                                          width:
                                              (bounds.maxWidth -
                                                  8 * (columns - 1)) /
                                              columns,
                                          label: categoryName(l10n, c),
                                          style: categoryStyle(c.id),
                                          selected: c.id == _category,
                                          onTap: () => setState(() {
                                            _category = _category == c.id
                                                ? null
                                                : c.id;
                                            _categoryChosen = true;
                                            _suggested = false;
                                          }),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              PrivateTextField(
                                key: QuickEntryKeys.note,
                                controller: _note,
                                onChanged: _onNoteChanged,
                                textInputAction: TextInputAction.done,
                                decoration: InputDecoration(
                                  labelText: l10n.dailyEntryNote,
                                  prefixIcon: const Icon(Icons.edit_note),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _tagsField(l10n),
                              if (inline && !keyboard) keypad,
                            ],
                          ),
                        ),
                      ),
                      if (_error != null)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: box.maxHeight * .18,
                          ),
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  _error!,
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (!keyboard && !inline) keypad,
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    super.key,
    required this.label,
    required this.style,
    required this.selected,
    required this.width,
    required this.onTap,
  });

  final String label;
  final CategoryStyle style;
  final bool selected;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      onTap: onTap,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: width,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          decoration: BoxDecoration(
            color: style.tint.withValues(alpha: selected ? 0.45 : 0.18),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.brandText : Colors.transparent,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(style.icon, color: AppColors.text),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.text, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onKey, required this.onSave});

  final ValueChanged<String> onKey;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final themeColors = Theme.of(context).colorScheme;
    final labels = {
      '⌫': l10n.dailyKeyBackspace,
      'C': l10n.dailyKeyClear,
      '+': l10n.dailyKeyPlus,
      '−': l10n.dailyKeyMinus,
      '×': l10n.dailyKeyTimes,
      '÷': l10n.dailyKeyDivide,
      '.': l10n.dailyKeyPoint,
    };
    const rows = [
      ['C', '÷', '×', '⌫'],
      ['7', '8', '9', '−'],
      ['4', '5', '6', '+'],
      ['1', '2', '3', 'save'],
      ['.', '0', '00', 'save'],
    ];
    Widget key(String k) {
      final op = labels.containsKey(k) && k != '.';
      return Padding(
        padding: const EdgeInsets.all(3),
        child: SizedBox(
          height: 48,
          child: OutlinedButton(
            key: QuickEntryKeys.key(k),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              side: BorderSide.none,
              backgroundColor: op
                  ? themeColors.primaryContainer
                  : themeColors.surfaceContainerLow,
              foregroundColor: AppColors.text,
              textStyle: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            onPressed: () {
              if (k == '00') {
                onKey('0');
                onKey('0');
              } else {
                onKey(k);
              }
            },
            child: Semantics(
              label: labels[k],
              excludeSemantics: labels.containsKey(k),
              child: switch (k) {
                '⌫' => const Icon(Icons.backspace_outlined),
                // U+2212 is missing from some fonts and renders as a box.
                '−' => const Icon(Icons.remove),
                _ => Text(k),
              },
            ),
          ),
        ),
      );
    }

    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      height: 5 * 54 + 12,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              children: [
                for (final row in rows)
                  Row(
                    children: [
                      for (final k in row.take(3)) Expanded(child: key(k)),
                    ],
                  ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                for (final row in rows.take(3)) key(row[3]),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: FilledButton(
                      key: QuickEntryKeys.save,
                      onPressed: onSave,
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 48),
                      ),
                      child: Semantics(
                        label: l10n.dailyEntrySave,
                        excludeSemantics: true,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check, size: 24),
                            if (MediaQuery.textScalerOf(context).scale(14) <=
                                18)
                              Text(l10n.dailyEntrySave),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
