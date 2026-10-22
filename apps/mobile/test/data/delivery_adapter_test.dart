// 005 T029: the approved delivery (share_plus) and import (file_selector)
// adapters behind ExportDeliveryPort and DocumentImportPort, over fake
// plugin method channels (host only; the Android and iOS plugin sides run
// on emulators, T018/T024). Delivery writes the bytes to
// `outbox/tmp/<name>` only for the hand-off and deletes that file, and the
// copy the Android plugin makes, when the share sheet returns. Import hands
// the chosen file to the restore stager as a stream, deletes the picker's
// copy once read, and staging refuses a container above the size cap while
// it is copied. A backup delivered from one install is imported, staged
// and restored on another (cross-device recovery on the host). Synthetic
// data only.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/storage_lifecycle.dart';
import 'package:mobile/features/recovery/adapters/file_selector_import.dart';
import 'package:mobile/features/recovery/adapters/share_sheet_delivery.dart';
import 'package:mobile/features/recovery/application/backup_service.dart';
import 'package:mobile/features/recovery/application/ports.dart';
import 'package:mobile/features/recovery/application/restore_service.dart';
import 'package:mobile/features/recovery/data/restore_stager.dart';
import 'package:path/path.dart' as p;

import '../support/recovery_harness.dart';

const _share = MethodChannel('dev.fluttercommunity.plus/share');
const _selector = MethodChannel('plugins.flutter.io/file_selector');

void _mock(MethodChannel channel, Future<Object?> Function(MethodCall)? h) =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, h);

Map<Object?, Object?> _args(MethodCall call) =>
    call.arguments as Map<Object?, Object?>;

