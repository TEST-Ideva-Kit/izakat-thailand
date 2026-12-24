// T023: personal setup, supported accounts, owned-share confirmation,
// explicit selection and bounds, in Thai and English, through the real
// service over an in-memory ledger; persistence after an offline relaunch
// over real encrypted storage. Synthetic data only.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/dependencies.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/presentation/account_screen.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/ledger/presentation/selection_editor.dart';
import 'package:mobile/features/ledger/presentation/setup_screen.dart';
import 'package:mobile/features/ledger/presentation/shell_screens.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:path/path.dart' as p;

import 'package:mobile/features/ledger/presentation/private_text_field.dart';

import '../support/presentation_harness.dart';
import '../support/storage_fakes.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _enter(WidgetTester tester, Key key, String text) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.enterText(find.byKey(key), text);
  await tester.pump();
}

/// Fills the new-account form. Omitted values are left untouched.
Future<void> _fill(
  WidgetTester tester, {
  String? name,
  AccountType? type,
  String? currency,
  String? subtype,
  String? ticker,
  String? owned,
  SelectionMode? mode,
  String? specified,
}) async {
  if (name != null) await _enter(tester, AccountFormKeys.name, name);
  if (type != null) await _tap(tester, find.byKey(AccountFormKeys.type(type)));
  if (subtype != null) await _enter(tester, AccountFormKeys.subtype, subtype);
  if (ticker != null) await _enter(tester, AccountFormKeys.ticker, ticker);
  if (currency != null) {
    await _tap(tester, find.byKey(AccountFormKeys.currency(currency)));
  }
  if (owned != null) await _enter(tester, AccountFormKeys.owned, owned);
  if (mode != null) await _tap(tester, find.byKey(AccountFormKeys.mode(mode)));
  if (specified != null) {
    await _enter(tester, AccountFormKeys.specified, specified);
  }
}

