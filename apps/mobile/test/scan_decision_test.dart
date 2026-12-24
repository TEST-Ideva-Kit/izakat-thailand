import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/capture/domain/scan_decision.dart';

void main() {
  const old = (id: 'a', modified: 100, size: 10);
  const recent = (id: 'b', modified: 200, size: 20);

  ScanDecision decide({
    bool unlocked = true,
    bool automatic = true,
    List<SlipCandidate> candidates = const [old, recent],
    Set<SlipCandidate> processed = const {},
  }) => decideForegroundScan(
    unlocked: unlocked,
    automatic: automatic,
    candidates: candidates,
    processed: processed,
  );

  test('automatic setting on starts newest first', () {
    final decision = decide();
    expect(decision, isA<ScanStart>());
    expect((decision as ScanStart).slips, [recent, old]);
  });

  test('automatic setting off prompts', () {
    final decision = decide(automatic: false);
    expect(decision, isA<ScanPrompt>());
    expect((decision as ScanPrompt).slips, [recent, old]);
  });

  test('nothing new or no candidates shows nothing', () {
    for (final automatic in [true, false]) {
      expect(decide(automatic: automatic, candidates: []), isA<ScanNothing>());
      expect(
        decide(automatic: automatic, processed: {old, recent}),
        isA<ScanNothing>(),
      );
    }
  });

  test('a locked app never scans or prompts', () {
    expect(decide(unlocked: false), isA<ScanNothing>());
    expect(decide(unlocked: false, automatic: false), isA<ScanNothing>());
    expect(
      decideScanNow(unlocked: false, candidates: [old], processed: {}),
      isA<ScanNothing>(),
    );
  });

  test('Scan now starts only new images', () {
    final decision = decideScanNow(
      unlocked: true,
      candidates: [old, recent],
      processed: {recent},
    );
    expect((decision as ScanStart).slips, [old]);
    expect(
      decideScanNow(unlocked: true, candidates: [old], processed: {old}),
      isA<ScanNothing>(),
    );
  });

  test('a changed time or size is offered again', () {
    const touched = (id: 'a', modified: 101, size: 10);
    const resized = (id: 'b', modified: 200, size: 21);
    expect(newSlips([touched, resized], {old, recent}), [resized, touched]);
  });

  test('repeated IDs yield one image, the newest version', () {
    const newer = (id: 'a', modified: 300, size: 10);
    expect(newSlips([old, newer, old], {}), [newer]);
    expect(newSlips([old, newer], {newer}), isEmpty);
  });

  test('equal times are ordered by ID whatever the input order', () {
    const x = (id: 'x', modified: 5, size: 1);
    const y = (id: 'y', modified: 5, size: 1);
    expect(newSlips([y, x], {}), [x, y]);
    expect(newSlips([x, y], {}), [x, y]);
  });

  test('marking processed is idempotent and replaces old versions', () {
    const changed = (id: 'a', modified: 150, size: 10);
    final once = markProcessed({}, old);
    expect(markProcessed(once, old), once);
    final updated = markProcessed(once, changed);
    expect(updated, {changed});
    expect(newSlips([old], updated), [old]);
  });

  test('unprocessed images remain after a partial or declined scan', () {
    final processed = markProcessed({}, recent);
    final decision = decide(automatic: false, processed: processed);
    expect((decision as ScanPrompt).slips, [old]);
  });
}
