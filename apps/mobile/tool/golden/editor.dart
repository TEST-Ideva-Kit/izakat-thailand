import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:mobile/features/capture/presentation/capture_review_screen.dart'
    show PaymentCalendar;

import 'evaluation.dart';
import 'bank_queue.dart';

class Editor extends StatefulWidget {
  const Editor(
    this.row,
    this.image, {
    required this.isNew,
    this.position,
    super.key,
  });
  final Data row;
  final Uint8List image;
  final bool isNew;
  final String? position;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final Data row = widget.row;
  late final Data scan = row['scan'];
  late final Data initial = widget.isNew
      ? {
          if (row['group'] != groups.last) ...scan,
          ...bankDefaults(row['queueBank']),
        }
      : row['truth'];
  late final values = {
    for (final k in [
      'Amount',
      'Currency',
      'Reference',
      'Layout',
      'Sender',
      'Recipient',
      'Bank name',
    ])
      k: TextEditingController(text: initial[k] ?? ''),
  };
  late String? date = initial['Payment date'];
  late bool slip = row['slip'];
  late String? bank = initial['Bank'];
  late String? type = initial['Type'];
  bool checked = false;
  String? error;
  final form = GlobalKey<FormState>();
  late final image = MemoryImage(widget.image);
  @override
  void dispose() {
    for (final c in values.values) {
      c.dispose();
    }
    image.evict();
    super.dispose();
  }

  String value(String k) => values[k]!.text.trim();
  Future<void> pick() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 100);
    final current = DateTime.tryParse(date ?? '') ?? now;
    final chosen = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: now,
      initialDate: current.isAfter(now) || current.isBefore(first)
          ? now
          : current,
      calendarDelegate: PaymentCalendar(now.year),
    );
    if (mounted && chosen != null) {
      setState(() {
        date = chosen.toIso8601String().split('T').first;
        checked = false;
      });
    }
  }

  void save() {
    FocusScope.of(context).unfocus();
    if (slip &&
        (!form.currentState!.validate() ||
            date == null ||
            type == null ||
            bank == null)) {
      setState(
        () =>
            error = 'Check the bank, type, amount, currency and payment date.',
      );
      return;
    }
    if (!checked) {
      setState(() => error = 'Verify the label against the image first.');
      return;
    }
    final truth = <String, dynamic>{
      if (slip) ...{
        'Bank': bank,
        'Type': type,
        'Payment date': date,
        'Amount': decimal(value('Amount'), value('Currency')),
        'Currency': value('Currency').toUpperCase(),
        for (final key in [
          'Layout',
          'Reference',
          'Sender',
          'Recipient',
          if (bank == 'Other') 'Bank name',
        ])
          key: value(key),
      },
    };
    Navigator.pop(context, {
      ...row,
      'slip': slip,
      'truth': truth,
      'verified': DateTime.now().toIso8601String(),
    });
  }

  Widget field(String name, {String? hint, bool required = false}) =>
      TextFormField(
        controller: values[name],
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        keyboardType: name == 'Amount'
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        textCapitalization: name == 'Currency'
            ? TextCapitalization.characters
            : TextCapitalization.none,
        decoration: InputDecoration(labelText: name, hintText: hint),
        validator: (_) {
          if (name == 'Amount' &&
              decimal(value(name), value('Currency')) == null) {
            return 'Check value';
          }
          if (name == 'Currency' &&
              !RegExp(r'^[A-Z]{3}$').hasMatch(value(name).toUpperCase())) {
            return 'Use a code';
          }
          if (required && value(name).isEmpty) return 'Required';
          return null;
        },
      );
  Widget menu(
    String name,
    List<String> options,
    String? selected,
    ValueChanged<String?> onChange,
  ) => DropdownButtonFormField<String>(
    initialValue: selected,
    isExpanded: true,
    decoration: InputDecoration(labelText: name),
    items: [
      for (final v in options) DropdownMenuItem(value: v, child: Text(v)),
    ],
    onChanged: (v) => setState(() {
      checked = false;
      onChange(v);
    }),
    validator: (v) => v == null ? 'Choose one' : null,
  );
  void preview() => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Original image'),
          leading: CloseButton(onPressed: () => Navigator.pop(context)),
        ),
        body: Center(
          child: InteractiveViewer(maxScale: 7, child: Image(image: image)),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    final hold = row['group'] == groups.last;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.position ?? (widget.isNew ? 'Label sample' : 'Review label'),
        ),
        actions: [TextButton(onPressed: preview, child: const Text('Zoom'))],
      ),
      body: Form(
        key: form,
        onChanged: () {
          if (checked) setState(() => checked = false);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: preview,
                child: Container(
                  height: 205,
                  decoration: BoxDecoration(
                    color: const Color(0xffe4ece5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Image(
                    image: image,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Center(
                      child: Text(
                        'Image cannot be displayed. Skip or remove this sample.',
                      ),
                    ),
                  ),
                ),
              ),
              gap,
              Text(
                '${row["group"]}  ·  ${hold ? "Blind labeling" : scan["stage"]}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              gap,
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Bank slip')),
                  ButtonSegment(value: false, label: Text('Other photo')),
                ],
                selected: {slip},
                onSelectionChanged: (v) => setState(() {
                  slip = v.first;
                  checked = false;
                }),
              ),
              gap,
              if (slip) ...[
                if (!hold) ...[
                  Text(
                    'Scanner suggestions',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final k in targets)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            k == 'Currency' && scan['currencySuggested'] == true
                                ? 'Currency (SCB layout, verify)'
                                : k,
                          ),
                        ),
                        Text(scan[k]?.toString() ?? 'Missing'),
                      ],
                    ),
                  gap,
                ],
                Text(
                  'Verified details',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                gap,
                menu('Bank', banks, bank, (v) => bank = v),
                gap,
                if (bank == 'Other') ...[
                  field('Bank name', required: true),
                  gap,
                ],
                menu('Type', types, type, (v) => type = v),
                gap,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: field('Amount')),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: field('Currency', hint: 'THB')),
                  ],
                ),
                gap,
                OutlinedButton.icon(
                  onPressed: pick,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    date == null
                        ? 'Choose payment date'
                        : 'Payment date   $date',
                  ),
                ),
                gap,
                field('Layout', hint: 'Optional, e.g. mobile v1'),
                gap,
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Optional details'),
                  children: [
                    for (final k in ['Reference', 'Sender', 'Recipient']) ...[
                      field(k),
                      gap,
                    ],
                  ],
                ),
              ] else
                const Text(
                  'Use this image to check whether the scanner mistakes ordinary photos for slips.',
                ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: checked,
                onChanged: (v) => setState(() {
                  checked = v!;
                  error = null;
                }),
                title: Text(
                  slip
                      ? 'I verified these details against the slip.'
                      : 'I verified this is not a bank slip.',
                ),
              ),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              gap,
              FilledButton(
                onPressed: save,
                child: Text(
                  widget.position != null
                      ? 'Save & continue'
                      : widget.isNew
                      ? 'Save verified sample'
                      : 'Update label',
                ),
              ),
              if (widget.position != null)
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, <String, dynamic>{'skip': true}),
                  child: const Text('Skip for now'),
                ),
              if (!widget.isNew || widget.position != null)
                TextButton(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Remove sample?'),
                        content: const Text(
                          'Deletes the saved copy and its label. Your original photo stays on your phone.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Remove'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true && context.mounted) {
                      Navigator.pop(context, <String, dynamic>{});
                    }
                  },
                  child: const Text('Remove sample'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