Future<Uint8List> _drain(Stream<List<int>> stream) async {
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    bytes.add(chunk);
  }
  return bytes.takeBytes();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late String tmp;
  late String pluginCopies;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('izakat_delivery_');
    tmp = p.join(root.path, 'izakat_dataset', 'outbox', 'tmp');
    pluginCopies = p.join(root.path, 'cache', 'share_plus');
  });

  tearDown(() async {
    _mock(_share, null);
    _mock(_selector, null);
    await root.delete(recursive: true);
  });

  ShareSheetDelivery delivery() => ShareSheetDelivery(
    outboxTmpDirectory: tmp,
    pluginCopyDirectory: pluginCopies,
  );

  /// Fakes the share channel. [answer] is the plugin's reply; the handler
  /// records what the file held at hand-off time and, like the Android
  /// plugin, leaves a copy under [pluginCopies].
  List<(Map<Object?, Object?>, Uint8List)> fakeShare(
    FutureOr<Object?> Function() answer,
  ) {
    final seen = <(Map<Object?, Object?>, Uint8List)>[];
    _mock(_share, (call) async {
      expect(call.method, 'share');
      final args = _args(call);
      final path = (args['paths']! as List<Object?>).single! as String;
      final bytes = File(path).readAsBytesSync();
      seen.add((args, bytes));
      Directory(pluginCopies).createSync(recursive: true);
      File(p.join(pluginCopies, p.basename(path))).writeAsBytesSync(bytes);
      return answer();
    });
    return seen;
  }

  group('ShareSheetDelivery', () {
    test('a backup is shared from outbox/tmp/<name> with its type; the '
        'file and the plugin copy are gone when the sheet returns', () async {
      final seen = fakeShare(() => 'com.example.files/.Save');
      final bytes = Uint8List.fromList(List.generate(300, (i) => i % 256));
      const name = 'izakat-backup-20261022-0900.izkbak';
      final outcome = await delivery().deliver(
        name: name,
        mediaType: ExportMediaType.backup,
        bytes: bytes,
      );
      expect(outcome, DeliveryOutcome.delivered);
      final (args, shared) = seen.single;
      expect(args['paths'], [p.join(tmp, name)]);
      expect(args['mimeTypes'], ['application/octet-stream']);
      expect(args.containsKey('text'), isFalse);
      expect(args.containsKey('uri'), isFalse);
      expect(shared, bytes);
      expect(File(p.join(tmp, name)).existsSync(), isFalse);
      expect(File(p.join(pluginCopies, name)).existsSync(), isFalse);
      expect(Directory(tmp).listSync(), isEmpty);
    });

    test(
      'a dismissed sheet is "cancelled"; plaintext CSV is deleted too',
      () async {
        final seen = fakeShare(() => '');
        const name = 'izakat-transactions-20261022.csv';
        final csv = Uint8List.fromList('a,b\n1,2\n'.codeUnits);
        expect(
          await delivery().deliver(
            name: name,
            mediaType: ExportMediaType.csv,
            bytes: csv,
          ),
          DeliveryOutcome.cancelled,
        );
        expect(seen.single.$1['mimeTypes'], ['text/csv']);
        expect(seen.single.$2, csv);
        expect(File(p.join(tmp, name)).existsSync(), isFalse);
        expect(File(p.join(pluginCopies, name)).existsSync(), isFalse);
      },
    );

    test('a sheet that cannot report the choice is "delivered" (it was '
        'shown with the file); a plugin error is "failed"; both delete the '
        'file', () async {
      const name = 'izakat-backup-20261022-0901.izkbak';
      final bytes = Uint8List.fromList([1, 2, 3]);
      fakeShare(() => null);
      expect(
        await delivery().deliver(
          name: name,
          mediaType: ExportMediaType.backup,
          bytes: bytes,
        ),
        DeliveryOutcome.delivered,
      );
      expect(File(p.join(tmp, name)).existsSync(), isFalse);

      fakeShare(() => throw PlatformException(code: 'error'));
      expect(
        await delivery().deliver(
          name: name,
          mediaType: ExportMediaType.backup,
          bytes: bytes,
        ),
        DeliveryOutcome.failed,
      );
      expect(File(p.join(tmp, name)).existsSync(), isFalse);
      expect(File(p.join(pluginCopies, name)).existsSync(), isFalse);

      _mock(_share, (call) async => throw MissingPluginException());
      expect(
        await delivery().deliver(
          name: name,
          mediaType: ExportMediaType.backup,
          bytes: bytes,
        ),
        DeliveryOutcome.notAvailableInThisBuild,
      );
      expect(File(p.join(tmp, name)).existsSync(), isFalse);
    });

    test('a name that is not a plain file name is refused before anything '
        'is written or shared', () async {
      final seen = fakeShare(() => 'x');
      for (final name in ['', '../escape.csv', '.hidden', 'a/b.csv']) {
        expect(
          await delivery().deliver(
            name: name,
            mediaType: ExportMediaType.csv,
            bytes: Uint8List.fromList([1]),
          ),
          DeliveryOutcome.failed,
          reason: name,
        );
      }
      expect(seen, isEmpty);
      expect(Directory(tmp).existsSync(), isFalse);
      expect(
        File(p.join(root.path, 'izakat_dataset', 'outbox', 'escape.csv'))
            .existsSync(),
        isFalse,
      );
    });

    test(
      'a stale file of the same name is replaced, not appended to',
      () async {
        const name = 'izakat-backup-20261022-0902.izkbak';
        Directory(tmp).createSync(recursive: true);
        File(p.join(tmp, name)).writeAsBytesSync(List.filled(50, 7));
        final seen = fakeShare(() => 'x');
        await delivery().deliver(
          name: name,
          mediaType: ExportMediaType.backup,
          bytes: Uint8List.fromList([1, 2]),
        );
        expect(seen.single.$2, [1, 2]);
        expect(File(p.join(tmp, name)).existsSync(), isFalse);
      },
    );
  });

  group('FileSelectorImport', () {
    late List<MethodCall> calls;

    void fakeSelector(Object? Function() answer) {
      calls = [];
      _mock(_selector, (call) async {
        calls.add(call);
        return answer();
      });
    }

    String pickerCopy(List<int> bytes) {
      final dir = Directory(p.join(root.path, 'cache', 'picker-copy'))
        ..createSync(recursive: true);
      return (File(
        p.join(dir.path, 'chosen.izkbak'),
      )..writeAsBytesSync(bytes)).path;
    }

    test('the chosen file is streamed once and the picker copy is deleted '
        'after it is read; any file type may be chosen', () async {
      final bytes = List.generate(5000, (i) => i % 251);
      final path = pickerCopy(bytes);
      fakeSelector(() => [path]);
      final result = await const FileSelectorImport().pickBackup();
      expect(result, isA<DocumentPicked>());
      expect('$result', 'DocumentPicked');
      final args = _args(calls.single);
      expect(calls.single.method, 'openFile');
      expect(args['multiple'], isFalse);
      expect(args['acceptedTypeGroups'], isEmpty);
      expect(File(path).existsSync(), isTrue, reason: 'not read yet');
      expect(await _drain((result as DocumentPicked).bytes), bytes);
      expect(File(path).existsSync(), isFalse);
    });

    test('a stream cancelled part-way still deletes the copy', () async {
      final path = pickerCopy(List.filled(200000, 1));
      fakeSelector(() => [path]);
      final result = await const FileSelectorImport().pickBackup();
      final stream = (result as DocumentPicked).bytes;
      await stream.first;
      expect(File(path).existsSync(), isFalse);
    });

    test('closing the picker is "cancelled"; a plugin error is "failed"; no '
        'plugin is "unavailable"', () async {
      fakeSelector(() => null);
      expect(
        '${await const FileSelectorImport().pickBackup()}',
        'DocumentImportRefused(cancelled)',
      );
      fakeSelector(() => throw PlatformException(code: 'error'));
      expect(
        '${await const FileSelectorImport().pickBackup()}',
        'DocumentImportRefused(failed)',
      );
      fakeSelector(() => throw MissingPluginException());
      expect(
        '${await const FileSelectorImport().pickBackup()}',
        'DocumentImportRefused(unavailable)',
      );
    });

    test('a file that cannot be read gives a stream error, which staging '
        'reports as "ioFailure"', () async {
      fakeSelector(() => [p.join(root.path, 'missing.izkbak')]);
      final result = await const FileSelectorImport().pickBackup();
      final h = await RecoveryHarness.create();
      addTearDown(h.dispose);
      final key = restoreKey();
      addTearDown(key.dispose);
      final staged = await h.stager().stage(
        (result as DocumentPicked).bytes,
        key,
      );
      expect('$staged', 'StageFailed(ioFailure)');
      expect(h.listUnder('staging'), isEmpty);
    });
  });

  group('staging size cap', () {
    test('the production cap is 1 GiB', () {
      expect(maxBackupContainerBytes, 1024 * 1024 * 1024);
    });

    test('a container above the cap is refused while it is copied: the '
        'source is cancelled, staging is removed and the outcome is '
        '"notABackup"', () async {
      final h = await RecoveryHarness.create();
      addTearDown(h.dispose);
      var emitted = 0;
      var cancelled = false;
      final source = StreamController<List<int>>();
      source
        ..onListen = () {
          Future<void> pump() async {
            while (!cancelled && emitted < 100) {
              emitted++;
              source.add(Uint8List(64));
              await Future<void>.delayed(Duration.zero);
            }
            if (!cancelled) await source.close();
          }

          unawaited(pump());
        }
        ..onCancel = () => cancelled = true;
      final key = restoreKey();
      addTearDown(key.dispose);
      final stager = RestoreStager(
        datasetDirectory: h.datasetDir,
        currentSchemaVersion: 3,
        maxContainerBytes: 200,
      );
      final result = await stager.stage(source.stream, key);
      expect('$result', 'StageFailed(notABackup)');
      expect(cancelled, isTrue);
      expect(emitted, lessThan(10));
      expect(h.listUnder('staging'), isEmpty);
    });

    test(
      'a container of exactly the cap is copied in full and validated',
      () async {
        final h = await RecoveryHarness.create();
        addTearDown(h.dispose);
        final key = restoreKey();
        addTearDown(key.dispose);
        final stager = RestoreStager(
          datasetDirectory: h.datasetDir,
          currentSchemaVersion: 3,
          maxContainerBytes: 200,
        );
        var read = 0;
        final source = Stream.fromIterable([Uint8List(100), Uint8List(100)])
            .map((chunk) {
              read += chunk.length;
              return chunk;
            });
        // Read in full, then refused by V1 (no magic), not by the cap.
        expect('${await stager.stage(source, key)}', 'StageFailed(notABackup)');
        expect(read, 200);
        expect(h.listUnder('staging'), isEmpty);
      },
    );
  });

  test('cross-device recovery on the host: a backup shared from one install '
      'is imported on another, staged from the stream and restored; no '
      'temporary file is left on either side', () async {
    final source = await RecoveryHarness.create();
    addTearDown(source.dispose);
    await source.seed();
    final created = await source.backupService().createBackup(
      newPassphraseKey(),
    );
    expect(created.outcome, BackupOutcome.verified);
    final backedUp = await source.dumpLive();

    // Install A shares the verified container; the "other app" keeps it.
    late Uint8List received;
    _mock(_share, (call) async {
      final path = (_args(call)['paths']! as List<Object?>).single! as String;
      received = File(path).readAsBytesSync();
      return 'com.example.files/.Save';
    });
    final container = source.outbox.fileFor(created.name!).readAsBytesSync();
    expect(
      await ShareSheetDelivery(outboxTmpDirectory: source.outbox.tmpPath)
          .deliver(
            name: created.name!,
            mediaType: ExportMediaType.backup,
            bytes: container,
          ),
      DeliveryOutcome.delivered,
    );
    expect(received, container);
    expect(source.listUnder('outbox/tmp'), isEmpty);

    // Install B: a different dataset, which the import replaces.
    final target = await RecoveryHarness.create();
    addTearDown(target.dispose);
    target.launch();
    expect((await target.lifecycle.createDataset()).phase, StoragePhase.open);
    final copyDir = Directory(p.join(target.root.path, 'cache', 'x'))
      ..createSync(recursive: true);
    final picked = File(p.join(copyDir.path, created.name!))
      ..writeAsBytesSync(received);
    _mock(_selector, (call) async => [picked.path]);
    final imported = await const FileSelectorImport().pickBackup();
    final key = restoreKey();
    addTearDown(key.dispose);
    final service = target.restoreService();
    final staged = await service.stageFromStream(
      (imported as DocumentPicked).bytes,
      key,
    );
    expect(staged, isA<StageOk>(), reason: '$staged');
    expect(picked.existsSync(), isFalse);
    final ok = (staged as StageOk).staged;
    final replaced = await service.replace(ok, key, ReplaceConfirmation(ok));
    expect(replaced, isA<RestoreCompleted>(), reason: '$replaced');
    final restored = await target.dumpLive();
    for (final table in backedUp.keys) {
      if (table == 'dataset_meta' || table == 'restore_provenance') continue;
      expect(restored[table], backedUp[table], reason: table);
    }
    expect(target.listUnder('staging'), isEmpty);
    expect(target.listUnder('outbox/tmp'), isEmpty);
  });
}
