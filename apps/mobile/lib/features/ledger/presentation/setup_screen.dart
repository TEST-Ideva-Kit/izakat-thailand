/// Personal setup: the prototype and local-storage explanation, the user's
/// accounts with owned balances and selection choices, and adding accounts.
/// No registration and no verification path: nothing is checked with a
/// bank, fund or broker.
library;

import 'package:flutter/material.dart';

import '../../../core/time/effective_date.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ledger_service.dart';
import '../application/ports.dart';
import '../domain/accounts.dart';
import '../domain/ledger_models.dart';
import 'ledger_format.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class SetupKeys {
  static const addAccount = ValueKey<String>('setup-add-account');

  static ValueKey<String> account(AccountId id) =>
      ValueKey<String>('setup-account-${id.value}');
  static ValueKey<String> details(AccountId id) =>
      ValueKey<String>('setup-details-${id.value}');
}

class SetupViewModel extends ChangeNotifier {
  SetupViewModel({required this._service, required this._clock});

  final LedgerService _service;
  final Clock _clock;

  /// The user's local date, read when needed (it changes at midnight).
  CalendarDate get today => _clock.today();

  /// Accounts with owned balance and selection value as of [today].
  List<AccountView> rows = const [];
  bool loading = true;
  bool unavailable = false;
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    _notify();
    try {
      final view = await _service.readLedgerView(asOf: today);
      rows = view.accounts.toList()
        ..sort((a, b) => a.account.name.compareTo(b.account.name));
      unavailable = false;
    } on LedgerStoreUnavailable {
      rows = const [];
      unavailable = true;
    } finally {
      loading = false;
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

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.service,
    required this.clock,
    required this.onAddAccount,
    required this.onEditSelection,
    this.onAccountDetails,
  });

  final LedgerService service;
  final Clock clock;

  /// Opens the new-account screen; completes when it closes.
  final Future<void> Function() onAddAccount;

  /// Opens the selection editor of an account; completes when it closes.
  final Future<void> Function(AccountId id) onEditSelection;

  /// Opens an account's details (changes, archive, ownership).
  final Future<void> Function(AccountId id)? onAccountDetails;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final SetupViewModel _setup = SetupViewModel(
    service: widget.service,
    clock: widget.clock,
  )..load();

  @override
  void dispose() {
    _setup.dispose();
    super.dispose();
  }

  Future<void> _then(Future<void> navigation) async {
    await navigation;
    if (mounted) await _setup.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.setupTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _setup,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SetupExplanation(),
                    const SizedBox(height: 16),
                    SectionHeading(l10n.setupAccountsHeading),
                    ..._accounts(context, l10n),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      key: SetupKeys.addAccount,
                      onPressed: _setup.unavailable
                          ? null
                          : () => _then(widget.onAddAccount()),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.addAccountAction),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _accounts(BuildContext context, AppLocalizations l10n) {
    if (_setup.loading && _setup.rows.isEmpty) {
      return [
        Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading)),
      ];
    }
    if (_setup.unavailable) return [ErrorLine(l10n.storageReadFailed)];
    if (_setup.rows.isEmpty) return [Text(l10n.setupEmpty)];
    return [
      for (final row in _setup.rows)
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                key: SetupKeys.account(row.account.id),
                title: Text(row.account.name),
                subtitle: Text(
                  [
                    accountTypeText(l10n, row.account.type),
                    if (row.account.archived) l10n.setupArchived,
                    ?describeInvestment(l10n, row.account),
                    l10n.ownedBalanceText(balanceText(context, row.balance)),
                    selectionValueText(context, row.selectionValue),
                  ].join('\n'),
                ),
                trailing: const ExcludeSemantics(
                  child: Icon(Icons.chevron_right),
                ),
                onTap: () => _then(widget.onEditSelection(row.account.id)),
              ),
              if (widget.onAccountDetails case final open?)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    key: SetupKeys.details(row.account.id),
                    onPressed: () => _then(open(row.account.id)),
                    child: Text(l10n.accountDetailsAction),
                  ),
                ),
            ],
          ),
        ),
    ];
  }
}

/// The investment kind and ticker, labelled as unverified descriptions.
String? describeInvestment(AppLocalizations l10n, Account account) {
  final parts = [?account.investmentSubtype, ?account.tickerLabel];
  return parts.isEmpty ? null : l10n.investmentDescription(parts.join(' · '));
}

/// Synthetic-prototype, local-storage and no-verification explanation.
class SetupExplanation extends StatelessWidget {
  const SetupExplanation({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.prototypeNotice),
            const SizedBox(height: 8),
            Text(l10n.localStorageNotice),
            const SizedBox(height: 8),
            Text(l10n.setupNoVerification),
          ],
        ),
      ),
    );
  }
}
