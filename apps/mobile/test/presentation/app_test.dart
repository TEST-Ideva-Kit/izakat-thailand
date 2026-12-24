// T022 app shell: offline bootstrap and unavailable/recovery screens,
// Thai/English localization and issue-code translations, the privacy cover
// wired to the storage lifecycle, semantics, focus order and large text.
// Synthetic data only; nothing here touches the network.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/dependencies.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/data/encrypted_connection.dart';
import 'package:mobile/features/ledger/data/ledger_database.dart';
import 'package:mobile/features/ledger/data/ledger_queries.dart';
import 'package:mobile/features/ledger/data/ledger_repository.dart';
import 'package:mobile/features/ledger/data/migrations.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/presentation/dataset_settings_screen.dart';
import 'package:mobile/features/ledger/presentation/entry_screen.dart';
import 'package:mobile/features/ledger/presentation/issue_text.dart';
import 'package:mobile/features/ledger/presentation/language_controller.dart';
import 'package:mobile/features/ledger/presentation/overview_screen.dart';
import 'package:mobile/features/ledger/presentation/shell_screens.dart';
import 'package:mobile/features/ledger/presentation/transfer_screen.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:mobile/platform/privacy_cover.dart';
import 'package:path/path.dart' as p;

import '../support/storage_fakes.dart';

final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
final AppLocalizations th = lookupAppLocalizations(const Locale('th'));

const _datasetId = 'a1b2c3d4e5f60718293a4b5c6d7e8f90';
const _identity = DatasetIdentity(_datasetId, 1);

final class _Clock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 4, 1, 9);

  @override
  CalendarDate today() => CalendarDate(2026, 4, 1);

  @override
  String get timeZoneId => 'Asia/Bangkok';
}

final class _Ids implements IdGenerator {
  int _next = 0;

  @override
  String newId() => 'id${(_next++).toString().padLeft(30, '0')}';
}

/// A session over an in-memory ledger: enough for the shell, which shows
/// no ledger content itself.
LedgerSession _memorySession() {
  final db = LedgerDatabase(
    NativeDatabase.memory(),
    identity: const LedgerDatasetIdentity(_datasetId, 1),
    clock: () => DateTime.utc(2026, 4, 1, 9),
  );
  final repository = LedgerRepository(db);
  return LedgerSession(
    repository: repository,
    queries: LedgerQueries(repository),
    drafts: DraftRepository(repository),
    clock: _Clock(),
  );
}

/// Lifecycle whose outcomes the test scripts. It records every call so the
/// tests can prove that nothing is created or deleted implicitly.
class _ScriptedLifecycle extends StorageLifecycle {
  _ScriptedLifecycle._(this.files, this.keys)
    : super(
        bootstrap: DatasetBootstrap(files: files, keyStore: keys),
        deletion: DatasetDeletion(files: files, keyStore: keys),
        clock: _Clock(),
      );

  factory _ScriptedLifecycle() {
    final events = StorageEvents();
    return _ScriptedLifecycle._(
      FakeDatasetFileSystem(events),
      FakeKeyStore(events),
    );
  }

  final FakeDatasetFileSystem files;
  final FakeKeyStore keys;
  final List<String> calls = [];
  StorageStatus _status = const StorageStatus(StoragePhase.closed);
  LedgerSession? _session;

  /// Result of the next start/foreground.
  StorageStatus onStart = const StorageStatus(StoragePhase.empty);
  StorageStatus onResume = const StorageStatus(StoragePhase.open);
  DeletionOutcome resetOutcome = DeletionOutcome.complete;
  StorageStatus afterReset = const StorageStatus(StoragePhase.empty);
  DatasetInspection? inspection;

  /// When set, start/create wait for it (to observe progress screens).
  Completer<void>? hold;

  @override
  StorageStatus get status => _status;

  @override
  LedgerSession? get session => _session;

  StorageStatus _emit(StorageStatus status) {
    _status = status;
    if (status.phase == StoragePhase.open) {
      _session ??= _memorySession();
    } else {
      _session = null;
    }
    notifyListeners();
    return status;
  }

  @override
  Future<StorageStatus> start() async {
    calls.add('start');
    await hold?.future;
    return _emit(onStart);
  }

  @override
  Future<StorageStatus> foreground() async {
    calls.add('foreground');
    return _emit(onResume);
  }

  /// The explicit user retry; clears a sticky post-open failure.
  @override
  Future<StorageStatus> retryAfterFailure() async {
    calls.add('retry');
    return _emit(onResume);
  }

  @override
  Future<StorageStatus> createDataset() async {
    calls.add('create');
    await hold?.future;
    return _emit(const StorageStatus(StoragePhase.open, identity: _identity));
  }

  @override
  Future<StorageStatus> resumeInitialization() async {
    calls.add('resume');
    return _emit(const StorageStatus(StoragePhase.open, identity: _identity));
  }

  @override
  Future<void> background() async {
    calls.add('background');
    _emit(const StorageStatus(StoragePhase.locked));
  }

  @override
  Future<DatasetInspection> inspect() async {
    calls.add('inspect');
    return inspection ?? super.inspect();
  }

  @override
  Future<DeletionOutcome> resetUnavailable(
    DatasetDeletionToken token,
    DeletionConfirmation confirmation,
  ) async {
    calls.add('resetUnavailable:${confirmation.identity == token.identity}');
    _emit(afterReset);
    return resetOutcome;
  }

  @override
  Future<DeletionOutcome> resetOrphanKeys(
    OrphanKeyToken token,
    OrphanKeyConfirmation confirmation,
  ) async {
    calls.add('resetOrphanKeys:${token.count}');
    _emit(afterReset);
    return resetOutcome;
  }

  @override
  Future<DeletionOutcome> deleteDataset(DeletionConfirmation confirmation) =>
      throw StateError('the shell never deletes an open dataset');
}

AppDependencies _deps(StorageLifecycle lifecycle) =>
    AppDependencies.compose(lifecycle: lifecycle, clock: _Clock(), ids: _Ids());

