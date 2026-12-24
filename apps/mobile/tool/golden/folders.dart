import 'package:flutter/material.dart';

import 'bank_queue.dart';

// Only match complete directory tokens. Never infer a bank from a filename,
// account number, or from unrelated words containing a short bank code.
const aliases = <String, List<String>>{
  'KBank': [
    'kbank',
    'kasikorn',
    'kasikornbank',
    'kplus',
    'กสิกร',
    'กสิกรไทย',
    'ธนาคารกสิกรไทย',
  ],
  'SCB': ['scb', 'scbeasy', 'ไทยพาณิชย์', 'ธนาคารไทยพาณิชย์'],
  'Krungthai': [
    'krungthai',
    'krungthainext',
    'ktb',
    'กรุงไทย',
    'ธนาคารกรุงไทย',
  ],
  'Bangkok Bank': ['bangkokbank', 'bbl', 'bualuang', 'ธนาคารกรุงเทพ'],
  'Krungsri': ['krungsri', 'krungsriapp', 'kma', 'กรุงศรี', 'กรุงศรีอยุธยา'],
  'ttb': ['ttb', 'ttbtouch', 'ทีทีบี'],
  'GSB': ['gsb', 'mymo', 'ออมสิน', 'ธนาคารออมสิน'],
  'BAAC': ['baac', 'baacmobile', 'ธกส'],
  'UOB': ['uob', 'uobtmrw'],
  'CIMB Thai': ['cimbthai', 'cimb'],
  'KKP': ['kkp', 'kkpmobile'],
};

String inferBank(List<String> path) {
  for (final name in path.reversed) {
    final words = name
        .toLowerCase()
        .replaceAll('k+', 'kplus')
        .split(RegExp('[^a-z0-9ก-๙]+'))
        .where((s) => s.isNotEmpty)
        .toList();
    final tokens = {
      for (int i = 0; i < words.length; i++)
        for (int j = 1; j <= 3 && i + j <= words.length; j++)
          words.sublist(i, i + j).join(),
    };
    final hits = <String>{};
    for (final entry in aliases.entries) {
      if (entry.value.any(
        (a) =>
            tokens.contains(a) ||
            tokens.contains('${a}slip') ||
            tokens.contains('${a}slips'),
      )) {
        hits.add(entry.key);
      }
    }
    if (hits.isNotEmpty) return hits.singleOrNull ?? '';
  }
  return '';
}

Map<String, List<int>> folderGroups(List<dynamic> ranges) {
  final result = <String, List<int>>{};
  for (final r in ranges) {
    final bank = inferBank(List<String>.from(r['path'] as List));
    (result[bank] ??= []).addAll(
      Iterable<int>.generate(
        r['end'] - r['start'],
        (i) => (r['start'] as int) + i,
      ),
    );
  }
  return result;
}

typedef ImportPlan = ({List<int> indices, List<String> banks, bool remember});
Future<ImportPlan?> selectFolders(
  BuildContext context,
  Map<String, List<int>> folders, {
  required bool offerRemember,
  required Iterable<String> known,
}) async {
  final chosen = folders.keys.where((key) => key.isNotEmpty).toSet();
  final names = {for (final key in folders.keys) key: key};
  bool remember = false;
  return showDialog<ImportPlan>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, update) => AlertDialog(
        title: const Text('Review bank folders'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Based on folder names. Select the groups to import or tap the pencil to correct a bank.',
              ),
              for (final entry in folders.entries)
                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: chosen.contains(entry.key),
                        onChanged: (v) => update(() {
                          if (v == true) {
                            chosen.add(entry.key);
                          } else {
                            chosen.remove(entry.key);
                          }
                        }),
                        title: Text(
                          names[entry.key]!.isEmpty
                              ? 'Unassigned'
                              : names[entry.key]!,
                        ),
                        subtitle: Text('${entry.value.length} images'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Change suggested bank',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        final name = await chooseBank(
                          c,
                          title: 'Assign ${entry.value.length} images',
                          known: known,
                        );
                        if (name != null && c.mounted) {
                          update(() {
                            names[entry.key] = name;
                            chosen.add(entry.key);
                          });
                        }
                      },
                    ),
                  ],
                ),
              if (offerRemember) ...[
                const Divider(),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: remember,
                  onChanged: (v) => update(() => remember = v!),
                  title: const Text('Remember this folder'),
                  subtitle: const Text(
                    'Keep read access for future scans. Replaces any saved folder.',
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: chosen.isEmpty
                ? null
                : () {
                    final indices = <int>[], banks = <String>[];
                    for (final key in chosen) {
                      indices.addAll(folders[key]!);
                      banks.addAll(
                        List.filled(folders[key]!.length, names[key]!),
                      );
                    }
                    Navigator.pop(c, (
                      indices: indices,
                      banks: banks,
                      remember: remember,
                    ));
                  },
            child: const Text('Continue'),
          ),
        ],
      ),
    ),
  );
}
