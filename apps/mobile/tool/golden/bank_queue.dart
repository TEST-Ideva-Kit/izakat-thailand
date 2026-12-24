import 'package:flutter/material.dart';

import 'evaluation.dart';

/// A queue is a hint for labeling, never a verified field.
Map<String, List<Data>> bankQueues(List<Data> pending) {
  final result = <String, List<Data>>{};
  for (final row in pending) {
    final bank = row['queueBank'] as String? ?? '';
    (result[bank] ??= []).add(row);
  }
  return result;
}

Data bankDefaults(String? name) {
  if (name == null || name.isEmpty) return {};
  if (banks.contains(name) && name != 'Other') return {'Bank': name};
  return {'Bank': 'Other', 'Bank name': name};
}

String canonicalBank(String name) {
  final trimmed = name.trim();
  return banks
          .where((b) => b.toLowerCase() == trimmed.toLowerCase())
          .firstOrNull ??
      trimmed;
}

Future<String?> chooseBank(
  BuildContext context, {
  required String title,
  required Iterable<String> known,
}) async {
  final options = {
    ...banks.where((b) => b != 'Other'),
    ...known.where((b) => b.isNotEmpty),
  };
  final selected = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'The bank will be filled in for each slip. You can correct it during review.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final name in options)
                  ActionChip(
                    label: Text(name),
                    onPressed: () => Navigator.pop(c, name),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Other bank'),
                  onPressed: () => Navigator.pop(c, '\u0000'),
                ),
              ],
            ),
            const Divider(height: 28),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.collections_outlined),
              title: const Text('Mixed or unassigned'),
              subtitle: const Text('Choose the bank separately on each slip'),
              onTap: () => Navigator.pop(c, ''),
            ),
          ],
        ),
      ),
    ),
  );
  if (selected != '\u0000' || !context.mounted) return selected;
  String name = '';
  return showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: const Text('Other bank'),
        content: TextField(
          autofocus: true,
          maxLength: 48,
          decoration: const InputDecoration(labelText: 'Bank name'),
          onChanged: (v) => update(() => name = canonicalBank(v)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: name.isEmpty ? null : () => Navigator.pop(c, name),
            child: const Text('Use bank'),
          ),
        ],
      ),
    ),
  );
}
