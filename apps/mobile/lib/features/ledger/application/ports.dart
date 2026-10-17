/// Injected infrastructure ports of the ledger application layer.
///
/// The service never reads the system clock, random source, key store or
/// files directly: tests inject deterministic implementations. The dataset
/// key store is injected into the storage lifecycle that provides
/// [LedgerStoreAccess]; the [CurrencyRegistry] is injected into the service.
/// No Flutter import.
library;

import 'dart:async';
import 'dart:math';

import '../../../core/time/effective_date.dart';
import '../data/draft_repository.dart';
import '../data/ledger_queries.dart';
import '../data/ledger_repository.dart';
import '../data/projection_runner.dart';

export '../../../core/money/currency_registry.dart' show CurrencyRegistry;

/// Raised by read APIs while no dataset session is open (locked,
/// backgrounded, unavailable, failed or closed). Carries no error text.
final class LedgerStoreUnavailable implements Exception {
  const LedgerStoreUnavailable();

  @override
  String toString() => 'LedgerStoreUnavailable';
}

/// Audit time and the user's local date. Audit instants never supply a
/// missing effective transaction time.
abstract interface class Clock {
  DateTime nowUtc();

  /// The user's current local calendar date; later dates stay drafts.
  CalendarDate today();

  /// Identifier of the time zone dates are captured in.
  String get timeZoneId;
}

/// The device clock with an explicitly supplied time-zone identifier.
final class SystemClock implements Clock {
  const SystemClock({required this.timeZoneId});

  @override
  final String timeZoneId;

  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  CalendarDate today() {
    final now = DateTime.now();
    return CalendarDate(now.year, now.month, now.day);
  }
}

/// Opaque random identifiers. Collisions are rejected by unique keys.
abstract interface class IdGenerator {
  /// A new ID matching the ledger's stable-ID shape.
  String newId();
}

/// 128 random bits from a cryptographically secure source, as 32 hex digits.
final class SecureIdGenerator implements IdGenerator {
  SecureIdGenerator([Random? random]) : _random = random ?? Random.secure();

  final Random _random;

  @override
  String newId() {
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

/// One open encrypted dataset: its repository, queries, drafts and the
/// overview projection runners it owns.
final class LedgerSession {
  LedgerSession({
    required this.repository,
    required this.queries,
    required this.drafts,
    required this.clock,
  });

  final LedgerRepository repository;
  final LedgerQueries queries;
  final DraftRepository drafts;
  final Clock clock;
  final Map<String, ProjectionRunner> _runners = {};
  final Map<String, int> _listeners = {};
  bool _closed = false;

  bool get isOpen => !_closed && repository.isOpen;

  /// Number of overview runners currently kept alive.
  int get activeOverviews => _runners.length;

  static String _key(OverviewQuery query) =>
      '${query.asOf.toIso()}|${query.reportingCurrency.code}|'
      '${query.cashFlowFrom?.toIso()}';

  /// The overview states for [query], shared by every listener of the same
  /// query. When the last listener cancels, the runner finishes any
  /// committed replay already running and is then closed and dropped.
  Stream<OverviewState> watch(OverviewQuery query) {
    final key = _key(query);
    late final StreamController<OverviewState> controller;
    StreamSubscription<OverviewState>? subscription;
    controller = StreamController<OverviewState>(
      onListen: () {
        if (!isOpen) {
          // Closed or failed: report it and create no runner.
          controller
            ..addError(const LedgerStoreUnavailable())
            ..close();
          return;
        }
        _listeners[key] = (_listeners[key] ?? 0) + 1;
        subscription = overview(query).states.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
      },
      onCancel: () async {
        if (subscription == null) return;
        await subscription?.cancel();
        final remaining = (_listeners[key] ?? 1) - 1;
        if (remaining > 0) {
          _listeners[key] = remaining;
          return;
        }
        _listeners.remove(key);
        final runner = _runners[key];
        if (runner == null) return;
        await runner.idle;
        if (_listeners.containsKey(key) || _runners[key] != runner) return;
        _runners.remove(key);
        await runner.close();
      },
    );
    return controller.stream;
  }

  /// The shared runner for [query]; started on first use. Kept until the
  /// session closes unless it is watched and released through [watch].
  ProjectionRunner overview(OverviewQuery query) {
    final key = _key(query);
    return _runners.putIfAbsent(key, () {
      final runner = ProjectionRunner(
        repository: repository,
        query: query,
        today: clock.today,
        nowUtc: clock.nowUtc,
      );
      runner.start();
      return runner;
    });
  }

  /// Stops new work, lets the in-flight transaction settle and drops every
  /// cached financial view. The caller closes the database afterwards.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await repository.quiesce();
    final runners = _runners.values.toList();
    _runners.clear();
    _listeners.clear();
    queries.clearCache();
    for (final runner in runners) {
      await runner.close();
    }
  }
}

/// Provides the open session, or null while the dataset is locked,
/// backgrounded, unavailable or being deleted.
abstract interface class LedgerStoreAccess {
  LedgerSession? get session;
}
