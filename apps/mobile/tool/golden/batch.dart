import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mobile/core/crypto/sha256.dart';
import 'package:mobile/features/capture/adapters/image_picker_source.dart';
import 'package:mobile/features/capture/application/ports.dart';

import 'evaluation.dart';
import 'vault.dart';

const picker = MethodChannel('izakat/golden_import');

List<Data> pendingFor(List<Data> rows, String group) =>
    rows.where((r) => r['group'] == group && r['verified'] == null).toList()
      ..sort((a, b) => (a['queued'] as int).compareTo(b['queued'] as int));

class ImportCounts {
  int added = 0, duplicates = 0, skipped = 0, assigned = 0;
  String get summary =>
      '$added queued · $assigned assigned · $duplicates duplicates · $skipped skipped';
}

/// Queue one encrypted image at a time. No ground truth or OCR score exists
/// until the user verifies a sample. Limit refers to *new* images.
Future<ImportCounts> enqueue({
  required GoldenVault vault,
  required String group,
  String bank = '',
  List<String>? bankByIndex,
  required int count,
  required int limit,
  required Future<Uint8List?> Function(int) read,
  required bool Function() stopped,
  required void Function(int) progress,
}) async {
  final known = {for (final r in vault.list()) r['id']: r};
  final counts = ImportCounts();
  final start = DateTime.now().microsecondsSinceEpoch;
  for (int i = 0; i < count && counts.added < limit && !stopped(); i++) {
    progress(i + 1);
    Uint8List? bytes;
    try {
      bytes = await read(i);
    } on PlatformException {
      counts.skipped++;
      continue;
    }
    if (stopped()) break;
    if (bytes == null ||
        bytes.length > maxImageBytes ||
        imageMediaTypeOf(bytes) == null) {
      counts.skipped++;
      continue;
    }
    final id = await compute(sha256Hex, bytes);
    if (stopped()) break;
    final assignedBank = bankByIndex?[i] ?? bank;
    final existing = known[id];
    if (existing != null) {
      if (assignedBank.isNotEmpty &&
          existing['verified'] == null &&
          existing['group'] == group &&
          existing['queueBank'] == null) {
        final updated = {...existing, 'queueBank': assignedBank};
        vault.put(id, Data.of(updated)..remove('id'));
        known[id] = updated;
        counts.assigned++;
        continue;
      }
      counts.duplicates++;
      continue;
    }
    final record = <String, dynamic>{
      if (assignedBank.isNotEmpty) 'queueBank': assignedBank,
      'group': group,
      'queued': start + i,
      'slip': true,
    };
    vault.put(id, record, image: bytes);
    known[id] = record;
    counts.added++;
  }
  return counts;
}
