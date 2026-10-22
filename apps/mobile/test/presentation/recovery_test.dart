// 005 T017: the backup and restore screens and the dataset settings
// wording in English and Thai, over real SQLite3MultipleCiphers files (the
// RecoveryHarness: production bootstrap, storage lifecycle, BackupService
// and RestoreService with a fake key store). File and crypto work runs
// outside the widget tester's fake async zone (`runAsync`). Passphrases
// are obscured, never suggested or kept; every outcome is a localized code
// message. Synthetic data only.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/dependencies.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/features/ledger/application/ports.dart';
import 'package:mobile/features/ledger/presentation/dataset_settings_screen.dart';
import 'package:mobile/features/ledger/presentation/storage_view_model.dart';
import 'package:mobile/features/recovery/adapters/app_private_delivery.dart';
import 'package:mobile/features/recovery/application/ports.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/application/restore_service.dart';
import 'package:mobile/features/recovery/data/backup_history_store.dart';
import 'package:mobile/features/recovery/data/outbox_store.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:mobile/features/recovery/data/restore_swap.dart';
import 'package:mobile/features/recovery/domain/backup_manifest.dart';
import 'package:mobile/features/recovery/domain/passphrase_policy.dart';
import 'package:mobile/features/recovery/domain/recovery_outcomes.dart';
import 'package:mobile/features/recovery/presentation/backup_screen.dart';
import 'package:mobile/features/recovery/presentation/restore_screen.dart';
import 'package:mobile/features/zakat/application/planning_commands.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/platform/dataset_bootstrap.dart';
import 'package:mobile/platform/key_store.dart';

import '../support/fake_recovery_ports.dart';
import '../support/recovery_harness.dart';
import '../zakat/support/planning_store.dart';

const _languages = [('English', Locale('en')), ('Thai', Locale('th'))];

AppLocalizations _l10n(Locale locale) => lookupAppLocalizations(locale);

/// Pumps [child] as a pushed route (so it can pop) with localization and
/// [textScale].
Future<void> _pump(
  WidgetTester tester,
  WidgetBuilder child, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: c!,
      ),
      home: Builder(builder: child),
    ),
  );
  await tester.pump();
}

/// Lets real IO progress while pumping fake time until [done].
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 1500 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pump();
  expect(done(), isTrue);
}

