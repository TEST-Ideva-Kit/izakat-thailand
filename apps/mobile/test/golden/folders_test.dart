import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/golden/folders.dart';

void main() {
  test(
    'folder names use the closest identifiable bank and reject weak matches',
    () {
      for (final (folder, bank) in [
        ('K PLUS', 'KBank'),
        ('kbank_slips', 'KBank'),
        ('K+', 'KBank'),
        ('SCB EASY', 'SCB'),
        ('scbeasy', 'SCB'),
        ('กรุงไทย', 'Krungthai'),
        ('Krungthai NEXT', 'Krungthai'),
        ('Bangkok Bank', 'Bangkok Bank'),
        ('ttb touch', 'ttb'),
        ('MyMo', 'GSB'),
        ('KMA', 'Krungsri'),
        ('KBank and SCB', ''),
        ('Camera', ''),
        ('unrelatedscb', ''),
        ('Slips', ''),
      ]) {
        expect(inferBank(['Pictures', folder, '2026']), bank, reason: folder);
      }
      expect(inferBank(['SCB', 'KBank', 'January']), 'KBank');
    },
  );
  testWidgets('a parent directory preselects only recognized bank ranges', (
    tester,
  ) async {
    final groups = folderGroups([
      {
        'path': ['Pictures', 'SCB'],
        'start': 0,
        'end': 2,
      },
      {
        'path': ['Pictures', 'Camera'],
        'start': 2,
        'end': 20,
      },
      {
        'path': ['Pictures', 'K PLUS', '2026'],
        'start': 20,
        'end': 21,
      },
      {
        'path': ['Pictures', 'SCB', '2025'],
        'start': 21,
        'end': 22,
      },
    ]);
    ImportPlan? plan;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              plan = await selectFolders(
                context,
                groups,
                offerRemember: true,
                known: [],
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Unassigned'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(plan!.banks, ['SCB', 'SCB', 'SCB', 'KBank']);
    expect(plan!.indices, [0, 1, 21, 20]);
    expect(plan!.remember, false);
  });
}
