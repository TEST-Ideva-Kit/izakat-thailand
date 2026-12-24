// Shared device-test helpers: one app instance over a test dataset in
// app-private storage with platform secure storage, real-time polling
// (a device binding's pump does not wait), lifecycle-driven background and
// cold relaunch, and service-level seeding. Synthetic data only.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/dependencies.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/application/ledger_service.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/observations.dart';
import 'package:mobile/features/ledger/domain/selections.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/dataset_deletion.dart';
import 'package:mobile/platform/key_store.dart';

import '../../test/support/presentation_harness.dart';

const FlutterSecureStorage deviceSecureStorage = datasetSecureStorage;

Future<void> removeAllDatasetKeys() async {
  final all = await deviceSecureStorage.readAll();
  for (final alias in all.keys) {
    if (alias.startsWith(datasetKeyAliasPrefix)) {
      await deviceSecureStorage.delete(key: alias);
    }
  }
}

final class DeviceApp {
  DeviceApp(this.files, this.keys);

  final IoDatasetFileSystem files;
  final KeyStore keys;

  /// Synthetic "today", shared by the lifecycle and the service.
  final TestClock clock = TestClock();
  AppDependencies? _app;

  AppDependencies get app => _app!;

  AppDependencies launch() => _app = AppDependencies.compose(
    lifecycle: StorageLifecycle(
      bootstrap: DatasetBootstrap(files: files, keyStore: keys),
      deletion: DatasetDeletion(files: files, keyStore: keys),
      clock: clock,
    ),
    clock: clock,
    ids: SecureIdGenerator(),
  );

  /// Closes any open database (also after a failed test).
  Future<void> close() async => _app?.lifecycle.background();

  LedgerService get service => app.service;
}

/// Polls in real time (a live binding's pump does not wait for its
/// duration) for up to a minute.
Future<void> until(WidgetTester tester, bool Function() done) async {
  final deadline = DateTime.now().add(const Duration(minutes: 1));
  while (!done() && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }
  // Let route transitions finish.
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }
  // On failure the reason lists the (synthetic) screen texts.
  expect(done(), isTrue, reason: visibleTexts(tester).join(' | '));
}

bool has(Finder f) => f.evaluate().isNotEmpty;

Future<void> tapWhenShown(WidgetTester tester, Finder finder) async {
  await until(tester, () => has(finder));
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 200));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> enterWhenShown(WidgetTester tester, Key key, String text) async {
  await until(tester, () => has(find.byKey(key)));
  await tester.ensureVisible(find.byKey(key));
  await tester.enterText(find.byKey(key), text);
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> back(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await tester.pump(const Duration(milliseconds: 600));
}

Finder inCard(Key card, String text) =>
    find.descendant(of: find.byKey(card), matching: find.text(text));

/// Background (the privacy cover closes the database) and end the app.
Future<void> backgroundAndStop(WidgetTester tester, DeviceApp device) async {
  for (final s in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  // No frames are produced while paused, so wait without pumping.
  for (var i = 0; i < 300; i++) {
    if (device.app.lifecycle.status.phase == StoragePhase.locked) break;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(device.app.lifecycle.status.phase, StoragePhase.locked);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  await tester.pumpWidget(const SizedBox.shrink());
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

/// Backgrounds the running app (the privacy cover closes the dataset)
/// and brings it back; completes once the dataset is open again.
Future<void> backgroundAndResume(WidgetTester tester, DeviceApp device) async {
  for (final s in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  // No frames are produced while paused, so wait without pumping.
  for (var i = 0; i < 300; i++) {
    if (device.app.lifecycle.status.phase == StoragePhase.locked) break;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(device.app.lifecycle.status.phase, StoragePhase.locked);
  for (final s in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await until(
    tester,
    () => device.app.lifecycle.status.phase == StoragePhase.open,
  );
}

Future<void> launch(WidgetTester tester, DeviceApp device) async {
  // The device binding does not route enterText to fields by itself.
  if (!tester.testTextInput.isRegistered) {
    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);
  }
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    JaiZakatApp(key: UniqueKey(), dependencies: device.launch()),
  );
}

Future<CommandResult> submit(DeviceApp device, CommandPayload payload) async =>
    device.service.submit(
      LedgerCommand(
        id: CommandId(device.service.newId()),
        expectedRevision: await device.service.currentRevision(),
        payload: payload,
      ),
    );

Future<AccountId> seedAccount(
  DeviceApp device,
  String name,
  int whole, {
  required CalendarDate date,
  AccountType type = AccountType.investment,
}) async {
  final id = AccountId(device.service.newId());
  expect(
    await submit(
      device,
      CreateAccountPayload(
        accountId: id,
        name: name,
        typeCode: type.name,
        currencyCode: 'THB',
      ),
    ),
    isA<Committed>(),
  );
  expect(
    await submit(
      device,
      OpeningPayload(
        accountId: id,
        amount: baht(whole),
        effectiveDate: on(date),
      ),
    ),
    isA<Committed>(),
  );
  expect(
    await submit(
      device,
      ConfirmSelectionPayload(
        selectionId: device.service.newId(),
        accountId: id,
        effectiveDate: on(date),
        mode: SelectionMode.full,
      ),
    ),
    isA<Committed>(),
  );
  return id;
}
