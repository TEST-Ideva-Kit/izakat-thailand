import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/golden/batch.dart';
import '../../tool/golden/bank_queue.dart';
import '../../tool/golden/evaluation.dart';
import '../../tool/golden/vault.dart';
import 'vault_test.dart' show MemoryKeyStore;

void main() {
  late Directory dir;
  late GoldenVault vault;
  late MemoryKeyStore keys;
  setUp(() async {
    dir = Directory.systemTemp.createTempSync('golden-batch-');
    keys = MemoryKeyStore();
    vault = await GoldenVault.open(directory: dir, keyStore: keys);
  });
  tearDown(() {
    vault.close();
    dir.deleteSync(recursive: true);
  });
  Uint8List image(int n) => Uint8List.fromList([255, 216, 255, n]);
  Future<ImportCounts> queue(
    List<int> inputs, {
    String bank = '',
    int limit = 100,
    bool holdout = false,
    int? stopAt,
  }) {
    bool stopped = false;
    return enqueue(
      vault: vault,
      bank: bank,
      group: groups[holdout ? 1 : 0],
      count: inputs.length,
      limit: limit,
      read: (i) async {
        if (i == stopAt) stopped = true;
        return switch (inputs[i]) {
          0 => null,
          -1 => Uint8List(2),
          final n => image(n),
        };
      },
      stopped: () => stopped,
      progress: (_) {},
    );
  }

  test(
    'queue survives reopen and deduplicates within and across sets',
    () async {
      final report = await queue([1, 2, 2, 0, -1, 3]);
      expect([report.added, report.duplicates, report.skipped], [3, 1, 2]);
      vault.close();
      vault = await GoldenVault.open(directory: dir, keyStore: keys);
      final pending = pendingFor(vault.list(), groups.first);
      expect(pending.map((r) => vault.image(r['id']).last), [1, 2, 3]);
      vault.put(pending.first['id'], {
        'verified': 'today',
        'group': groups.first,
      });
      expect(pendingFor(vault.list(), groups.first), hasLength(2));
      final more = await queue([1, 2, 3, 4], holdout: true);
      expect(more.added, 1);
      expect(more.duplicates, 3);
      expect(pendingFor(vault.list(), groups.last), hasLength(1));
      expect(vault.list().where((r) => r['verified'] != null), hasLength(1));
    },
  );
  test(
    'limits apply to new samples and interruption preserves prior copies',
    () async {
      await queue([1, 1, 0, 2, 3], limit: 2);
      expect(vault.list(), hasLength(2));
      final report = await queue([1, 2, 3, 4, 5], stopAt: 3);
      expect(report.added, 1);
      expect(vault.list(), hasLength(3));
      final resumed = await queue([1, 2, 3, 4, 5]);
      expect(resumed.added, 2);
      expect(vault.list(), hasLength(5));
    },
  );

  test(
    'bank folders sort old unassigned images without taking other labels',
    () async {
      await queue([1, 2, 3]);
      await queue([4], holdout: true);
      final verified = pendingFor(vault.list(), groups.first).last;
      vault.put(verified['id'], {'group': groups.first, 'verified': 'today'});
      final report = await queue([1, 3, 4, 5], bank: 'SCB');
      expect([report.added, report.assigned, report.duplicates], [1, 1, 2]);
      await queue([1, 2, 6], bank: 'KBank');
      vault.close();
      vault = await GoldenVault.open(directory: dir, keyStore: keys);
      final sets = bankQueues(pendingFor(vault.list(), groups.first));
      expect(sets['SCB']!.map((row) => vault.image(row['id']).last), [1, 5]);
      expect(sets['KBank']!.map((row) => vault.image(row['id']).last), [2, 6]);
      expect(pendingFor(vault.list(), groups.last).single['queueBank'], isNull);
    },
  );
  test(
    'assigning and correcting a bank is atomic and keeps the image',
    () async {
      await queue([1, 2]);
      final rows = pendingFor(vault.list(), groups.first);
      vault.assignBank(rows, 'SCB');
      expect(bankQueues(vault.list())['SCB'], hasLength(2));
      final tagged = pendingFor(vault.list(), groups.first);
      vault.assignBank([tagged.last], 'KBank');
      expect(() => vault.assignBank(tagged, 'GSB'), throwsStateError);
      expect(pendingFor(vault.list(), groups.first).first['queueBank'], 'SCB');
      expect(vault.image(rows.first['id']), image(1));
      expect(bankDefaults('Local bank'), {
        'Bank': 'Other',
        'Bank name': 'Local bank',
      });
      expect(canonicalBank('  scb  '), 'SCB');
    },
  );
}