DatasetDeletionToken _token() => const DatasetDeletionToken.forTesting(
  datasetId: _datasetId,
  generation: 1,
  directoryPath: '/private/izakat_dataset',
  keyAlias: 'izakat.dataset.key.$_datasetId.g1',
);

Future<void> _pumpApp(WidgetTester tester, StorageLifecycle lifecycle) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    JaiZakatApp(key: UniqueKey(), dependencies: _deps(lifecycle)),
  );
  await tester.pumpAndSettle();
}

Future<void> _lifecycleTo(
  WidgetTester tester,
  List<AppLifecycleState> states,
) async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

const _toBackground = [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
];
const _toForeground = [
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
];

const _shellReasons = [
  DatasetUnavailableReason.markerInvalid,
  DatasetUnavailableReason.orphanDatabase,
  DatasetUnavailableReason.orphanKey,
  DatasetUnavailableReason.interruptedInitialization,
  DatasetUnavailableReason.databaseMissing,
  DatasetUnavailableReason.keyAbsent,
  DatasetUnavailableReason.keyLocked,
  DatasetUnavailableReason.keyCorrupt,
  DatasetUnavailableReason.keyStoreFailure,
  DatasetUnavailableReason.cipherUnavailable,
  DatasetUnavailableReason.decryptionFailed,
  DatasetUnavailableReason.databaseCorrupt,
  DatasetUnavailableReason.ioFailure,
  DatasetUnavailableReason.alreadyOpen,
];

const _resettable = {
  DatasetUnavailableReason.interruptedInitialization,
  DatasetUnavailableReason.databaseMissing,
  DatasetUnavailableReason.keyAbsent,
  DatasetUnavailableReason.keyCorrupt,
  DatasetUnavailableReason.decryptionFailed,
  DatasetUnavailableReason.databaseCorrupt,
  DatasetUnavailableReason.orphanKey,
};

void _expectNoLedgerContent() {
  expect(find.byType(OverviewScreen), findsNothing);
  expect(find.text(en.createDatasetAction), findsNothing);
  // No amount of any kind (in particular no zero balance) is on screen.
  expect(find.textContaining(RegExp(r'[0-9๐-๙]')), findsNothing);
}

