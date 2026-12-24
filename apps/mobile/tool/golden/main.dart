import 'package:flutter/services.dart' show PlatformException;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile/core/crypto/sha256.dart';
import 'package:mobile/features/capture/adapters/image_picker_source.dart';
import 'package:mobile/features/capture/adapters/paddle_ocr.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/platform/privacy_cover.dart';

import 'batch.dart';
import 'bank_queue.dart';
import 'editor.dart';
import 'evaluation.dart';
import 'folders.dart';
import 'vault.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Never send framework errors containing financial values to device logs.
  FlutterError.onError = (_) {};
  PlatformDispatcher.instance.onError = (_, _) => true;
  ErrorWidget.builder = (_) => const ColoredBox(
    color: Colors.white,
    child: Center(
      child: Text('Unable to display this screen. Reopen Golden Set.'),
    ),
  );
  runApp(const GoldenApp());
}

const green = Color(0xff155640);

class GoldenApp extends StatelessWidget {
  const GoldenApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'JaiZakat Golden Set',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: green)
          .copyWith(primary: green, surface: const Color(0xfffafbf6)),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    ),
    builder: (context, child) => PrivacyCover(child: child!),
    home: const Library(),
  );
}

class Library extends StatefulWidget {
  const Library({super.key});
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  GoldenVault? vault;
  final engine = PaddleOcr.bundled();
  List<Data> rows = [];
  String? busy = 'Opening encrypted collection…';
  String group = groups.first;
  String? filter;
  bool stop = false;
  @override
  void initState() {
    super.initState();
    open();
  }

  @override
  void dispose() {
    vault?.close();
    super.dispose();
  }

  Future<void> open() async {
    try {
      final db = await GoldenVault.open();
      if (!mounted) {
        db.close();
        return;
      }
      vault = db;
      refresh();
    } catch (_) {
      vault?.close();
      vault = null;
    }
    if (mounted) setState(() => busy = null);
  }

  void refresh() {
    rows = vault!.list()
      ..sort(
        (a, b) => (b['verified'] as String? ?? '').compareTo(
          a['verified'] as String? ?? '',
        ),
      );
  }

  void notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Iterable<String> get knownBanks => rows.expand<String>(
    (r) => [
      if (r['queueBank'] != null) r['queueBank'] as String,
      if (r['truth']?['Bank name'] != null) r['truth']['Bank name'] as String,
    ],
  );
  Future<void> assignQueue(List<Data> queue) async {
    final bank = await chooseBank(
      context,
      title: 'Assign all ${queue.length} images',
      known: knownBanks,
    );
    if (bank == null || !mounted) return;
    try {
      vault!.assignBank(queue, bank);
      setState(refresh);
    } catch (_) {
      notice('Could not update the queue. No changes made.');
    }
  }

