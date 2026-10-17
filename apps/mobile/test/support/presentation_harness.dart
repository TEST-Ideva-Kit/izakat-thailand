// Widget-test harness for the ledger screens: the real service, repository,
// planners and replay over an in-memory ledger database (synchronous FFI,
// so it runs inside the widget tester's fake async zone). Encrypted-file
// persistence and relaunch are covered separately with real storage.
// Synthetic data only.
import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/projection_runner.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/features/ledger/domain/templates.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/platform/privacy_cover.dart';

final Currency thb = CurrencyRegistry.bundled.lookup('THB')!;
final Currency usd = CurrencyRegistry.bundled.lookup('USD')!;

Money baht(int whole) => Money(thb, minorUnits: whole * 100);

final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
final AppLocalizations th = lookupAppLocalizations(const Locale('th'));

/// Fixed synthetic "today": 2026-04-01 in Asia/Bangkok.
final class TestClock implements Clock {
  TestClock([CalendarDate? today]) : today_ = today ?? CalendarDate(2026, 4, 1);

  CalendarDate today_;

  @override
  DateTime nowUtc() => DateTime.utc(today_.year, today_.month, today_.day, 9);

  @override
  CalendarDate today() => today_;

  /// The device time zone; tests change it to show that recorded dates
  /// are never rewritten.
  String timeZone = 'Asia/Bangkok';

  @override
  String get timeZoneId => timeZone;
}

/// Valid stable IDs in creation order.
final class SequentialIds implements IdGenerator {
  int _next = 0;

  @override
  String newId() => 'id${(_next++).toString().padLeft(30, '0')}';
}

final class _Store implements LedgerStoreAccess {
  _Store(this.session);

  @override
  LedgerSession? session;
}