Future<void> _withTextScale(
  WidgetTester tester,
  double scale,
  Future<void> Function() body,
) async {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.view.reset);
  await body();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  WidgetController.hitTestWarningShouldBeFatal = true;

  group('offline bootstrap', () {
    testWidgets('opens without login, explains the prototype and creates '
        'only after an explicit tap', (tester) async {
      final lifecycle = _ScriptedLifecycle()..hold = Completer<void>();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        JaiZakatApp(key: UniqueKey(), dependencies: _deps(lifecycle)),
      );
      await tester.pump();

      expect(find.bySemanticsLabel(en.statusOpening), findsOneWidget);
      _expectNoLedgerContent();

      lifecycle.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text(en.welcomeTitle), findsOneWidget);
      expect(find.text(en.prototypeNotice), findsOneWidget);
      expect(find.text(en.noCalculationNotice), findsOneWidget);
      expect(find.text(en.localStorageNotice), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(lifecycle.calls, ['start']);

      lifecycle.hold = Completer<void>();
      await tester.tap(find.byKey(ShellKeys.primaryAction));
      await tester.pump();
      expect(find.bySemanticsLabel(en.statusCreating), findsOneWidget);
      lifecycle.hold!.complete();
      await tester.pumpAndSettle();

      expect(lifecycle.calls, ['start', 'create']);
      expect(find.text(en.overviewTitle), findsOneWidget);
      expect(find.text(en.prototypeNotice), findsOneWidget);
    });

    testWidgets('no policy step: an existing dataset opens straight to the '
        'ledger home', (tester) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(StoragePhase.open, identity: _identity);
      await _pumpApp(tester, lifecycle);
      expect(find.text(en.overviewTitle), findsOneWidget);
      expect(lifecycle.calls, ['start']);
    });

    for (final reason in _shellReasons) {
      testWidgets('unavailable ${reason.name} shows recovery, never an empty '
          'or zero ledger', (tester) async {
        final lifecycle = _ScriptedLifecycle()
          ..onStart = StorageStatus(
            StoragePhase.unavailable,
            reason: reason,
            identity: _identity,
          );
        await _pumpApp(tester, lifecycle);

        expect(find.text(en.unavailableTitle), findsOneWidget);
        expect(find.text(datasetReasonText(en, reason)), findsOneWidget);
        expect(find.text(en.unavailablePreserved), findsOneWidget);
        expect(find.text(en.prototypeNotice), findsOneWidget);
        _expectNoLedgerContent();
        expect(
          find.byKey(ShellKeys.resetAction),
          _resettable.contains(reason) ? findsOneWidget : findsNothing,
        );

        lifecycle.onResume = lifecycle.onStart;
        await tester.ensureVisible(find.byKey(ShellKeys.primaryAction));
        await tester.tap(find.byKey(ShellKeys.primaryAction));
        await tester.pumpAndSettle();
        expect(lifecycle.calls, [
          'start',
          reason == DatasetUnavailableReason.interruptedInitialization
              ? 'resume'
              : 'retry',
        ]);
      });
    }

    for (final outcome in LedgerOpenOutcome.values.where(
      (o) => o != LedgerOpenOutcome.ready,
    )) {
      testWidgets('schema ${outcome.name} stays unavailable', (tester) async {
        final lifecycle = _ScriptedLifecycle()
          ..onStart = StorageStatus(
            StoragePhase.unavailable,
            schema: outcome,
            identity: _identity,
          );
        await _pumpApp(tester, lifecycle);
        expect(find.text(schemaOutcomeText(en, outcome)), findsOneWidget);
        _expectNoLedgerContent();
        expect(
          find.byKey(ShellKeys.resetAction),
          outcome == LedgerOpenOutcome.schemaTooNew
              ? findsNothing
              : findsOneWidget,
        );
      });
    }

    testWidgets('reset needs explicit confirmation and never recreates a '
        'dataset by itself', (tester) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(
          StoragePhase.unavailable,
          reason: DatasetUnavailableReason.keyAbsent,
          identity: _identity,
        )
        ..inspection = DatasetInspection(
          DatasetInspectionState.identified,
          _token(),
        );
      await _pumpApp(tester, lifecycle);

      await tester.tap(find.byKey(ShellKeys.resetAction));
      await tester.pumpAndSettle();
      expect(find.textContaining(en.resetConfirmBody), findsOneWidget);
      // Irreversible local removal; photos and exports are separate.
      expect(find.textContaining(en.deletionSeparateCopies), findsOneWidget);
      await tester.tap(find.text(en.cancelAction));
      await tester.pumpAndSettle();
      expect(lifecycle.calls, ['start', 'inspect']);
      expect(find.text(en.unavailableTitle), findsOneWidget);

      await tester.tap(find.byKey(ShellKeys.resetAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.confirmDeleteAction));
      await tester.pumpAndSettle();

      expect(lifecycle.calls, [
        'start',
        'inspect',
        'inspect',
        'resetUnavailable:true',
      ]);
      expect(find.text(en.deletionOutcomeComplete), findsOneWidget);
      expect(find.text(en.welcomeTitle), findsOneWidget);
      expect(lifecycle.calls, isNot(contains('create')));
    });

    testWidgets('an identity conflict offers no in-app deletion', (
      tester,
    ) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(
          StoragePhase.unavailable,
          reason: DatasetUnavailableReason.keyAbsent,
        )
        ..inspection = const DatasetInspection(
          DatasetInspectionState.identityConflict,
        );
      await _pumpApp(tester, lifecycle);
      await tester.tap(find.byKey(ShellKeys.resetAction));
      await tester.pumpAndSettle();
      expect(find.text(en.unavailableAssistance), findsOneWidget);
      expect(find.text(en.confirmDeleteAction), findsNothing);
      await tester.tap(find.text(en.cancelAction));
      await tester.pumpAndSettle();
      expect(lifecycle.calls, ['start', 'inspect']);
    });

    testWidgets('orphan keys are removed only after confirming the count', (
      tester,
    ) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(
          StoragePhase.unavailable,
          reason: DatasetUnavailableReason.orphanKey,
        );
      lifecycle.keys.keys['izakat.dataset.key.$_datasetId.g1'] = Uint8List(32);
      await _pumpApp(tester, lifecycle);

      expect(find.text(en.removeKeysAction), findsOneWidget);
      await tester.tap(find.byKey(ShellKeys.resetAction));
      await tester.pumpAndSettle();
      expect(find.text(en.orphanKeysConfirmBody(1)), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, en.removeKeysAction));
      await tester.pumpAndSettle();
      expect(lifecycle.calls, ['start', 'inspect', 'resetOrphanKeys:1']);
      expect(find.text(en.welcomeTitle), findsOneWidget);
    });

    testWidgets('an interrupted deletion must be finished first', (
      tester,
    ) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(
          StoragePhase.deletionPending,
          reason: DatasetUnavailableReason.deletionPending,
          identity: _identity,
        )
        ..inspection = DatasetInspection(
          DatasetInspectionState.deletionPending,
          _token(),
        );
      await _pumpApp(tester, lifecycle);
      expect(find.text(en.deletionPendingTitle), findsOneWidget);
      _expectNoLedgerContent();

      await tester.tap(find.byKey(ShellKeys.primaryAction));
      await tester.pumpAndSettle();
      expect(find.textContaining(en.finishDeletionConfirmBody), findsOneWidget);
      // Irreversible local removal; photos and exports are separate.
      expect(find.textContaining(en.deletionSeparateCopies), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, en.finishDeletionAction).last,
      );
      await tester.pumpAndSettle();
      expect(lifecycle.calls, ['start', 'inspect', 'resetUnavailable:true']);
      expect(find.text(en.welcomeTitle), findsOneWidget);
    });

    testWidgets('a failed recovery step is reported without detail', (
      tester,
    ) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(
          StoragePhase.unavailable,
          reason: DatasetUnavailableReason.keyAbsent,
          identity: _identity,
        )
        ..inspection = DatasetInspection(
          DatasetInspectionState.identified,
          _token(),
        )
        ..resetOutcome = DeletionOutcome.deletionPending
        ..afterReset = const StorageStatus(
          StoragePhase.deletionPending,
          reason: DatasetUnavailableReason.deletionPending,
        );
      await _pumpApp(tester, lifecycle);
      await tester.tap(find.byKey(ShellKeys.resetAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.confirmDeleteAction));
      await tester.pumpAndSettle();
      expect(find.text(en.deletionOutcomePending), findsOneWidget);
      expect(find.text(en.deletionPendingTitle), findsOneWidget);
    });
  });

  group('privacy cover wiring', () {
    testWidgets('background closes the session behind the cover; resume '
        'reopens before revealing', (tester) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(StoragePhase.open, identity: _identity);
      await _pumpApp(tester, lifecycle);
      expect(find.text(en.overviewTitle), findsOneWidget);

      await _lifecycleTo(tester, _toBackground);
      expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
      expect(find.bySemanticsLabel(en.privacyCoverLabel), findsOneWidget);
      expect(find.text(en.overviewTitle), findsNothing);
      expect(lifecycle.calls, ['start', 'background']);
      expect(lifecycle.session, isNull);

      await _lifecycleTo(tester, _toForeground);
      expect(lifecycle.calls, ['start', 'background', 'foreground']);
      expect(find.byKey(PrivacyCover.coverKey), findsNothing);
      expect(find.text(en.overviewTitle), findsOneWidget);
    });

    testWidgets('a failed reopen keeps content concealed with the failure '
        'view until retry succeeds', (tester) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(StoragePhase.open, identity: _identity);
      await _pumpApp(tester, lifecycle);
      await _lifecycleTo(tester, _toBackground);

      lifecycle.onResume = const StorageStatus(
        StoragePhase.unavailable,
        reason: DatasetUnavailableReason.keyLocked,
        identity: _identity,
      );
      await _lifecycleTo(tester, _toForeground);
      expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
      expect(find.text(en.foregroundFailedTitle), findsOneWidget);
      expect(find.text(en.reasonKeyLocked), findsOneWidget);
      expect(find.text(en.overviewTitle), findsNothing);
      expect(find.text(en.unavailableTitle), findsNothing);

      await tester.tap(find.byKey(AppKeys.foregroundRetry));
      await tester.pumpAndSettle();
      expect(find.text(en.foregroundFailedTitle), findsOneWidget);

      lifecycle.onResume = const StorageStatus(
        StoragePhase.open,
        identity: _identity,
      );
      await tester.tap(find.byKey(AppKeys.foregroundRetry));
      await tester.pumpAndSettle();
      expect(find.byKey(PrivacyCover.coverKey), findsNothing);
      expect(find.text(en.overviewTitle), findsOneWidget);
      // The automatic pass reopens; each explicit retry also clears a
      // failure found while the dataset was open.
      expect(lifecycle.calls.where((c) => c == 'foreground'), hasLength(1));
      expect(lifecycle.calls.where((c) => c == 'retry'), hasLength(2));
    });

    testWidgets('after a failed reopen the user can open the recovery '
        'screen, which shows no ledger', (tester) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(StoragePhase.open, identity: _identity);
      await _pumpApp(tester, lifecycle);
      await _lifecycleTo(tester, _toBackground);
      lifecycle.onResume = const StorageStatus(
        StoragePhase.unavailable,
        reason: DatasetUnavailableReason.keyAbsent,
        identity: _identity,
      );
      await _lifecycleTo(tester, _toForeground);
      expect(find.text(en.foregroundFailedTitle), findsOneWidget);

      await tester.tap(find.byKey(AppKeys.foregroundShowRecovery));
      await tester.pumpAndSettle();
      expect(find.byKey(PrivacyCover.coverKey), findsNothing);
      expect(find.text(en.unavailableTitle), findsOneWidget);
      expect(find.text(en.reasonKeyAbsent), findsOneWidget);
      _expectNoLedgerContent();
    });

    for (final reason in const [
      DatasetUnavailableReason.databaseCorrupt,
      DatasetUnavailableReason.ioFailure,
    ]) {
      testWidgets('a ${reason.name} after open drops open routes and shows '
          'unavailable, never an empty ledger', (tester) async {
        final lifecycle = _ScriptedLifecycle()
          ..onStart = const StorageStatus(
            StoragePhase.open,
            identity: _identity,
          );
        await _pumpApp(tester, lifecycle);
        await tester.tap(find.byKey(ShellKeys.about));
        await tester.pumpAndSettle();

        lifecycle._emit(
          StorageStatus(
            StoragePhase.unavailable,
            reason: reason,
            identity: _identity,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AboutScreen), findsNothing);
        expect(find.text(en.unavailableTitle), findsOneWidget);
        expect(find.text(datasetReasonText(en, reason)), findsOneWidget);
        _expectNoLedgerContent();

        // The explicit retry clears the sticky failure and reruns checks.
        lifecycle.onResume = lifecycle.onStart;
        await tester.ensureVisible(find.byKey(ShellKeys.primaryAction));
        await tester.tap(find.byKey(ShellKeys.primaryAction));
        await tester.pumpAndSettle();
        expect(lifecycle.calls.last, 'retry');
        expect(find.byType(OverviewScreen), findsOneWidget);
      });
    }

    testWidgets('a reopened session gets a fresh overview even when no '
        'frame ran while it was closed', (tester) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(StoragePhase.open, identity: _identity);
      await _pumpApp(tester, lifecycle);
      final before = tester.state(find.byType(OverviewScreen));
      final session = lifecycle.session;

      // Backgrounded and back without a frame in between (frames do not
      // run while paused).
      await _lifecycleTo(tester, [..._toBackground, ..._toForeground]);
      expect(lifecycle.calls, ['start', 'background', 'foreground']);
      expect(lifecycle.session, isNot(same(session)));
      expect(find.byType(OverviewScreen), findsOneWidget);
      expect(tester.state(find.byType(OverviewScreen)), isNot(same(before)));
    });

    for (final sameDataset in [true, false]) {
      testWidgets('editors reopen after backgrounding only on the same '
          'dataset (${sameDataset ? 'same' : 'another generation'})', (
        tester,
      ) async {
        final lifecycle = _ScriptedLifecycle()
          ..onStart = const StorageStatus(
            StoragePhase.open,
            identity: _identity,
          );
        final deps = _deps(lifecycle);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpWidget(
          JaiZakatApp(key: UniqueKey(), dependencies: deps),
        );
        await tester.pumpAndSettle();
        // An open editor with a kept draft (any route stands in for it).
        deps.editors.register(
          route: '/about',
          flush: () async {},
          draftId: () => 'kept',
        );
        lifecycle.onResume = StorageStatus(
          StoragePhase.open,
          identity: sameDataset
              ? _identity
              : const DatasetIdentity(_datasetId, 2),
        );
        await _lifecycleTo(tester, _toBackground);
        await _lifecycleTo(tester, _toForeground);
        expect(
          find.byType(AboutScreen),
          sameDataset ? findsOneWidget : findsNothing,
        );
      });
    }

    testWidgets('screens without a session come back directly', (tester) async {
      final lifecycle = _ScriptedLifecycle();
      await _pumpApp(tester, lifecycle);
      expect(find.text(en.welcomeTitle), findsOneWidget);
      lifecycle.onResume = const StorageStatus(StoragePhase.empty);
      await _lifecycleTo(tester, _toBackground);
      await _lifecycleTo(tester, _toForeground);
      expect(find.byKey(PrivacyCover.coverKey), findsNothing);
      expect(find.text(en.welcomeTitle), findsOneWidget);
    });

    testWidgets('routes opened over a session are dropped when it closes', (
      tester,
    ) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(StoragePhase.open, identity: _identity);
      await _pumpApp(tester, lifecycle);
      await tester.tap(find.byKey(ShellKeys.about));
      await tester.pumpAndSettle();
      expect(find.byType(AboutScreen), findsOneWidget);

      await _lifecycleTo(tester, _toBackground);
      await _lifecycleTo(tester, _toForeground);
      expect(find.byType(AboutScreen), findsNothing);
      expect(find.text(en.overviewTitle), findsOneWidget);
    });
  });

  group('localization', () {
    testWidgets('switches between English and Thai', (tester) async {
      final lifecycle = _ScriptedLifecycle();
      await _pumpApp(tester, lifecycle);
      expect(find.text(en.welcomeTitle), findsOneWidget);

      await tester.tap(find.byKey(ShellKeys.languageMenu));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<AppLanguage>, en.languageThai),
      );
      await tester.pumpAndSettle();
      expect(find.text(th.welcomeTitle), findsOneWidget);
      expect(find.text(th.prototypeNotice), findsOneWidget);
      expect(find.text(th.noCalculationNotice), findsOneWidget);
      expect(find.byTooltip(th.languageMenuTooltip), findsOneWidget);

      await tester.tap(find.byKey(ShellKeys.languageMenu));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(
          CheckedPopupMenuItem<AppLanguage>,
          th.languageEnglish,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(en.welcomeTitle), findsOneWidget);
    });

    testWidgets('a Thai device starts in Thai', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('th', 'TH')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(
          StoragePhase.unavailable,
          reason: DatasetUnavailableReason.keyLocked,
        );
      await _pumpApp(tester, lifecycle);
      expect(find.text(th.unavailableTitle), findsOneWidget);
      expect(find.text(th.reasonKeyLocked), findsOneWidget);
      expect(find.text(th.retryAction), findsOneWidget);
    });

    test('every issue code has distinct Thai and English text', () {
      void check<T extends Enum>(
        List<T> codes,
        String Function(AppLocalizations, T) text,
      ) {
        for (final l10n in [en, th]) {
          final texts = [for (final code in codes) text(l10n, code)];
          expect(texts.every((t) => t.trim().isNotEmpty), isTrue);
          expect(texts.toSet(), hasLength(codes.length), reason: '$T');
        }
        for (final code in codes) {
          expect(text(th, code), isNot(text(en, code)), reason: '$code');
        }
      }

      check(DatasetUnavailableReason.values, datasetReasonText);
      check(LedgerOpenOutcome.values, schemaOutcomeText);
      check(DeletionOutcome.values, deletionOutcomeText);
      check(ConflictReason.values, conflictReasonText);
      check(ReviewIssueCode.values, reviewIssueText);
      check(FieldErrorCode.values, fieldErrorText);
    });

    test('Thai and English ARB files define the same messages', () {
      Map<String, Object?> arb(String name) =>
          jsonDecode(File('lib/l10n/$name').readAsStringSync())
              as Map<String, Object?>;
      Set<String> keys(Map<String, Object?> m) =>
          m.keys.where((k) => !k.startsWith('@')).toSet();
      expect(keys(arb('app_th.arb')), keys(arb('app_en.arb')));
    });
  });

  group('scope and privacy of product text and code', () {
    test('no obligation status, eligibility claim or login wording', () {
      final forbidden = RegExp(
        r'nisab|hawl|haul|zakat due|is due|eligible|login|log in|sign in|'
        r'password|นิศอบ|นิสาบ|ฮาวล์|ฮัวล์|ถึงกำหนด|ครบรอบ|เข้าสู่ระบบ|รหัสผ่าน',
        caseSensitive: false,
      );
      for (final name in ['app_en.arb', 'app_th.arb']) {
        final values =
            (jsonDecode(File('lib/l10n/$name').readAsStringSync())
                    as Map<String, Object?>)
                .entries
                // 004 T015 (D-13): the `zakatPlanning` namespace is governed
                // by test/release_scope_test.dart (planning terms only
                // there, no obligation claims, exact provisional labels).
                .where(
                  (e) =>
                      !e.key.startsWith('@') &&
                      !e.key.startsWith('zakatPlanning'),
                )
                .map((e) => e.value! as String);
        for (final value in values) {
          expect(forbidden.hasMatch(value), isFalse, reason: value);
        }
      }
    });

    test('shell code has no logging, analytics, network or literal UI '
        'strings', () {
      // Every feature's presentation directory (ledger, capture, recovery,
      // zakat, reports and any added later), T024 review.
      final presentation = [
        for (final feature in Directory('lib/features').listSync())
          if (Directory('${feature.path}/presentation') case final dir
              when dir.existsSync())
            dir,
      ];
      expect(
        presentation.map((d) => d.path.replaceAll(r'\', '/')),
        containsAll([
          'lib/features/ledger/presentation',
          'lib/features/capture/presentation',
          'lib/features/recovery/presentation',
          'lib/features/zakat/presentation',
          'lib/features/reports/presentation',
        ]),
      );
      final files = [
        File('lib/main.dart'),
        ...Directory('lib/app').listSync().whereType<File>(),
        for (final dir in presentation)
          ...dir.listSync(recursive: true).whereType<File>(),
      ].where((f) => f.path.endsWith('.dart'));
      final banned = RegExp(
        r'\bprint\(|debugPrint\(|dart:developer|\blog\(|dart:io|'
        r'package:http|firebase|analytics|crashlytics|sentry|HttpClient|'
        r'''Text\(\s*['"]|'''
        // T024 round 2 (m2): other text-bearing parameters and non-empty
        // literal `??` fallbacks.
        r'''\b(?:labelText|hintText|helperText|tooltip|semanticsLabel|title):'''
        r'''\s*['"]|\?\?\s*(?:'(?!')|"(?!"))''',
      );
      // Negative self-check (T024 round 2, m2): literal UI text in any
      // text-bearing parameter, and a non-empty literal `??` fallback.
      for (final sample in [
        "Text('Total')",
        "decoration: InputDecoration(labelText: 'Amount')",
        'InputDecoration(hintText: "0.00")',
        "InputDecoration(helperText: 'Optional')",
        "IconButton(tooltip: 'Back', onPressed: f, icon: i)",
        "Icon(Icons.info, semanticsLabel: 'Info')",
        "Text(value, semanticsLabel: 'Total')",
        "AppBar(title: Text('Reports'))",
        "PlanningScaffold(title: 'Estimates', policyId: p, body: b)",
        "Text(name ?? 'Unnamed')",
        'Text(name ?? "-")',
      ]) {
        expect(banned.hasMatch(sample), isTrue, reason: sample);
      }
      for (final sample in [
        'Text(l10n.reportsTitle)',
        'InputDecoration(labelText: l10n.amountLabel)',
        "final note = messages[key] ?? '';",
        'IconButton(tooltip: l10n.back, onPressed: f, icon: i)',
      ]) {
        expect(banned.hasMatch(sample), isFalse, reason: sample);
      }
      for (final file in files) {
        // Comments may name what is excluded; code may not use it.
        final code = file
            .readAsLinesSync()
            .where((line) => !line.trimLeft().startsWith('//'))
            .join('\n');
        expect(banned.hasMatch(code), isFalse, reason: file.path);
      }
    });

    testWidgets('a full shell run prints nothing', (tester) async {
      final printed = <String>[];
      final original = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) =>
          printed.add(message ?? '');

      final lifecycle = _ScriptedLifecycle();
      await _pumpApp(tester, lifecycle);
      await tester.tap(find.byKey(ShellKeys.primaryAction));
      await tester.pumpAndSettle();
      await _lifecycleTo(tester, _toBackground);
      lifecycle.onResume = const StorageStatus(
        StoragePhase.unavailable,
        reason: DatasetUnavailableReason.decryptionFailed,
      );
      await _lifecycleTo(tester, _toForeground);
      await tester.tap(find.byKey(AppKeys.foregroundShowRecovery));
      await tester.pumpAndSettle();
      expect(find.text(en.reasonDecryptionFailed), findsOneWidget);
      debugPrint = original;
      expect(printed, isEmpty);
    });
  });

  group('accessibility', () {
    testWidgets('headings, labelled actions and a labelled cover', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(
          StoragePhase.unavailable,
          reason: DatasetUnavailableReason.keyAbsent,
        );
      await _pumpApp(tester, lifecycle);

      expect(
        tester.getSemantics(find.text(en.unavailableTitle)),
        isSemantics(isHeader: true),
      );
      expect(
        tester.getSemantics(find.byKey(ShellKeys.primaryAction)),
        isSemantics(label: en.retryAction, isButton: true),
      );
      expect(
        tester.getSemantics(find.byKey(ShellKeys.resetAction)),
        isSemantics(label: en.resetAction, isButton: true),
      );
      expect(find.byTooltip(en.languageMenuTooltip), findsOneWidget);
      expect(find.byTooltip(en.aboutTooltip), findsOneWidget);

      await _lifecycleTo(tester, _toBackground);
      expect(find.bySemanticsLabel(en.privacyCoverLabel), findsOneWidget);
      expect(find.bySemanticsLabel(en.unavailableTitle), findsNothing);
      semantics.dispose();
    });

    testWidgets('keyboard focus follows the reading order', (tester) async {
      final lifecycle = _ScriptedLifecycle()
        ..onStart = const StorageStatus(
          StoragePhase.unavailable,
          reason: DatasetUnavailableReason.keyAbsent,
        );
      await _pumpApp(tester, lifecycle);

      FocusNode nodeOf(Key key) => Focus.of(
        tester.element(
          find
              .descendant(
                of: find.byKey(key),
                matching: find.byWidgetPredicate((w) => w is Icon || w is Text),
              )
              .first,
        ),
      );
      final order = [
        ShellKeys.languageMenu,
        ShellKeys.about,
        ShellKeys.primaryAction,
        ShellKeys.resetAction,
      ];
      for (final key in order) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(nodeOf(key).hasPrimaryFocus, isTrue, reason: '$key');
      }
    });

    for (final locale in const [Locale('en'), Locale('th')]) {
      for (final scale in const [2.0, 3.2]) {
        testWidgets('${locale.languageCode} at text scale $scale fits a '
            'small phone in every shell state', (tester) async {
          tester.platformDispatcher.localesTestValue = [locale];
          addTearDown(tester.platformDispatcher.clearLocalesTestValue);
          await _withTextScale(tester, scale, () async {
            final states = <StorageStatus>[
              const StorageStatus(StoragePhase.empty),
              const StorageStatus(StoragePhase.open, identity: _identity),
              const StorageStatus(
                StoragePhase.unavailable,
                reason: DatasetUnavailableReason.interruptedInitialization,
              ),
              const StorageStatus(
                StoragePhase.unavailable,
                schema: LedgerOpenOutcome.migrationFailed,
              ),
              const StorageStatus(
                StoragePhase.deletionPending,
                reason: DatasetUnavailableReason.deletionPending,
              ),
              const StorageStatus(StoragePhase.locked),
            ];
            for (final status in states) {
              final lifecycle = _ScriptedLifecycle()..onStart = status;
              await _pumpApp(tester, lifecycle);
              expect(tester.takeException(), isNull, reason: '$status');
              final context = tester.element(find.byType(StorageGate));
              expect(MediaQuery.textScalerOf(context).scale(10), 10 * scale);
            }

            // About page and the failed-reopen view.
            final lifecycle = _ScriptedLifecycle()
              ..onStart = const StorageStatus(
                StoragePhase.open,
                identity: _identity,
              );
            await _pumpApp(tester, lifecycle);
            await tester.tap(find.byKey(ShellKeys.about));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            tester.state<NavigatorState>(find.byType(Navigator)).pop();
            await tester.pumpAndSettle();
            await _lifecycleTo(tester, _toBackground);
            lifecycle.onResume = const StorageStatus(
              StoragePhase.unavailable,
              reason: DatasetUnavailableReason.cipherUnavailable,
            );
            await _lifecycleTo(tester, _toForeground);
            expect(find.byType(ForegroundFailureView), findsOneWidget);
            expect(tester.takeException(), isNull);
          });
        });
      }
    }
  });

  group('real encrypted storage', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('izakat_t022_');
    });

    tearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });

    late AppDependencies app;

    Future<void> until(WidgetTester tester, bool Function() done) async {
      for (var i = 0; i < 500 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(
        done(),
        isTrue,
        reason: '${app.lifecycle.status} ${app.language.language}',
      );
    }

    testWidgets('create, background, reopen, lose the key and relaunch '
        'offline without an empty replacement', (tester) async {
      final keys = FakeKeyStore(StorageEvents());
      final files = IoDatasetFileSystem(
        Directory(p.join(root.path, IoDatasetFileSystem.directoryName)),
      );
      AppDependencies deps() {
        final lifecycle = StorageLifecycle(
          bootstrap: DatasetBootstrap(files: files, keyStore: keys),
          deletion: DatasetDeletion(files: files, keyStore: keys),
          clock: _Clock(),
        );
        return _deps(lifecycle);
      }

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      app = deps();
      await tester.pumpWidget(JaiZakatApp(key: UniqueKey(), dependencies: app));
      await until(
        tester,
        () => find.text(en.welcomeTitle).evaluate().isNotEmpty,
      );
      expect(File(files.databasePath).existsSync(), isFalse);

      await tester.tap(find.byKey(ShellKeys.primaryAction));
      await until(
        tester,
        () => find.byKey(OverviewKeys.wealth).evaluate().isNotEmpty,
      );
      expect(File(files.databasePath).existsSync(), isTrue);

      // Language is kept in the encrypted settings.
      await tester.tap(find.byKey(ShellKeys.languageMenu));
      await until(
        tester,
        () => find
            .widgetWithText(CheckedPopupMenuItem<AppLanguage>, en.languageThai)
            .evaluate()
            .isNotEmpty,
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<AppLanguage>, en.languageThai),
      );
      await until(
        tester,
        () => find.text(th.overviewTitle).evaluate().isNotEmpty,
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await until(
        tester,
        () => app.lifecycle.status.phase == StoragePhase.locked,
      );
      expect(app.lifecycle.session, isNull);
      expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);

      for (final s in _toForeground) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(
        tester,
        () => find.byKey(PrivacyCover.coverKey).evaluate().isEmpty,
      );
      expect(find.text(th.overviewTitle), findsOneWidget);

      // Background (the cover closes the database), then a cold relaunch:
      // a new composition root over the same files.
      for (final s in _toBackground) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(
        tester,
        () => app.lifecycle.status.phase == StoragePhase.locked,
      );
      // Frames only run while resumed or inactive; inactive does not start
      // a foreground pass in the old cover.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(find.byType(JaiZakatApp), findsNothing);
      expect(
        NativeEncryptedDatabaseOpener.isOwned(files.databasePath),
        isFalse,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      app = deps();
      await tester.pumpWidget(JaiZakatApp(key: UniqueKey(), dependencies: app));
      await until(
        tester,
        () => find.text(th.overviewTitle).evaluate().isNotEmpty,
      );
      expect(app.language.language, AppLanguage.thai);

      // The key disappears while backgrounded.
      for (final s in _toBackground) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(
        tester,
        () => app.lifecycle.status.phase == StoragePhase.locked,
      );
      keys.keys.clear();
      for (final s in _toForeground) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(
        tester,
        () => find.text(th.foregroundFailedTitle).evaluate().isNotEmpty,
      );
      expect(find.text(th.reasonKeyAbsent), findsOneWidget);
      expect(find.text(th.overviewTitle), findsNothing);

      await tester.tap(find.byKey(AppKeys.foregroundShowRecovery));
      await until(
        tester,
        () => find.text(th.unavailableTitle).evaluate().isNotEmpty,
      );
      expect(find.text(th.overviewTitle), findsNothing);
      expect(find.text(th.welcomeTitle), findsNothing);
      expect(File(files.databasePath).existsSync(), isTrue);

      // A cold relaunch still refuses to replace the dataset.
      await tester.pumpWidget(const SizedBox.shrink());
      app = deps();
      await tester.pumpWidget(JaiZakatApp(key: UniqueKey(), dependencies: app));
      await until(
        tester,
        () => app.lifecycle.status.phase == StoragePhase.unavailable,
      );
      await tester.pump();
      expect(app.lifecycle.status.reason, DatasetUnavailableReason.keyAbsent);
      expect(find.text(en.unavailableTitle), findsOneWidget);
      expect(find.text(en.createDatasetAction), findsNothing);
      expect(File(files.databasePath).existsSync(), isTrue);
    });

    testWidgets('a half-filled transfer and the settings deletion flow over '
        'real storage', (tester) async {
      final keys = FakeKeyStore(StorageEvents());
      final files = IoDatasetFileSystem(
        Directory(p.join(root.path, IoDatasetFileSystem.directoryName)),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      app = _deps(
        StorageLifecycle(
          bootstrap: DatasetBootstrap(files: files, keyStore: keys),
          deletion: DatasetDeletion(files: files, keyStore: keys),
          clock: _Clock(),
        ),
      );
      await tester.pumpWidget(JaiZakatApp(key: UniqueKey(), dependencies: app));
      await until(
        tester,
        () => find.text(en.welcomeTitle).evaluate().isNotEmpty,
      );
      await tester.tap(find.byKey(ShellKeys.primaryAction));
      await until(
        tester,
        () => find.byKey(OverviewKeys.transfer).evaluate().isNotEmpty,
      );
      await tester.ensureVisible(find.byKey(OverviewKeys.transfer));
      await tester.pump();
      await tester.tap(find.byKey(OverviewKeys.transfer));
      await until(
        tester,
        () => find.byKey(TransferKeys.note).evaluate().isNotEmpty,
      );
      await tester.enterText(find.byKey(TransferKeys.sourceAmount), '5,000');
      await tester.enterText(find.byKey(TransferKeys.note), 'Synthetic DCA');
      await tester.pump();

      // Background with the form half-filled (no accounts chosen).
      for (final s in _toBackground) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(
        tester,
        () => app.lifecycle.status.phase == StoragePhase.locked,
      );
      expect(find.byType(TransferScreen), findsNothing);
      for (final s in _toForeground) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(
        tester,
        () => find.text('Synthetic DCA').evaluate().isNotEmpty,
      );
      expect(find.byType(TransferScreen), findsOneWidget);
      expect(find.text('5,000'), findsOneWidget);

      // Settings: deleting needs the explicit acknowledgement; afterwards
      // nothing remains and nothing is recreated.
      await tester.pageBack();
      await until(
        tester,
        () => find.byKey(OverviewKeys.settings).evaluate().isNotEmpty,
      );
      await tester.ensureVisible(find.byKey(OverviewKeys.settings));
      await tester.pump();
      await tester.tap(find.byKey(OverviewKeys.settings));
      await until(
        tester,
        () => find.byKey(DatasetSettingsKeys.delete).evaluate().isNotEmpty,
      );
      expect(find.text(en.deletionSeparateCopies), findsOneWidget);
      expect(find.text(en.deleteDataDistinct), findsOneWidget);
      await tester.ensureVisible(find.byKey(DatasetSettingsKeys.delete));
      await tester.pump();
      await tester.tap(find.byKey(DatasetSettingsKeys.delete));
      await until(
        tester,
        () => find.byKey(DatasetSettingsKeys.confirm).evaluate().isNotEmpty,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(DatasetSettingsKeys.confirm))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(DatasetSettingsKeys.understand));
      await tester.pump();
      await tester.tap(find.byKey(DatasetSettingsKeys.confirm));
      await until(
        tester,
        () => find.text(en.welcomeTitle).evaluate().isNotEmpty,
      );
      expect(find.text(en.deletionOutcomeComplete), findsOneWidget);
      expect(File(files.databasePath).existsSync(), isFalse);
      expect(keys.keys, isEmpty);
      expect(app.lifecycle.session, isNull);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('an entry edited just before backgrounding is saved before '
        'the database closes and reopens in the entry', (tester) async {
      final keys = FakeKeyStore(StorageEvents());
      final files = IoDatasetFileSystem(
        Directory(p.join(root.path, IoDatasetFileSystem.directoryName)),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      app = _deps(
        StorageLifecycle(
          bootstrap: DatasetBootstrap(files: files, keyStore: keys),
          deletion: DatasetDeletion(files: files, keyStore: keys),
          clock: _Clock(),
        ),
      );
      await tester.pumpWidget(JaiZakatApp(key: UniqueKey(), dependencies: app));
      await until(
        tester,
        () => find.text(en.welcomeTitle).evaluate().isNotEmpty,
      );
      await tester.tap(find.byKey(ShellKeys.primaryAction));
      await until(
        tester,
        () => find.byKey(OverviewKeys.newEntry).evaluate().isNotEmpty,
      );
      // One synthetic account (the overview's own listing is not needed).
      final cash = AccountId(app.service.newId());
      // Service calls run in the test zone; [until] drives them.
      Future<T> settle<T>(Future<T> future) async {
        T? value;
        var done = false;
        unawaited(
          future.then((v) {
            value = v;
            done = true;
          }),
        );
        await until(tester, () => done);
        expect(done, isTrue);
        return value as T;
      }

      final revision = await settle(app.service.currentRevision());
      final created = await settle(
        app.service.submit(
          LedgerCommand(
            id: CommandId(app.service.newId()),
            expectedRevision: revision,
            payload: CreateAccountPayload(
              accountId: cash,
              name: 'Cash',
              typeCode: AccountType.cash.name,
              currencyCode: 'THB',
            ),
          ),
        ),
      );
      expect(created, isA<Committed>());
      await tester.ensureVisible(find.byKey(OverviewKeys.newEntry));
      await tester.pump();
      await tester.tap(find.byKey(OverviewKeys.newEntry));
      await until(
        tester,
        () => find.byKey(EntryKeys.account(cash)).evaluate().isNotEmpty,
      );
      await tester.tap(find.byKey(EntryKeys.account(cash)));
      await tester.pump();
      await tester.enterText(find.byKey(EntryKeys.amount), '42');
      await tester.enterText(find.byKey(EntryKeys.note), 'Synthetic lunch');
      await tester.pump();

      // Background well inside the save delay: nothing is stored yet.
      expect(await tester.runAsync(() => app.service.drafts()), isEmpty);
      for (final s in _toBackground) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(
        tester,
        () => app.lifecycle.status.phase == StoragePhase.locked,
      );
      expect(app.lifecycle.session, isNull);
      expect(find.byType(EntryScreen), findsNothing);

      for (final s in _toForeground) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(
        tester,
        () => find.text('Synthetic lunch').evaluate().isNotEmpty,
      );
      expect(find.byType(EntryScreen), findsOneWidget);
      expect(find.text('42.00'), findsOneWidget);
      final drafts = await settle(app.service.drafts());
      expect(drafts, hasLength(1));
      final body = drafts.single.body as EntryDraftBody;
      expect(body.draft.note, 'Synthetic lunch');
      expect(body.draft.accountId, cash);
      expect(body.draft.amount?.toDecimalString(), '42.00');

      // Back returns to the overview behind the reopened entry.
      await tester.pageBack();
      await until(
        tester,
        () => find.byKey(OverviewKeys.wealth).evaluate().isNotEmpty,
      );
      // Close the database before the test ends.
      for (final s in _toBackground) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await until(
        tester,
        () => app.lifecycle.status.phase == StoragePhase.locked,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
