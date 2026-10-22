// On-device OCR evaluation kit for the PaddleOCR spike (005 T027 spike).
// The phone's owner runs it on their own phone with their own slips; it is
// never run on shared or CI devices and never ships (integration_test only).
// Steps: specs/005-capture-recovery/validation/ocr-spike.md, "Real-slip
// evaluation kit".
//
//   flutter drive --profile --driver=test_driver/integration_test.dart \
//     --target=integration_test/ocr_slip_eval_test.dart -d <device>
//
// The evaluator picks slips in the system photo picker, then, for each slip
// and field (amount, date, reference), taps the candidate the engine read
// that matches the slip exactly, "None matches", or "Not on this slip".
// Output: only `OCR-EVAL` lines with per-field counts and timings. No slip
// image, recognised text or value is printed, saved or sent anywhere: the
// picker's temporary copies are deleted after reading, and nothing here
// opens a socket.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/features/capture/adapters/onnx_ocr_inference.dart';
import 'package:mobile/features/capture/adapters/paddle_ocr.dart';
import 'package:mobile/features/capture/application/ports.dart';

import 'support/ocr_eval_candidates.dart';

/// Per-field verdict counts.
final class _Counts {
  int correct = 0;
  int incorrect = 0;
  int notOnSlip = 0;
}

final class _Summary {
  final Map<EvalField, _Counts> fields = {
    for (final f in EvalField.values) f: _Counts(),
  };
  final List<int> recognitionMs = [];
  int loadMs = 0;
  int images = 0;
  int notRecognized = 0;
}

int _percentile(List<int> sorted, double p) => sorted.isEmpty
    ? 0
    : sorted[((sorted.length - 1) * p).round().clamp(0, sorted.length - 1)];

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('OCR slip evaluation (owner-run, on device)', (tester) async {
    binding
      ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive
      // Real taps reach the widgets: the evaluator answers on the phone.
      ..shouldPropagateDevicePointerEvents = true;
    final done = Completer<_Summary>();
    await tester.pumpWidget(
      MaterialApp(home: _EvalScreen(onDone: done.complete)),
    );
    final summary = await done.future;
    final mode = kReleaseMode
        ? 'release'
        : kProfileMode
        ? 'profile'
        : 'debug';
    final times = [...summary.recognitionMs]..sort();
    debugPrint(
      'OCR-EVAL platform=${Platform.operatingSystem} mode=$mode '
      'engine=${PaddleOcr.engineVersion}',
    );
    debugPrint(
      'OCR-EVAL images=${summary.images} '
      'not_recognized=${summary.notRecognized} load_ms=${summary.loadMs}',
    );
    debugPrint(
      'OCR-EVAL latency_ms p50=${_percentile(times, 0.5)} '
      'p95=${_percentile(times, 0.95)} max=${times.isEmpty ? 0 : times.last}',
    );
    for (final MapEntry(key: field, value: c) in summary.fields.entries) {
      debugPrint(
        'OCR-EVAL ${field.name} correct=${c.correct} '
        'incorrect=${c.incorrect} not_on_slip=${c.notOnSlip}',
      );
    }
  }, timeout: Timeout.none);
}

class _EvalScreen extends StatefulWidget {
  const _EvalScreen({required this.onDone});

  final void Function(_Summary) onDone;

  @override
  State<_EvalScreen> createState() => _EvalScreenState();
}

class _EvalScreenState extends State<_EvalScreen> {
  final _summary = _Summary();
  final List<Uint8List> _slips = [];
  PaddleOcr? _ocr;
  String _status = 'Pick your slips to start.';
  bool _busy = false;
  int _index = 0;
  Uint8List? _image;
  List<String> _lines = const [];
  int _field = 0;

  Future<void> _pick() async {
    setState(() => _busy = true);
    final picked = await ImagePicker().pickMultiImage(
      requestFullMetadata: false,
    );
    for (final file in picked) {
      _slips.add(await file.readAsBytes());
      // Delete the picker's temporary copy; the bytes stay in memory only.
      try {
        await File(file.path).delete();
      } on FileSystemException {
        // Already gone.
      }
    }
    if (_slips.isEmpty) {
      setState(() {
        _busy = false;
        _status = 'No slips picked.';
      });
      return;
    }
    final load = Stopwatch()..start();
    final models = await loadBundledPaddleModels();
    _summary.loadMs = load.elapsedMilliseconds;
    _ocr = PaddleOcr(load: () async => models);
    await _next();
  }

  Future<void> _next() async {
    if (_index >= _slips.length) {
      setState(() => _status = 'Done. Counts are in the console.');
      widget.onDone(_summary);
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Reading slip ${_index + 1} of ${_slips.length}…';
    });
    final bytes = _slips[_index];
    final clock = Stopwatch()..start();
    final result = await _ocr!.recognize(bytes);
    _summary
      ..recognitionMs.add(clock.elapsedMilliseconds)
      ..images += 1;
    final lines = switch (result) {
      OcrRecognized(:final text) => text.lines,
      OcrNotRecognized() => const <String>[],
    };
    if (result is OcrNotRecognized) _summary.notRecognized++;
    setState(() {
      _busy = false;
      _image = bytes;
      _lines = lines;
      _field = 0;
    });
  }

  void _answer({bool? correct}) {
    final counts = _summary.fields[EvalField.values[_field]]!;
    switch (correct) {
      case true:
        counts.correct++;
      case false:
        counts.incorrect++;
      case null:
        counts.notOnSlip++;
    }
    if (_field + 1 < EvalField.values.length) {
      setState(() => _field++);
      return;
    }
    // Forget this slip before moving on.
    _slips[_index] = Uint8List(0);
    _index++;
    _image = null;
    _lines = const [];
    unawaited(_next());
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final field = EvalField.values[_field];
    return Scaffold(
      appBar: AppBar(title: const Text('OCR slip evaluation')),
      body: SafeArea(
        child: image == null || _busy
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_status),
                    const SizedBox(height: 16),
                    if (!_busy && _ocr == null)
                      FilledButton(
                        onPressed: _pick,
                        child: const Text('Pick slips'),
                      ),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: InteractiveViewer(child: Image.memory(image)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Slip ${_index + 1}/${_slips.length}: which value is '
                      'the ${field.name} on the slip, exactly?',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final candidate in evalCandidates(field, _lines))
                        OutlinedButton(
                          onPressed: () => _answer(correct: true),
                          child: Text(candidate),
                        ),
                      FilledButton.tonal(
                        onPressed: () => _answer(correct: false),
                        child: const Text('None matches'),
                      ),
                      TextButton(
                        onPressed: () => _answer(),
                        child: const Text('Not on this slip'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
      ),
    );
  }
}