/// Runs [body] outside the fake async zone while still pumping it, so work
/// a screen started in the fake zone (the ledger's serial queue) can settle.
Future<T> _real<T>(WidgetTester tester, Future<T> Function() body) async {
  late final Future<T> future;
  await tester.runAsync(() async {
    // Started here, not awaited: [_until] drives both zones.
    future = body();
  });
  var done = false;
  T? value;
  Object? error;
  unawaited(
    future.then(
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
  await _until(tester, () => done);
  if (error != null) throw error!;
  return value as T;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _enter(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
  await tester.pump();
}

Future<RecoveryHarness> _seeded(WidgetTester tester) => _real(tester, () async {
  final h = await RecoveryHarness.create();
  await h.seed(entries: 2);
  return h;
});

/// A verified backup made directly through the service.
Future<String> _backup(WidgetTester tester, RecoveryHarness h) =>
    _real(tester, () async {
      final key = newPassphraseKey();
      try {
        final result = await h.backupService().createBackup(
          key,
          replaceOldest: true,
        );
        expect(result.outcome, BackupOutcome.verified);
        return result.name!;
      } finally {
        key.dispose();
      }
    });

Widget _backupScreen(RecoveryHarness h, {BackupHistoryLog? history}) =>
    BackupScreen(
      backup: h.backupService(history: history),
      delivery: const AppPrivateDelivery(),
      outbox: h.outbox,
    );

TextField _field(WidgetTester tester, Key key) => tester.widget<TextField>(
  find.descendant(of: find.byKey(key), matching: find.byType(TextField)),
);

void _expectSecret(TextField field) {
  expect(field.obscureText, isTrue);
  expect(field.enableSuggestions, isFalse);
  expect(field.autocorrect, isFalse);
  expect(field.enableIMEPersonalizedLearning, isFalse);
}

void main() {
  for (final (language, locale) in _languages) {
    final l10n = _l10n(locale);

    group('$language backup:', () {
      testWidgets('the passphrase is entered twice into obscured fields that '
          'learn nothing; the policy errors, "cannot be recovered", '
          '"independent of biometrics" and same-install texts are shown', (
        tester,
      ) async {
        final h = await _seeded(tester);
        addTearDown(() => _real(tester, h.dispose));
        await _pump(tester, (_) => _backupScreen(h), locale: locale);
        await _until(tester, () => find.byKey(BackupKeys.create).exists);

        expect(find.text(l10n.backupForgottenWarning), findsOneWidget);
        expect(find.text(l10n.backupSeparateFromDeviceLock), findsOneWidget);
        expect(find.text(l10n.backupKeepCopyElsewhere), findsOneWidget);
        _expectSecret(_field(tester, BackupKeys.passphrase));
        _expectSecret(_field(tester, BackupKeys.confirmation));

        // Too short and mismatched.
        await _enter(tester, find.byKey(BackupKeys.passphrase), 'short one');
        await _enter(tester, find.byKey(BackupKeys.confirmation), 'short two');
        await _tap(tester, find.byKey(BackupKeys.understood));
        await _tap(tester, find.byKey(BackupKeys.create));
        expect(
          find.text(passphraseIssueText(l10n, PassphraseIssue.tooShort)),
          findsOneWidget,
        );
        expect(
          find.text(
            passphraseIssueText(l10n, PassphraseIssue.confirmationMismatch),
          ),
          findsOneWidget,
        );
        // Both fields are cleared after every attempt.
        expect(_field(tester, BackupKeys.passphrase).controller!.text, isEmpty);
        expect(
          _field(tester, BackupKeys.confirmation).controller!.text,
          isEmpty,
        );

        // Raw-key syntax and a disallowed character.
        const raw = "x'synthetic passphrase 1";
        await _enter(tester, find.byKey(BackupKeys.passphrase), raw);
        await _enter(tester, find.byKey(BackupKeys.confirmation), raw);
        await _tap(tester, find.byKey(BackupKeys.create));
        expect(
          find.text(passphraseIssueText(l10n, PassphraseIssue.rawKeySyntax)),
          findsOneWidget,
        );
        const emoji = 'synthetic passphrase 😀';
        await _enter(tester, find.byKey(BackupKeys.passphrase), emoji);
        await _enter(tester, find.byKey(BackupKeys.confirmation), emoji);
        await _tap(tester, find.byKey(BackupKeys.create));
        expect(
          find.text(
            passphraseIssueText(l10n, PassphraseIssue.disallowedCharacter),
          ),
          findsOneWidget,
        );
        expect(await _real(tester, () => h.outbox.list()), isEmpty);
      });

      testWidgets('a valid passphrase shows progress, then "Created and '
          'verified" with the date and counts only; "Save or share" is not '
          'available in this build; history holds the outcome', (tester) async {
        final h = await _seeded(tester);
        addTearDown(() => _real(tester, h.dispose));
        final history = LedgerBackupHistoryLog(h.lifecycle);
        await _pump(
          tester,
          (_) => _backupScreen(h, history: history),
          locale: locale,
        );
        await _until(tester, () => find.byKey(BackupKeys.create).exists);

        // Not without the acknowledgement.
        await _enter(tester, find.byKey(BackupKeys.passphrase), testPassphrase);
        await _enter(
          tester,
          find.byKey(BackupKeys.confirmation),
          testPassphrase,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(find.byKey(BackupKeys.create))
              .enabled,
          isFalse,
        );
        await _tap(tester, find.byKey(BackupKeys.understood));
        await _tap(tester, find.byKey(BackupKeys.create));
        expect(find.byKey(BackupKeys.progress), findsOneWidget);
        expect(find.byKey(BackupKeys.cancel), findsOneWidget);
        expect(_field(tester, BackupKeys.passphrase).controller!.text, isEmpty);
        await _until(tester, () => find.byKey(BackupKeys.result).exists);

        expect(find.text(l10n.backupCreatedVerified), findsOneWidget);
        final entries = await _real(tester, () => h.outbox.list());
        expect(entries, hasLength(1));
        // Counts are shown; no amount, account name or note is.
        expect(find.textContaining(l10n.backupCountAccounts('2')), findsOne);
        for (final marker in recoveryMarkers) {
          expect(find.textContaining(marker), findsNothing);
        }
        expect(find.textContaining('40,000'), findsNothing);

        await _tap(tester, find.byKey(BackupKeys.share));
        await _until(tester, () => find.text(l10n.deliveryNotAvailable).exists);
        final recorded = await _real(tester, history.entries);
        expect(recorded.single.outcome, BackupOutcome.verified);
        expect(recorded.single.outboxName, entries.single.name);
      });

      testWidgets('cancel stops the backup and lists nothing', (tester) async {
        final h = await _seeded(tester);
        addTearDown(() => _real(tester, h.dispose));
        await _pump(tester, (_) => _backupScreen(h), locale: locale);
        await _until(tester, () => find.byKey(BackupKeys.create).exists);
        await _enter(tester, find.byKey(BackupKeys.passphrase), testPassphrase);
        await _enter(
          tester,
          find.byKey(BackupKeys.confirmation),
          testPassphrase,
        );
        await _tap(tester, find.byKey(BackupKeys.understood));
        await _tap(tester, find.byKey(BackupKeys.create));
        await _tap(tester, find.byKey(BackupKeys.cancel));
        await _until(
          tester,
          () => find
              .text(backupOutcomeText(l10n, BackupOutcome.cancelled))
              .exists,
        );
        expect(await _real(tester, () => h.outbox.list()), isEmpty);
        expect(
          h.listUnder('outbox').where((n) => n.endsWith('.part')),
          isEmpty,
        );
        expect(h.lifecycle.status.phase, StoragePhase.open);
      });

      testWidgets('with three backups kept, a new one needs the explicit '
          '"replace the oldest" choice, and three remain', (tester) async {
        final h = await _seeded(tester);
        addTearDown(() => _real(tester, h.dispose));
        final names = <String>[];
        for (var i = 0; i < maxVerifiedBackups; i++) {
          names.add(await _backup(tester, h));
        }
        await _pump(tester, (_) => _backupScreen(h), locale: locale);
        await _until(tester, () => find.byKey(BackupKeys.replaceOldest).exists);
        await _enter(tester, find.byKey(BackupKeys.passphrase), testPassphrase);
        await _enter(
          tester,
          find.byKey(BackupKeys.confirmation),
          testPassphrase,
        );
        await _tap(tester, find.byKey(BackupKeys.understood));
        expect(
          tester
              .widget<ButtonStyleButton>(find.byKey(BackupKeys.create))
              .enabled,
          isFalse,
        );
        await _tap(tester, find.byKey(BackupKeys.replaceOldest));
        await _tap(tester, find.byKey(BackupKeys.create));
        await _until(tester, () => find.byKey(BackupKeys.result).exists);
        final after = await _real(tester, () => h.outbox.list());
        expect(after, hasLength(maxVerifiedBackups));
        expect(after.map((e) => e.name), isNot(contains(names.first)));
      });
    });

    group('$language restore:', () {
      testWidgets('restore from an outbox entry: wrong passphrase and raw-key '
          'syntax change nothing; the summary, the explicit replace '
          'confirmation and the "back up first" offer precede the swap', (
        tester,
      ) async {
        final h = await _seeded(tester);
        addTearDown(() => _real(tester, h.dispose));
        final name = await _backup(tester, h);
        final before = await _real(tester, h.dumpLive);
        final identity = h.lifecycle.status.identity;
        final storage = StorageViewModel(h.lifecycle);
        addTearDown(storage.dispose);
        var backupFirst = 0;
        await _pump(
          tester,
          (_) => RestoreScreen(
            restore: h.restoreService(),
            storage: storage,
            onBackupFirst: () => backupFirst++,
          ),
          locale: locale,
        );
        await _until(tester, () => find.byKey(RestoreKeys.entry(name)).exists);
        // Without an import port only the outbox is offered.
        expect(find.byKey(RestoreKeys.importFile), findsNothing);
        expect(find.text(l10n.restoreBackupSources), findsNothing);
        await _tap(tester, find.byKey(RestoreKeys.entry(name)));
        _expectSecret(_field(tester, RestoreKeys.passphrase));

        await _enter(
          tester,
          find.byKey(RestoreKeys.passphrase),
          otherPassphrase,
        );
        await _tap(tester, find.byKey(RestoreKeys.check));
        final wrong = recoveryOutcomeText(l10n, RecoveryOutcome.wrongPassword);
        await _until(tester, () => find.text(wrong).exists);
        expect(
          _field(tester, RestoreKeys.passphrase).controller!.text,
          isEmpty,
        );
        expect(await _real(tester, h.dumpLive), before);
        expect(h.listUnder('staging'), isEmpty);

        await _enter(tester, find.byKey(RestoreKeys.passphrase), 'raw:abc');
        await _tap(tester, find.byKey(RestoreKeys.check));
        expect(
          find.text(passphraseIssueText(l10n, PassphraseIssue.rawKeySyntax)),
          findsOneWidget,
        );

        await _enter(
          tester,
          find.byKey(RestoreKeys.passphrase),
          testPassphrase,
        );
        await _tap(tester, find.byKey(RestoreKeys.check));
        await _until(tester, () => find.byKey(RestoreKeys.summary).exists);
        expect(find.textContaining(testAppVersion), findsWidgets);
        expect(find.textContaining(l10n.backupCountAccounts('2')), findsOne);
        expect(find.text(l10n.restoreBackupReplaceWarning), findsOneWidget);

        await _tap(tester, find.byKey(RestoreKeys.backupFirst));
        expect(backupFirst, 1);
        expect(
          tester
              .widget<ButtonStyleButton>(find.byKey(RestoreKeys.replace))
              .enabled,
          isFalse,
        );
        await _tap(tester, find.byKey(RestoreKeys.replaceUnderstood));
        await _tap(tester, find.byKey(RestoreKeys.replace));
        await _until(
          tester,
          () => find.text(l10n.restoreBackupCompleted).exists,
        );
        expect(h.lifecycle.status.phase, StoragePhase.open);
        expect(h.lifecycle.status.identity, isNot(identity));
        expect(h.listUnder('staging'), isEmpty);
      });

      testWidgets('a damaged or foreign file says so before anything '
          'changes', (tester) async {
        final h = await _seeded(tester);
        addTearDown(() => _real(tester, h.dispose));
        const name = 'izakat-backup-20261018-0900.izkbak';
        await _real(tester, () async {
          await Directory(h.outbox.path).create(recursive: true);
          await h.outbox
              .fileFor(name)
              .writeAsBytes(List<int>.generate(4096, (i) => i & 0xff));
        });
        final before = await _real(tester, h.dumpLive);
        final storage = StorageViewModel(h.lifecycle);
        addTearDown(storage.dispose);
        await _pump(
          tester,
          (_) => RestoreScreen(restore: h.restoreService(), storage: storage),
          locale: locale,
        );
        await _until(tester, () => find.byKey(RestoreKeys.entry(name)).exists);
        await _tap(tester, find.byKey(RestoreKeys.entry(name)));
        await _enter(
          tester,
          find.byKey(RestoreKeys.passphrase),
          testPassphrase,
        );
        await _tap(tester, find.byKey(RestoreKeys.check));
        final damaged = recoveryOutcomeText(l10n, RecoveryOutcome.notABackup);
        await _until(tester, () => find.text(damaged).exists);
        expect(recoveryOutcomeText(l10n, RecoveryOutcome.damaged), damaged);
        expect(await _real(tester, h.dumpLive), before);
      });

      // T029: restore from an imported file (another install's backup).
      testWidgets('"Import a backup file" asks for the file after the '
          'passphrase, stages the stream and restores; each import outcome '
          'has its own message', (tester) async {
        final source = await _seeded(tester);
        addTearDown(() => _real(tester, source.dispose));
        final name = await _backup(tester, source);
        final bytes = await _real(
          tester,
          () => source.outbox.fileFor(name).readAsBytes(),
        );
        final h = await _seeded(tester);
        addTearDown(() => _real(tester, h.dispose));
        final identity = h.lifecycle.status.identity;
        final imports = FakeDocumentImport([
          for (final outcome in DocumentImportOutcome.values)
            DocumentImportRefused(outcome),
          DocumentPicked(Stream.value(bytes)),
          DocumentPicked(Stream.value(bytes)),
        ]);
        final storage = StorageViewModel(h.lifecycle);
        addTearDown(storage.dispose);
        await _pump(
          tester,
          (_) => RestoreScreen(
            restore: h.restoreService(),
            storage: storage,
            documentImport: imports,
          ),
          locale: locale,
        );
        await _until(tester, () => find.byKey(RestoreKeys.importFile).exists);
        expect(find.text(l10n.restoreBackupNone), findsOneWidget);
        expect(find.text(l10n.restoreBackupSources), findsOneWidget);
        expect(find.text(l10n.restoreImportFileOption), findsOneWidget);
        await _tap(tester, find.byKey(RestoreKeys.importFile));
        expect(find.text(l10n.restoreImportFileHint), findsOneWidget);
        expect(imports.calls, 0, reason: 'picked only after the passphrase');

        final messages = <String>{};
        for (final outcome in DocumentImportOutcome.values) {
          await _enter(
            tester,
            find.byKey(RestoreKeys.passphrase),
            testPassphrase,
          );
          await _tap(tester, find.byKey(RestoreKeys.check));
          final text = documentImportOutcomeText(l10n, outcome);
          await _until(tester, () => find.text(text).exists);
          messages.add(text);
        }
        expect(messages, hasLength(DocumentImportOutcome.values.length));

        await _enter(
          tester,
          find.byKey(RestoreKeys.passphrase),
          otherPassphrase,
        );
        await _tap(tester, find.byKey(RestoreKeys.check));
        final wrong = recoveryOutcomeText(l10n, RecoveryOutcome.wrongPassword);
        await _until(tester, () => find.text(wrong).exists);
        expect(h.listUnder('staging'), isEmpty);

        await _enter(
          tester,
          find.byKey(RestoreKeys.passphrase),
          testPassphrase,
        );
        await _tap(tester, find.byKey(RestoreKeys.check));
        await _until(tester, () => find.byKey(RestoreKeys.summary).exists);
        expect(imports.calls, DocumentImportOutcome.values.length + 2);
        await _tap(tester, find.byKey(RestoreKeys.replaceUnderstood));
        await _tap(tester, find.byKey(RestoreKeys.replace));
        await _until(
          tester,
          () => find.text(l10n.restoreBackupCompleted).exists,
        );
        expect(h.lifecycle.status.identity, isNot(identity));
        expect(h.listUnder('staging'), isEmpty);
      });

      testWidgets('over an unavailable dataset the reset confirmation is '
          'required as well', (tester) async {
        final source = await _seeded(tester);
        addTearDown(() => _real(tester, source.dispose));
        final name = await _backup(tester, source);
        final h = await _real(tester, () async {
          await source.lifecycle.background();
          final h = await source.clone();
          final old = (await h.marker())!;
          h.keyStore.keys[old.keyAlias] = generateDatasetKey();
          h.launch();
          final status = await h.lifecycle.start();
          expect(status.phase, StoragePhase.unavailable);
          return h;
        });
        addTearDown(() => _real(tester, h.dispose));
        final storage = StorageViewModel(h.lifecycle);
        addTearDown(storage.dispose);
        await _pump(
          tester,
          (_) => RestoreScreen(restore: h.restoreService(), storage: storage),
          locale: locale,
        );
        await _until(tester, () => find.byKey(RestoreKeys.entry(name)).exists);
        await _tap(tester, find.byKey(RestoreKeys.entry(name)));
        await _enter(
          tester,
          find.byKey(RestoreKeys.passphrase),
          testPassphrase,
        );
        await _tap(tester, find.byKey(RestoreKeys.check));
        await _until(tester, () => find.byKey(RestoreKeys.summary).exists);
        expect(find.text(l10n.restoreBackupResetWarning), findsOneWidget);
        await _tap(tester, find.byKey(RestoreKeys.replaceUnderstood));
        expect(
          tester
              .widget<ButtonStyleButton>(find.byKey(RestoreKeys.replace))
              .enabled,
          isFalse,
        );
        await _tap(tester, find.byKey(RestoreKeys.resetUnderstood));
        await _tap(tester, find.byKey(RestoreKeys.replace));
        await _until(
          tester,
          () => find.text(l10n.restoreBackupCompleted).exists,
        );
        expect(h.lifecycle.status.phase, StoragePhase.open);
      });

      testWidgets('the summary lists policy IDs this build does not know as '
          'read-only', (tester) async {
        final manifest = BackupManifest(
          appVersion: testAppVersion,
          schemaVersion: 3,
          ledgerRevision: 7,
          createdAtUtc: DateTime.utc(2026, 10, 18, 2),
          originDatasetId: 'a1b2c3d4e5f60718293a4b5c6d7e8f90',
          policyIds: const ['future-2030.1'],
          recordCounts: const {'accounts': 2, 'operations': 5},
          prototype: true,
        );
        await _pump(
          tester,
          (_) => Scaffold(
            body: RestoreSummary(
              manifest: manifest,
              unknownPolicyIds: const ['future-2030.1'],
            ),
          ),
          locale: locale,
        );
        expect(
          find.text(l10n.restoreBackupUnknownRules('future-2030.1')),
          findsOneWidget,
        );
        expect(find.textContaining(l10n.backupCountAccounts('2')), findsOne);
      });

      testWidgets('semantics, tap targets and text scale 2.0 on the backup '
          'and restore screens', (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await _seeded(tester);
        addTearDown(() => _real(tester, h.dispose));
        final name = await _backup(tester, h);
        await _pump(
          tester,
          (_) => _backupScreen(h),
          locale: locale,
          textScale: 2,
        );
        await _until(tester, () => find.byKey(BackupKeys.create).exists);
        expect(tester.takeException(), isNull);
        for (final label in [
          l10n.backupPassphraseLabel,
          l10n.backupPassphraseConfirmLabel,
        ]) {
          expect(
            find.bySemanticsLabel(RegExp(RegExp.escape(label))),
            findsWidgets,
          );
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));

        final storage = StorageViewModel(h.lifecycle);
        addTearDown(storage.dispose);
        await _pump(
          tester,
          (_) => RestoreScreen(restore: h.restoreService(), storage: storage),
          locale: locale,
          textScale: 2,
        );
        await _until(tester, () => find.byKey(RestoreKeys.entry(name)).exists);
        await _tap(tester, find.byKey(RestoreKeys.entry(name)));
        expect(tester.takeException(), isNull);
        expect(
          find.bySemanticsLabel(
            RegExp(RegExp.escape(l10n.restoreBackupPassphraseLabel)),
          ),
          findsWidgets,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      });
    });

    testWidgets('$language settings: deletion text names exported files, '
        'shared copies and original photos; backup and restore are offered', (
      tester,
    ) async {
      final h = await _seeded(tester);
      addTearDown(() => _real(tester, h.dispose));
      final storage = StorageViewModel(h.lifecycle);
      addTearDown(storage.dispose);
      var backups = 0;
      var restores = 0;
      await _pump(
        tester,
        (_) => DatasetSettingsScreen(
          storage: storage,
          onBackup: () => backups++,
          onRestore: () => restores++,
        ),
        locale: locale,
      );
      expect(find.text(l10n.deletionSeparateCopies), findsOneWidget);
      await _tap(tester, find.byKey(DatasetSettingsKeys.backup));
      await _tap(tester, find.byKey(DatasetSettingsKeys.restore));
      expect((backups, restores), (1, 1));
      await _tap(tester, find.byKey(DatasetSettingsKeys.delete));
      expect(find.text(l10n.deletionSeparateCopies), findsNWidgets(2));
    });
  }

  // Final review F9.
  testWidgets('a replace that fails before S0 removes the staged copy and '
      'leaves the dataset unchanged', (tester) async {
    final l10n = _l10n(const Locale('en'));
    final h = await _seeded(tester);
    addTearDown(() => _real(tester, h.dispose));
    final name = await _backup(tester, h);
    final before = await _real(tester, h.dumpLive);
    final identity = h.lifecycle.status.identity;
    final storage = StorageViewModel(h.lifecycle);
    addTearDown(storage.dispose);
    final restore = RestoreService(
      host: h.lifecycle,
      stager: h.stager(),
      // The S0 marker write fails.
      swap: RestoreSwap(
        files: _MarkerWriteFails(h.files),
        keyStore: h.keyStore,
      ),
      outbox: h.outbox,
    );
    await _pump(
      tester,
      (_) => RestoreScreen(restore: restore, storage: storage),
    );
    await _until(tester, () => find.byKey(RestoreKeys.entry(name)).exists);
    await _tap(tester, find.byKey(RestoreKeys.entry(name)));
    await _enter(tester, find.byKey(RestoreKeys.passphrase), testPassphrase);
    await _tap(tester, find.byKey(RestoreKeys.check));
    await _until(tester, () => find.byKey(RestoreKeys.summary).exists);
    expect(h.listUnder('staging'), isNotEmpty);
    await _tap(tester, find.byKey(RestoreKeys.replaceUnderstood));
    await _tap(tester, find.byKey(RestoreKeys.replace));
    final failed = recoveryOutcomeText(l10n, RecoveryOutcome.ioFailure);
    await _until(tester, () => find.text(failed).exists);
    await _until(tester, () => h.listUnder('staging').isEmpty);
    expect(h.lifecycle.status.identity, identity);
    expect(await _real(tester, h.dumpLive), before);
  });

  test('the deletion wording names exported files, shared copies and '
      'original photos', () {
    final en = _l10n(const Locale('en')).deletionSeparateCopies.toLowerCase();
    for (final term in ['export', 'shared', 'original photos']) {
      expect(en, contains(term));
    }
    final th = _l10n(const Locale('th')).deletionSeparateCopies;
    for (final term in ['ส่งออก', 'แชร์', 'รูปภาพต้นฉบับ']) {
      expect(th, contains(term));
    }
  });

  test('every outcome, refusal and passphrase issue has a distinct text in '
      'both languages', () {
    for (final (_, locale) in _languages) {
      final l10n = _l10n(locale);
      final issues = {
        for (final i in PassphraseIssue.values) passphraseIssueText(l10n, i),
      };
      expect(issues, hasLength(PassphraseIssue.values.length));
      final backups = {
        for (final o in BackupOutcome.values) backupOutcomeText(l10n, o),
      };
      expect(backups, hasLength(BackupOutcome.values.length));
      // notABackup and damaged share one message (spec Story 4).
      final restores = {
        for (final o in RecoveryOutcome.values) recoveryOutcomeText(l10n, o),
      };
      expect(restores, hasLength(RecoveryOutcome.values.length - 1));
      final refusals = {
        for (final r in RestoreRefusal.values) restoreRefusalText(l10n, r),
      };
      expect(refusals, hasLength(RestoreRefusal.values.length));
    }
  });

  test('the build version written into manifests equals pubspec.yaml', () {
    final version = RegExp(
      r'^version:\s*(\S+)\s*$',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
    expect(appBuildVersion, version);
  });

  test('the composed restore service passes the build\'s known policy IDs '
      'to staging, so a saved estimate under a known policy is not reported '
      'as unknown', () async {
    final h = await RecoveryHarness.create();
    addTearDown(h.dispose);
    h.launch();
    expect((await h.lifecycle.createDataset()).phase, StoragePhase.open);
    final planning = PlanningHarness.attached(
      h.service,
      h.lifecycle.session!.repository,
    );
    await planning.seedFx03Ledger();
    await planning.seedFx03Prices();
    final snapshot = await planning.preview('snap1');
    expect(await planning.save('c_save', snapshot), isA<PlanningCommitted>());
    final deps = AppDependencies.compose(
      lifecycle: h.lifecycle,
      clock: h.clock,
      ids: SecureIdGenerator(),
      files: h.files,
      keyStore: h.keyStore,
      swap: h.swap,
    );
    final key = newPassphraseKey();
    addTearDown(key.dispose);
    final backup = await deps.backup!.createBackup(key);
    expect(backup.outcome, BackupOutcome.verified);
    expect(backup.manifest!.policyIds, [snapshot.policyId]);
    final staged = await deps.restore!.stageFromOutbox(backup.name!, key);
    expect(staged, isA<StageOk>(), reason: '$staged');
    expect((staged as StageOk).staged.unknownPolicyIds, isEmpty);
    await deps.restore!.discard(staged.staged);
    // Control: a stager without the known IDs reports it.
    final bare = await h
        .restoreService(
          stager: RestoreStager(
            datasetDirectory: h.datasetDir,
            currentSchemaVersion: backup.manifest!.schemaVersion,
          ),
        )
        .stageFromOutbox(backup.name!, key);
    expect((bare as StageOk).staged.unknownPolicyIds, [snapshot.policyId]);
    await h.restoreService().discard(bare.staged);
  });
}

extension on Finder {
  bool get exists => evaluate().isNotEmpty;
}

/// Delegates to [inner] except that every marker write fails.
final class _MarkerWriteFails implements DatasetFileSystem {
  _MarkerWriteFails(this.inner);

  final DatasetFileSystem inner;

  @override
  String get databasePath => inner.databasePath;

  @override
  String get directoryPath => inner.directoryPath;

  @override
  Future<MarkerReadResult> readMarker() => inner.readMarker();

  @override
  Future<void> writeMarker(String contents) async =>
      throw const FileSystemException('simulated marker write failure');

  @override
  Future<DatabaseFiles> databaseFiles() => inner.databaseFiles();

  @override
  Future<List<String>> datasetEntries() => inner.datasetEntries();

  @override
  Future<void> deleteEntry(String name) => inner.deleteEntry(name);

  @override
  Future<void> deleteMarker() => inner.deleteMarker();
}