Future<void> _save(WidgetTester tester, MemoryLedger ledger, Key key) async {
  await _tap(tester, find.byKey(key));
  await ledger.run(tester, () async {});
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _openAccountForm(
  WidgetTester tester,
  MemoryLedger ledger, {
  Locale locale = const Locale('en'),
  List<Object?>? results,
}) => pumpRoute(
  tester,
  (_) => AccountScreen(service: ledger.service, clock: ledger.clock),
  locale: locale,
  results: results,
);

Future<List<Account>> _accounts(WidgetTester tester, MemoryLedger ledger) =>
    ledger.run(
      tester,
      () async =>
          (await ledger.service.readLedgerView(asOf: ledger.today)).accounts
              .map((a) => a.account)
              .toList(),
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  WidgetController.hitTestWarningShouldBeFatal = true;

  group('setup screen', () {
    for (final locale in const [Locale('en'), Locale('th')]) {
      testWidgets('${locale.languageCode}: explains the synthetic prototype, '
          'local storage and that nothing is verified', (tester) async {
        final l10n = locale.languageCode == 'th' ? th : en;
        final ledger = MemoryLedger();
        await pumpRoute(
          tester,
          (_) => SetupScreen(
            service: ledger.service,
            clock: ledger.clock,
            onAddAccount: () async {},
            onEditSelection: (_) async {},
          ),
          locale: locale,
        );
        await pumpUntil(tester, () => find.text(l10n.setupEmpty).exists);
        expect(find.text(l10n.prototypeNotice), findsOneWidget);
        expect(find.text(l10n.localStorageNotice), findsOneWidget);
        expect(find.text(l10n.setupNoVerification), findsOneWidget);
        // The only action is adding an account: no sign-in, connection or
        // verification path exists.
        expect(find.byType(FilledButton), findsOneWidget);
        expect(find.byType(OutlinedButton), findsNothing);
        expect(find.byType(TextField), findsNothing);
      });
    }

    testWidgets('lists accounts with owned balance, unverified investment '
        'description and selection', (tester) async {
      final ledger = MemoryLedger();
      await ledger.account(
        tester,
        'Cash',
        opening: baht(40000),
        mode: SelectionMode.full,
      );
      await ledger.account(tester, 'No opening yet');
      final edited = <AccountId>[];
      await pumpRoute(
        tester,
        (_) => SetupScreen(
          service: ledger.service,
          clock: ledger.clock,
          onAddAccount: () async {},
          onEditSelection: (id) async => edited.add(id),
        ),
      );
      await pumpUntil(tester, () => find.text('Cash').exists);
      expect(
        find.textContaining(en.ownedBalanceText('40,000.00 THB')),
        findsOneWidget,
      );
      expect(
        find.textContaining(en.selectionStatusFull('40,000.00 THB')),
        findsOneWidget,
      );
      // An unknown balance is explained, never shown as zero.
      expect(
        find.textContaining(en.ownedBalanceText(en.balanceUnknownNoOpening)),
        findsOneWidget,
      );
      final unknownRow = tester.widget<Text>(
        find.textContaining('No opening yet'),
      );
      expect(unknownRow.data, isNot(contains('THB')));
      await _tap(tester, find.text('Cash'));
      expect(edited, hasLength(1));
    });
  });

  group('new account', () {
    for (final locale in const [Locale('en'), Locale('th')]) {
      testWidgets(
        'account fields fit, choices pair up and Save stays fixed in ${locale.languageCode}',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final ledger = MemoryLedger();
          await _openAccountForm(tester, ledger, locale: locale);
          for (final key in [
            AccountFormKeys.name,
            ...AccountType.values.map(AccountFormKeys.type),
            AccountFormKeys.currency('THB'),
            AccountFormKeys.owned,

            AccountFormKeys.save,
          ]) {
            expect(
              find.byKey(key).hitTestable(),
              findsOneWidget,
              reason: key.toString(),
            );
          }
          double top(Key k) => tester.getTopLeft(find.byKey(k)).dy;
          expect(
            top(AccountFormKeys.type(AccountType.cash)),
            top(AccountFormKeys.type(AccountType.bank)),
          );
          expect(
            top(AccountFormKeys.mode(SelectionMode.full)),
            top(AccountFormKeys.mode(SelectionMode.specified)),
          );
          final saveY = top(AccountFormKeys.save);
          await tester.ensureVisible(find.byKey(AccountFormKeys.rationale));
          await tester.pumpAndSettle();
          expect(top(AccountFormKeys.save), saveY);
          expect(
            find.byKey(AccountFormKeys.save).hitTestable(),
            findsOneWidget,
          );
        },
      );
    }
    testWidgets('offers exactly the supported personal account types', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      await _openAccountForm(tester, ledger);
      for (final type in AccountType.values) {
        expect(find.byKey(AccountFormKeys.type(type)), findsOneWidget);
      }
      expect(
        find.byWidgetPredicate((w) => w is RadioListTile<AccountType>),
        findsNWidgets(4),
      );
      // Investment details appear only for investments.
      expect(find.byKey(AccountFormKeys.ticker), findsNothing);
      await _fill(tester, type: AccountType.investment);
      expect(find.byKey(AccountFormKeys.ticker), findsOneWidget);
      expect(find.text(en.investmentDetailsNote), findsOneWidget);
    });

    for (final type in AccountType.values) {
      testWidgets('saves a ${type.name} account with an opening and an '
          'explicit selection', (tester) async {
        final ledger = MemoryLedger();
        final results = <Object?>[];
        await _openAccountForm(tester, ledger, results: results);
        await _fill(
          tester,
          name: 'Synthetic ${type.name}',
          type: type,
          owned: '12,345.67',
          mode: SelectionMode.full,
        );
        await _save(tester, ledger, AccountFormKeys.save);
        expect(results, [true]);
        final accounts = await _accounts(tester, ledger);
        expect(accounts.single.type, type);
        final s = await ledger.snapshot(tester);
        final balance = LedgerReplay.of(s.context)
            .balanceAt(accounts.single.id, ledger.today);
        expect(
          (balance as KnownBalance).amount,
          Money(thb, minorUnits: 1234567),
        );
        expect(
          s.selections[accounts.single.id]!.single.mode,
          SelectionMode.full,
        );
      });
    }

    testWidgets('a retirement-fund kind and ticker are stored as '
        'descriptions only', (tester) async {
      final ledger = MemoryLedger();
      await _openAccountForm(tester, ledger);
      await _fill(
        tester,
        name: 'Synthetic retirement fund',
        type: AccountType.investment,
        subtype: 'Retirement fund (RMF)',
        ticker: 'SYN-RMF-01',
        owned: '120000',
        mode: SelectionMode.undecided,
      );
      await _save(tester, ledger, AccountFormKeys.save);
      final account = (await _accounts(tester, ledger)).single;
      expect(account.investmentSubtype, 'Retirement fund (RMF)');
      expect(account.tickerLabel, 'SYN-RMF-01');

      await pumpRoute(
        tester,
        (_) => SetupScreen(
          service: ledger.service,
          clock: ledger.clock,
          onAddAccount: () async {},
          onEditSelection: (_) async {},
        ),
      );
      await pumpUntil(
        tester,
        () => find.text('Synthetic retirement fund').exists,
      );
      expect(
        find.textContaining(
          en.investmentDescription('Retirement fund (RMF) · SYN-RMF-01'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a shared account needs the derived owned amount to be '
        'confirmed, and posts only the owned share', (tester) async {
      final ledger = MemoryLedger();
      final results = <Object?>[];
      await _openAccountForm(tester, ledger, results: results);
      await _fill(tester, name: 'Joint savings', type: AccountType.bank);
      await _tap(tester, find.byKey(AccountFormKeys.shared));
      await _enter(tester, AccountFormKeys.whole, '100000');
      await _enter(tester, AccountFormKeys.share, '50');
      expect(find.text(en.derivedOwnedText('50,000.00 THB')), findsOneWidget);
      await _fill(tester, mode: SelectionMode.full);

      await _save(tester, ledger, AccountFormKeys.save);
      expect(find.text(en.confirmOwnedRequired), findsOneWidget);
      expect(await _accounts(tester, ledger), isEmpty);

      await _tap(tester, find.byKey(AccountFormKeys.confirmOwned));
      await _save(tester, ledger, AccountFormKeys.save);
      expect(results, [true]);
      final s = await ledger.snapshot(tester);
      final id = s.context.accounts.keys.single;
      expect(
        (LedgerReplay.of(
          s.context,
        ).balanceAt(id, ledger.today) as KnownBalance).amount,
        baht(50000),
      );
      final evidence = s.ownership.values.single;
      expect(evidence.wholeValue, baht(100000));
      expect(evidence.share, Ratio.ints(1, 2));
    });

    testWidgets('a changed share asks for confirmation again and discloses '
        'rounding', (tester) async {
      final ledger = MemoryLedger();
      await _openAccountForm(tester, ledger);
      await _tap(tester, find.byKey(AccountFormKeys.shared));
      await _enter(tester, AccountFormKeys.whole, '100.01');
      await _enter(tester, AccountFormKeys.share, '50');
      expect(find.text(en.derivedOwnedText('50.01 THB')), findsOneWidget);
      expect(find.text(en.derivedRoundedText), findsOneWidget);
      await _tap(tester, find.byKey(AccountFormKeys.confirmOwned));
      await _enter(tester, AccountFormKeys.share, '40');
      final box = tester.widget<CheckboxListTile>(
        find.byKey(AccountFormKeys.confirmOwned),
      );
      expect(box.value, isFalse);
    });

    testWidgets('a selection choice is required; nothing is preselected', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      await _openAccountForm(tester, ledger);
      await _fill(
        tester,
        name: 'Wallet',
        type: AccountType.eWallet,
        owned: '500',
      );
      await _save(tester, ledger, AccountFormKeys.save);
      expect(find.text(en.selectionRequired), findsOneWidget);
      expect(await _accounts(tester, ledger), isEmpty);
    });

    testWidgets('rejects excess precision, signs and specified amounts '
        'above the owned value', (tester) async {
      final ledger = MemoryLedger();
      await _openAccountForm(tester, ledger);
      await _fill(
        tester,
        name: 'Cash',
        type: AccountType.cash,
        owned: '100.123',
        mode: SelectionMode.specified,
        specified: '-5',
      );
      await _save(tester, ledger, AccountFormKeys.save);
      expect(find.text(en.fieldExcessPrecision), findsOneWidget);
      expect(find.text(en.fieldInvalidFormat), findsOneWidget);

      await _fill(tester, owned: '100', specified: '100.01');
      await _save(tester, ledger, AccountFormKeys.save);
      expect(find.text(en.fieldExceedsOwnedBalance), findsOneWidget);
      expect(await _accounts(tester, ledger), isEmpty);

      await _fill(tester, specified: '100');
      await _save(tester, ledger, AccountFormKeys.save);
      final s = await ledger.snapshot(tester);
      expect(s.selections.values.single.single.specifiedAmount, baht(100));
    });

    testWidgets('a double tap saves one account', (tester) async {
      final ledger = MemoryLedger();
      await _openAccountForm(tester, ledger);
      await _fill(
        tester,
        name: 'Cash',
        type: AccountType.cash,
        owned: '1',
        mode: SelectionMode.excluded,
      );
      await tester.ensureVisible(find.byKey(AccountFormKeys.save));
      await tester.tap(find.byKey(AccountFormKeys.save));
      await tester.tap(find.byKey(AccountFormKeys.save), warnIfMissed: false);
      await ledger.run(tester, () async {});
      expect(await _accounts(tester, ledger), hasLength(1));
    });

    testWidgets('labels and errors are announced in Thai', (tester) async {
      final ledger = MemoryLedger();
      final semantics = tester.ensureSemantics();
      await _openAccountForm(tester, ledger, locale: const Locale('th'));
      expect(find.text(th.accountScreenTitle), findsOneWidget);
      expect(find.text(th.accountTypeCash), findsOneWidget);
      expect(
        tester.getSemantics(find.text(th.accountTypeLabel)),
        isSemantics(isHeader: true),
      );
      await _save(tester, ledger, AccountFormKeys.save);
      expect(find.text(th.selectionRequired), findsOneWidget);
      expect(find.text(th.fieldRequired), findsWidgets);
      semantics.dispose();
    });

    testWidgets('keyboard focus starts at the name and follows the form', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      await _openAccountForm(tester, ledger);
      String? focused() {
        final context = FocusManager.instance.primaryFocus?.context;
        if (context == null) return null;
        if (context.findAncestorWidgetOfExactType<PrivateTextField>()?.key
            case final ValueKey<String> key) {
          return key.value;
        }
        if (context.findAncestorWidgetOfExactType<RadioListTile<AccountType>>()
            case final tile?) {
          return 'type:${tile.value.name}';
        }
        return context.widget.runtimeType.toString();
      }

      final order = <String?>[];
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        order.add(focused());
      }
      final nameIndex = order.indexOf(AccountFormKeys.name.value);
      expect(nameIndex, inInclusiveRange(0, 1), reason: '$order');
      expect(
        order[nameIndex + 1],
        'type:${AccountType.cash.name}',
        reason: '$order',
      );
    });
  });

  group('selection editor', () {
    Future<void> openEditor(
      WidgetTester tester,
      MemoryLedger ledger,
      AccountId id, {
      Locale locale = const Locale('en'),
    }) async {
      await pumpRoute(
        tester,
        (_) => SelectionEditorScreen(
          service: ledger.service,
          clock: ledger.clock,
          accountId: id,
        ),
        locale: locale,
      );
      await pumpUntil(
        tester,
        () => find.byKey(SelectionEditorKeys.save).exists,
      );
    }

    testWidgets('a same-day change replaces the choice instead of '
        'conflicting', (tester) async {
      final ledger = MemoryLedger();
      final fund = await ledger.account(
        tester,
        'Fund',
        type: AccountType.investment,
        opening: baht(120000),
        mode: SelectionMode.full,
      );
      await openEditor(tester, ledger, fund);
      expect(
        find.text(en.ownedBalanceOn('Apr 1, 2026', '120,000.00 THB')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.byKey(SelectionEditorKeys.mode(SelectionMode.undecided)),
      );
      await _save(tester, ledger, SelectionEditorKeys.save);
      final s = await ledger.snapshot(tester);
      final value = evaluateSelection(
        history: s.selections[fund]!,
        balance: LedgerReplay.of(s.context).balanceAt(fund, ledger.today),
        asOf: ledger.today,
      );
      expect(value, isA<UndecidedSelection>());
    });

    testWidgets('the service rejects a specified amount above the owned '
        'balance; zero and the full owned value are allowed', (tester) async {
      final ledger = MemoryLedger();
      final cash = await ledger.account(tester, 'Cash', opening: baht(40000));
      await openEditor(tester, ledger, cash);
      await _tap(
        tester,
        find.byKey(SelectionEditorKeys.mode(SelectionMode.specified)),
      );
      expect(
        find.text(en.specifiedBoundsHint('40,000.00 THB')),
        findsOneWidget,
      );
      await _enter(tester, SelectionEditorKeys.specified, '40000.01');
      await _save(tester, ledger, SelectionEditorKeys.save);
      expect(find.text(en.fieldExceedsOwnedBalance), findsOneWidget);

      await _enter(tester, SelectionEditorKeys.specified, '0');
      await _save(tester, ledger, SelectionEditorKeys.save);
      final s = await ledger.snapshot(tester);
      expect(s.selections[cash]!.single.specifiedAmount, Money.zero(thb));
    });

    testWidgets('a locked dataset shows unavailable, never a zero balance', (
      tester,
    ) async {
      final ledger = MemoryLedger();
      final cash = await ledger.account(tester, 'Cash', opening: baht(10));
      ledger.lock();
      await pumpRoute(
        tester,
        (_) => SelectionEditorScreen(
          service: ledger.service,
          clock: ledger.clock,
          accountId: cash,
        ),
      );
      await pumpUntil(tester, () => find.text(en.storageReadFailed).exists);
      expect(find.textContaining('THB'), findsNothing);
    });
  });

  group('large text', () {
    for (final locale in const [Locale('en'), Locale('th')]) {
      for (final scale in const [2.0, 3.2]) {
        testWidgets('${locale.languageCode} at $scale: setup, account form '
            'and selection editor fit a small phone', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          addTearDown(tester.view.reset);
          final ledger = MemoryLedger();
          final fund = await ledger.account(
            tester,
            'Synthetic retirement fund with a long name',
            type: AccountType.investment,
            opening: baht(120000),
            mode: SelectionMode.full,
          );
          await pumpRoute(
            tester,
            (_) => SetupScreen(
              service: ledger.service,
              clock: ledger.clock,
              onAddAccount: () async {},
              onEditSelection: (_) async {},
            ),
            locale: locale,
          );
          await pumpUntil(
            tester,
            () => find.byKey(SetupKeys.account(fund)).exists,
          );
          expect(tester.takeException(), isNull);

          await _openAccountForm(tester, ledger, locale: locale);
          await _fill(
            tester,
            type: AccountType.investment,
            mode: SelectionMode.specified,
          );
          await _tap(tester, find.byKey(AccountFormKeys.shared));
          await _enter(tester, AccountFormKeys.whole, '100.01');
          await _enter(tester, AccountFormKeys.share, '50');
          await _save(tester, ledger, AccountFormKeys.save);
          expect(tester.takeException(), isNull);

          await pumpRoute(
            tester,
            (_) => SelectionEditorScreen(
              service: ledger.service,
              clock: ledger.clock,
              accountId: fund,
            ),
            locale: locale,
          );
          await pumpUntil(
            tester,
            () => find.byKey(SelectionEditorKeys.save).exists,
          );
          await _tap(
            tester,
            find.byKey(SelectionEditorKeys.mode(SelectionMode.specified)),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('real encrypted storage', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('izakat_t023_');
    });

    tearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });

    testWidgets('accounts and choices persist after an offline relaunch', (
      tester,
    ) async {
      final keys = FakeKeyStore(StorageEvents());
      final files = IoDatasetFileSystem(
        Directory(p.join(root.path, IoDatasetFileSystem.directoryName)),
      );
      AppDependencies deps() => AppDependencies.compose(
        lifecycle: StorageLifecycle(
          bootstrap: DatasetBootstrap(files: files, keyStore: keys),
          deletion: DatasetDeletion(files: files, keyStore: keys),
          clock: TestClock(),
        ),
        clock: TestClock(),
        ids: SequentialIds(),
      );
      Future<void> until(bool Function() done) async {
        for (var i = 0; i < 600 && !done(); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          // Advance fake time too, so route transitions complete.
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(done(), isTrue, reason: visibleTexts(tester).join(' | '));
      }

      Future<void> tapReal(Finder finder) async {
        // Let route transitions finish in fake time first.
        await tester.pump(const Duration(milliseconds: 500));
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await tester.pump();
      }

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      var app = deps();
      await tester.pumpWidget(JaiZakatApp(key: UniqueKey(), dependencies: app));
      await until(() => find.byKey(ShellKeys.primaryAction).exists);
      await tapReal(find.byKey(ShellKeys.primaryAction));
      await until(() => find.byKey(OverviewKeys.manageAccounts).exists);
      await tapReal(find.byKey(OverviewKeys.manageAccounts));
      await until(() => find.byKey(SetupKeys.addAccount).exists);
      await tapReal(find.byKey(SetupKeys.addAccount));
      await until(() => find.byKey(AccountFormKeys.name).exists);
      await tester.enterText(
        find.byKey(AccountFormKeys.name),
        'Synthetic cash',
      );
      await tapReal(find.byKey(AccountFormKeys.type(AccountType.cash)));
      await tester.ensureVisible(find.byKey(AccountFormKeys.owned));
      await tester.enterText(find.byKey(AccountFormKeys.owned), '40000');
      await tapReal(find.byKey(AccountFormKeys.mode(SelectionMode.full)));
      await tapReal(find.byKey(AccountFormKeys.save));
      await until(() => !find.byType(AccountScreen).exists);
      await until(() => find.widgetWithText(ListTile, 'Synthetic cash').exists);

      // Offline cold relaunch (background closes the database first).
      for (final s in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(() => app.lifecycle.status.phase == StoragePhase.locked);
      // Frames run again only once inactive (paused -> hidden -> inactive).
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpWidget(const SizedBox.shrink());
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      app = deps();
      await tester.pumpWidget(JaiZakatApp(key: UniqueKey(), dependencies: app));
      await until(() => find.byKey(OverviewKeys.manageAccounts).exists);
      await tapReal(find.byKey(OverviewKeys.manageAccounts));
      await until(() => find.widgetWithText(ListTile, 'Synthetic cash').exists);
      expect(
        find.textContaining(en.ownedBalanceText('40,000.00 THB')),
        findsOneWidget,
      );
      expect(
        find.textContaining(en.selectionStatusFull('40,000.00 THB')),
        findsOneWidget,
      );
      // Close before the temporary directory is removed.
      for (final s in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(() => app.lifecycle.status.phase == StoragePhase.locked);
      // Frames run again only once inactive (paused -> hidden -> inactive).
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpWidget(const SizedBox.shrink());
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  });

  test('every setup string exists in Thai and English', () {
    for (final l10n in <AppLocalizations>[en, th]) {
      for (final text in [
        l10n.setupTitle,
        l10n.setupNoVerification,
        l10n.investmentDetailsNote,
        l10n.selectionExplanation,
        l10n.derivedRoundedText,
      ]) {
        expect(text.trim(), isNotEmpty);
      }
    }
    expect(th.setupNoVerification, isNot(en.setupNoVerification));
  });
}

extension on Finder {
  bool get exists => evaluate().isNotEmpty;
}