  Future<void> chooseSource() async {
    final saved = await picker.invokeMethod<bool>('hasTree') ?? false;
    if (!mounted) return;
    final method = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Add to $group', style: Theme.of(c).textTheme.titleLarge),
              const SizedBox(height: 12),
              for (final (key, icon, title, detail) in [
                if (saved)
                  (
                    'rescan',
                    Icons.refresh,
                    'Scan saved folder',
                    'Find new images without picking it again',
                  ),
                (
                  'photos',
                  Icons.photo_library_outlined,
                  'Select multiple images',
                  'Choose slips or ordinary photos together',
                ),
                (
                  'folder',
                  Icons.folder_open,
                  'Choose parent or bank folder',
                  'Detect banks in this folder and its subfolders',
                ),
                (
                  'single',
                  Icons.add_photo_alternate_outlined,
                  'One image',
                  'Open directly for labeling',
                ),
              ])
                ListTile(
                  leading: Icon(icon),
                  title: Text(title),
                  subtitle: Text(detail),
                  onTap: () => Navigator.pop(c, key),
                ),
              if (saved)
                TextButton(
                  onPressed: () => Navigator.pop(c, 'forget'),
                  child: const Text('Forget saved folder'),
                ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
    if (method == null || !mounted) return;
    if (method == 'single') {
      await edit();
      return;
    }
    if (method == 'forget') {
      await picker.invokeMethod<void>('forget');
      notice('Folder access removed. Saved samples are unchanged.');
      return;
    }
    final folder = method == 'folder' || method == 'rescan';
    final bank = folder
        ? ''
        : await chooseBank(
            context,
            title: 'Which bank are these images from?',
            known: knownBanks,
          );
    if (bank == null || !mounted) return;
    stop = false;
    setState(
      () =>
          busy = folder ? 'Finding images in folder…' : 'Opening image picker…',
    );
    try {
      var count = await picker.invokeMethod<int>(method) ?? -1;
      if (!mounted || count < 0) return;
      if (count == 0) {
        notice('No supported images found.');
        return;
      }
      ImportPlan? plan;
      if (folder) {
        final ranges = await picker.invokeListMethod<dynamic>('directories');
        if (!mounted || ranges == null) return;
        plan = await selectFolders(
          context,
          folderGroups(ranges),
          offerRemember: method == 'folder',
          known: knownBanks,
        );
        if (!mounted || plan == null) return;
        count = plan.indices.length;
      }
      final named =
          bank.isNotEmpty || (plan?.banks.any((b) => b.isNotEmpty) ?? false);
      final limit = await showDialog<int>(
        context: context,
        builder: (c) => SimpleDialog(
          title: Text(
            '${folder
                ? "Selected"
                : bank.isEmpty
                ? "Mixed"
                : bank} · $count image${count == 1 ? "" : "s"} found',
          ),
          contentPadding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
          children: [
            Text(
              'Save encrypted copies in $group for review. This can include ordinary photos.',
            ),
            const SizedBox(height: 8),
            Text(
              !named
                  ? 'Exact duplicates are skipped.'
                  : 'Matching unassigned images in $group will be sorted by bank. Other duplicates stay unchanged.',
            ),
            const SizedBox(height: 16),
            if (count > 20)
              FilledButton(
                onPressed: () => Navigator.pop(c, 20),
                child: const Text('Queue 20 new images'),
              ),
            if (count > 50)
              OutlinedButton(
                onPressed: () => Navigator.pop(c, 50),
                child: const Text('Queue 50 new images'),
              ),
            OutlinedButton(
              onPressed: () => Navigator.pop(c, count),
              child: Text('Queue all ($count)'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (limit == null || !mounted) return;
      if (plan?.remember == true) {
        final kept = await picker.invokeMethod<bool>('remember');
        if (kept != true) {
          notice('Android did not allow future access. Importing once.');
        }
      }
      final report = await enqueue(
        vault: vault!,
        group: group,
        bank: bank,
        bankByIndex: plan?.banks,
        count: count,
        limit: limit,
        read: (index) => picker.invokeMethod<Uint8List>(
          'read',
          plan?.indices[index] ?? index,
        ),
        stopped: () => !mounted || stop,
        progress: (i) => setState(() => busy = 'Importing $i of $count…'),
      );
      notice(report.summary);
    } catch (_) {
      notice('Import interrupted. Already queued images are safe.');
    } finally {
      try {
        await picker.invokeMethod<void>('clear');
      } on PlatformException {
        /* selection expires on exit */
      }
      if (mounted) {
        refresh();
        setState(() => busy = null);
      }
    }
  }

  Future<void> reviewQueue(List<Data> pending) async {
    if (busy != null) return;
    try {
      for (final (index, row) in pending.indexed) {
        if (!mounted) break;
        setState(
          () => busy = 'Reading image ${index + 1} of ${pending.length}…',
        );
        final bytes = vault!.image(row['id']);
        final prediction = await scan(engine, bytes);
        if (!mounted) return;
        final result = await Navigator.push<Data>(
          context,
          MaterialPageRoute(
            builder: (_) => Editor(
              {...row, 'scan': prediction},
              bytes,
              isNew: true,
              position:
                  '${row["queueBank"] ?? "Mixed"} · ${index + 1} of ${pending.length}',
            ),
          ),
        );
        if (!mounted || result == null) break;
        if (result['skip'] == true) continue;
        if (result.isEmpty) {
          vault!.remove(row['id']);
        } else {
          vault!.put(
            row['id'],
            Data.of(result)
              ..remove('id')
              ..remove('queued')
              ..remove('queueBank'),
          );
        }
      }
    } catch (_) {
      notice('Review interrupted. Unverified images are still queued.');
    } finally {
      if (mounted) {
        refresh();
        setState(() {
          filter = null;
          busy = null;
        });
      }
    }
  }

  Future<void> clearQueue(List<Data> pending) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          'Clear ${pending.length} queued copies for ${pending.first["queueBank"] ?? "Unassigned"}?',
        ),
        content: Text(
          'Only unverified copies in $group will be removed. Verified samples and original photos stay on this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Clear queue'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      for (final row in pending) {
        vault!.remove(row['id']);
      }
    } catch (_) {
      notice('Could not remove every queued copy.');
    } finally {
      setState(refresh);
    }
  }

  Future<void> edit([Data? existing]) async {
    if (busy != null) return;
    setState(() => busy = 'Opening sample…');
    try {
      final Uint8List bytes;
      final Data row;
      if (existing == null) {
        final picked = await const ImagePickerSource.gallery().pick();
        if (picked is! ImagePicked) {
          if (picked is! ImageSourceRefused ||
              picked.outcome != ImageSourceOutcome.cancelled) {
            notice('Choose a smaller local JPEG or PNG image.');
          }
          return;
        }
        bytes = picked.bytes;
        if (!mounted) return;
        setState(() => busy = 'Reading on this phone…');
        final id = await compute(sha256Hex, bytes);
        final duplicate = rows.where((r) => r['id'] == id).firstOrNull;
        if (duplicate != null) {
          notice('Already saved in ${duplicate["group"]}. No duplicate added.');
          return;
        }
        row = {
          'id': id,
          'group': group,
          'slip': true,
          'scan': await scan(engine, bytes),
        };
      } else {
        bytes = vault!.image(existing['id']);
        row = existing;
      }
      if (!mounted) return;
      final result = await Navigator.push<Data>(
        context,
        MaterialPageRoute(
          builder: (_) => Editor(row, bytes, isNew: existing == null),
        ),
      );
      if (result == null || !mounted) return;
      if (result.isEmpty) {
        vault!.remove(row['id']);
        notice('Sample removed.');
      } else {
        vault!.put(
          row['id'],
          Data.of(result)..remove('id'),
          image: existing == null ? bytes : null,
        );
        notice(existing == null ? 'Saved to $group.' : 'Label updated.');
      }
      filter = null;
      refresh();
    } catch (_) {
      notice('Could not process this sample. Try again.');
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Future<void> run(List<Data> batch) async {
    if (busy != null) return;
    stop = false;
    final results = <Data>[];
    try {
      for (final row in batch) {
        if (!mounted || stop) break;
        setState(
          () => busy = 'Testing ${results.length + 1} of ${batch.length}…',
        );
        final prediction = await scan(engine, vault!.image(row['id']));
        if (!mounted) return;
        final updated = {...row, 'previous': row['scan'], 'scan': prediction};
        vault!.put(row['id'], Data.of(updated)..remove('id'));
        results.add(updated);
      }
      if (mounted) {
        notice(
          '${results.length} of ${batch.length} tested. ${results.where(passed).length} passed.',
        );
      }
    } catch (_) {
      notice('Test interrupted. Completed results are saved.');
    } finally {
      if (mounted) {
        refresh();
        setState(() => busy = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = pendingFor(rows, group);
    final selected = rows
        .where((r) => r['group'] == group && r['verified'] != null)
        .toList();
    final visible = selected
        .where((r) => filter == null || bankName(r) == filter)
        .toList();
    final labels = selected.map(bankName).toSet().toList()..sort();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Golden Set',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'About this collection',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Private test collection'),
                content: const SingleChildScrollView(
                  child: Text(
                    'Save only images you have permission to use. Verified copies and labels stay encrypted on this phone. Uninstalling removes this collection. Original photos are unchanged.\n\nUse Development for tuning and reserve about one in five images for Holdout. Keep related screenshots together. Holdout hides predictions while labeling.\n\nTests compare fresh readings with your labels. A missing suggestion counts as a miss. Other photos pass when no template matches. No ledger entries are created.',
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: vault == null || busy != null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: FilledButton.icon(
                  onPressed: chooseSource,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Add samples'),
                ),
              ),
            ),
      body: SafeArea(
        child: busy != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 20),
                    Text(busy!),
                    if (busy!.startsWith('Testing') ||
                        busy!.startsWith('Importing'))
                      TextButton(
                        onPressed: stop
                            ? null
                            : () => setState(() => stop = true),
                        child: Text(
                          stop ? 'Stopping…' : 'Stop after this sample',
                        ),
                      ),
                  ],
                ),
              )
            : vault == null
            ? Center(
                child: FilledButton(
                  onPressed: () {
                    setState(() => busy = 'Opening…');
                    open();
                  },
                  child: const Text('Storage unavailable · Retry'),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 26),
                children: [
                  SegmentedButton<String>(
                    segments: [
                      for (final g in groups)
                        ButtonSegment(value: g, label: Text(g)),
                    ],
                    selected: {group},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => setState(() {
                      group = v.first;
                      filter = null;
                    }),
                  ),
                  const SizedBox(height: 18),
                  for (final entry in bankQueues(pending).entries)
                    Card(
                      color: const Color(0xffe6efe4),
                      elevation: 0,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              "${entry.key.isEmpty ? 'Unassigned' : entry.key} · ${entry.value.length} awaiting review",
                              style: text.titleLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              entry.key.isEmpty
                                  ? 'Assign one bank to all, or add each bank folder to sort matching images.'
                                  : 'Bank is prefilled. You can change it on any slip.',
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: () => reviewQueue(entry.value),
                              child: const Text('Review queue'),
                            ),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: () => assignQueue(entry.value),
                                  child: Text(
                                    entry.key.isEmpty
                                        ? 'Assign bank'
                                        : 'Change bank',
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => clearQueue(entry.value),
                                  child: const Text('Clear queue'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (selected.isEmpty && pending.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: green,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.fact_check_outlined,
                            size: 36,
                            color: Color(0xffd9e9a8),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            group == groups.first
                                ? 'Build your first set'
                                : 'Reserve unseen examples',
                            style: text.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            group == groups.first
                                ? 'Start with a clear bank slip. Check the scan once, then reuse your label to test future improvements.'
                                : 'Keep about 20% of your samples here. Label them without seeing the scanner’s guesses.',
                            style: text.bodyLarge?.copyWith(
                              color: Colors.white,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    for (final (icon, title, desc) in [
                      (
                        Icons.photo_library_outlined,
                        'Select images or a folder',
                        'Include bank slips and ordinary photos',
                      ),
                      (
                        Icons.edit_outlined,
                        'Verify the details',
                        'Correct any missing or misread fields',
                      ),
                      (
                        Icons.replay,
                        'Run again',
                        'Compare results with saved labels',
                      ),
                    ])
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(icon, color: green),
                        title: Text(title),
                        subtitle: Text(desc),
                      ),
                  ] else if (selected.isNotEmpty) ...[
                    if (labels.length > 1)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final label in <String?>[null, ...labels])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  selected: filter == label,
                                  label: Text(label ?? 'All'),
                                  onSelected: (_) =>
                                      setState(() => filter = label),
                                ),
                              ),
                          ],
                        ),
                      ),
                    Card(
                      color: const Color(0xffe6efe4),
                      elevation: 0,
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Latest results · ${visible.length} samples',
                                style: text.titleMedium,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final e in scores(visible).entries)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(child: Text(e.key)),
                                    Text(e.value, style: text.titleMedium),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () => run(visible),
                              icon: const Icon(Icons.replay),
                              label: const Text('Retest visible samples'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    for (final row in visible)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          passed(row)
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          color: passed(row) ? green : Colors.brown,
                        ),
                        title: Text(
                          [
                            bankName(row),
                            if ((row['truth']['Layout'] ?? '') != '')
                              row['truth']['Layout'],
                          ].join(' · '),
                        ),
                        subtitle: Text(
                          '${row["scan"]["stage"]} · ${row["scan"]["ms"]} ms\n${row["scan"]["time"].substring(0, 16).replaceFirst("T", " ")}${row["previous"] == null ? "" : " · Retested"}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => edit(row),
                      ),
                  ],
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Icon(Icons.lock_outline, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Saved copies are encrypted on this phone. Only add images you have permission to use.',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  String bankName(Data row) => row['slip'] == false
      ? 'Other photo'
      : row['truth']['Bank name'] ?? row['truth']['Bank'];
}