EffectiveDate on(CalendarDate date) => EffectiveDate.dateOnly(
  date: date,
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

/// One open in-memory ledger behind the real service.
final class MemoryLedger {
  MemoryLedger._(this._store, this.clock, this.ids)
    : service = LedgerService(store: _store, clock: clock, ids: ids);

  factory MemoryLedger({CalendarDate? today}) {
    final clock = TestClock(today);
    final db = LedgerDatabase(
      NativeDatabase.memory(),
      identity: const LedgerDatasetIdentity(
        'a1b2c3d4e5f60718293a4b5c6d7e8f90',
        1,
      ),
      clock: clock.nowUtc,
    );
    final repository = LedgerRepository(db);
    return MemoryLedger._(
      _Store(
        LedgerSession(
          repository: repository,
          queries: LedgerQueries(repository),
          drafts: DraftRepository(repository),
          clock: clock,
        ),
      ),
      clock,
      SequentialIds(),
    );
  }

  final _Store _store;
  final TestClock clock;
  final IdGenerator ids;
  final LedgerService service;

  /// The repository snapshot, for test assertions only (screens read
  /// through the service).
  Future<LedgerSnapshot> snapshot(WidgetTester tester) => run(
    tester,
    () => _store.session!.repository.readSnapshot(
      today: clock.today(),
      recordedAtUtc: clock.nowUtc(),
    ),
  );

  /// The first overview state for [query] (the subscription is released
  /// without waiting, as the screens do).
  Future<OverviewState> overview(WidgetTester tester, OverviewQuery query) {
    OverviewState? first;
    final subscription = service
        .watchOverview(query)
        .listen((s) => first ??= s);
    return run(tester, () async {
      while (first == null) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      unawaited(subscription.cancel());
      return first!;
    });
  }

  /// Saves a category through the service and returns its ID.
  Future<String> category(WidgetTester tester, String name) async {
    final id = service.newId();
    final result = await run(
      tester,
      () => service.saveCategory(id: id, name: name),
    );
    expect(result, LocalWriteResult.saved);
    return id;
  }

  /// Saves a template through the service.
  Future<void> template(WidgetTester tester, EntryTemplate template) async {
    final result = await run(tester, () => service.saveTemplate(template));
    expect(result, LocalWriteResult.saved);
  }

  LedgerStoreAccess get store => _store;

  /// Runs [body] on the open database (test setup only).
  Future<T> database<T>(
    WidgetTester tester,
    Future<T> Function(LedgerDatabase db) body,
  ) => run(tester, () => _store.session!.repository.exclusiveLocal(body));

  /// Stores a draft row this build cannot decode (a newer format).
  Future<void> unreadableDraft(WidgetTester tester, String id) => database(
    tester,
    (db) => db
        .into(db.drafts)
        .insert(
          DraftsCompanion.insert(
            id: id,
            commandId: 'cmd$id',
            kind: 'entry',
            formatVersion: 99,
            body: '{}',
            missingFields: '',
            reviewCodes: '',
            createdAtUtc: 1,
            updatedAtUtc: 1,
          ),
        ),
  );

  LedgerSession? _locked;

  /// Simulates a locked or unavailable dataset.
  void lock() {
    _locked ??= _store.session;
    _store.session = null;
  }

  /// Makes the dataset locked by [lock] available again (same contents).
  void unlock() {
    _store.session = _locked ?? _store.session;
    _locked = null;
  }

  CalendarDate get today => clock.today();

  /// Runs [body] in the fake async zone, pumping until it completes.
  Future<T> run<T>(WidgetTester tester, Future<T> Function() body) async {
    T? value;
    Object? error;
    var done = false;
    unawaited(
      body().then(
        (v) {
          value = v;
          done = true;
        },
        onError: (Object e) {
          error = e;
          done = true;
        },
      ),
    );
    for (var i = 0; i < 400 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 5));
    }
    expect(done, isTrue, reason: 'ledger call did not complete');
    if (error != null) throw error!;
    return value as T;
  }

  /// Submits [payload] at the current revision; fails unless committed.
  Future<CommandResult> submit(
    WidgetTester tester,
    CommandPayload payload, {
    bool expectCommitted = true,
  }) async {
    final result = await run(
      tester,
      () async => service.submit(
        LedgerCommand(
          id: CommandId(service.newId()),
          expectedRevision: await service.currentRevision(),
          payload: payload,
        ),
      ),
    );
    if (expectCommitted) {
      expect(result, anyOf(isA<Committed>(), isA<AlreadyCommitted>()));
    }
    return result;
  }

  /// Creates an account with an opening (when [opening] is set) and a
  /// selection (when [mode] is set). Returns its ID.
  Future<AccountId> account(
    WidgetTester tester,
    String name, {
    AccountType type = AccountType.cash,
    Money? opening,
    CalendarDate? date,
    SelectionMode? mode,
    Money? specified,
    Currency? currency,
  }) async {
    final id = AccountId(service.newId());
    final day = date ?? today;
    await submit(
      tester,
      CreateAccountPayload(
        accountId: id,
        name: name,
        typeCode: type.name,
        currencyCode: (currency ?? opening?.currency ?? thb).code,
      ),
    );
    if (opening != null) {
      await submit(
        tester,
        OpeningPayload(accountId: id, amount: opening, effectiveDate: on(day)),
      );
    }
    if (mode != null) {
      await select(tester, id, mode, specified: specified, date: day);
    }
    return id;
  }

  Future<CommandResult> select(
    WidgetTester tester,
    AccountId id,
    SelectionMode mode, {
    Money? specified,
    CalendarDate? date,
    String? prior,
    bool expectCommitted = true,
  }) => submit(
    tester,
    ConfirmSelectionPayload(
      selectionId: service.newId(),
      accountId: id,
      effectiveDate: on(date ?? today),
      mode: mode,
      specifiedAmount: specified,
      priorRevisionId: prior,
    ),
    expectCommitted: expectCommitted,
  );

  Future<String> group(
    WidgetTester tester,
    AccountId total,
    List<AccountId> holdings,
  ) async {
    final id = service.newId();
    await submit(
      tester,
      ConfigureAggregationPayload(
        groupId: id,
        totalAccountId: total,
        holdingAccountIds: holdings,
      ),
    );
    return id;
  }

  Future<CommandResult> choose(
    WidgetTester tester,
    String groupId,
    Representation representation,
    CalendarDate date, {
    bool expectCommitted = true,
  }) => submit(
    tester,
    SwitchAggregationPayload(
      revisionId: service.newId(),
      groupId: groupId,
      effectiveDate: date,
      representation: representation,
    ),
    expectCommitted: expectCommitted,
  );
}

/// Pumps [builder] as a pushed route over a launcher, with localization,
/// so a screen can pop itself. [result] collects the popped value.
Future<void> pumpRoute(
  WidgetTester tester,
  WidgetBuilder builder, {
  Locale locale = const Locale('en'),
  List<Object?>? results,
  bool privacyCover = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      // As in the app: content is concealed while not in the foreground.
      builder: privacyCover
          ? (context, child) => PrivacyCover(child: child!)
          : null,
      home: _Launcher(builder: builder, results: results),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

class _Launcher extends StatefulWidget {
  const _Launcher({required this.builder, this.results});

  final WidgetBuilder builder;
  final List<Object?>? results;

  @override
  State<_Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<_Launcher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final result = await Navigator.of(context)
          .push<Object?>(MaterialPageRoute<Object?>(builder: widget.builder));
      widget.results?.add(result);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.shrink());
}

/// Pumps frames until [done] (for screens that animate while loading).
Future<void> pumpUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 400 && !done(); i++) {
    await tester.pump(const Duration(milliseconds: 5));
  }
  await tester.pump(const Duration(milliseconds: 400));
  expect(done(), isTrue);
}

/// Every visible text, for scope and zero-display checks.
List<String> visibleTexts(WidgetTester tester) => [
  for (final e in find.byType(Text).evaluate()) ?(e.widget as Text).data,
];
