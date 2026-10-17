// Host widget tests for the T004 Dart privacy cover. Native snapshot covers
// (Android FLAG_SECURE, iOS cover view) are checked on device separately.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/platform/privacy_cover.dart';

const String _synthetic = 'SYNTHETIC-T004-BALANCE-12345';

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  final TextEditingController draft = TextEditingController();

  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text(_synthetic),
      TextField(controller: draft),
      Text('submit=${PrivacyCover.allowsSubmission(context)}'),
    ],
  );
}

Future<void> _move(WidgetTester tester, List<AppLifecycleState> states) async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pump();
}

const _toBackground = [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
];
const _toForeground = [
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
];

void main() {
  late List<String> calls;

  Future<void> pumpCover(
    WidgetTester tester, {
    PrivacyLifecycleCallback? onBackground,
    PrivacyLifecycleCallback? onForeground,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrivacyCover(
            onBackground:
                onBackground ??
                () async {
                  calls.add('background');
                },
            onForeground:
                onForeground ??
                () async {
                  calls.add('foreground');
                },
            child: const _Probe(),
          ),
        ),
      ),
    );
  }

  setUp(() => calls = []);

  testWidgets('inactive covers content in the next frame', (tester) async {
    await pumpCover(tester);
    expect(find.text(_synthetic), findsOneWidget);
    expect(find.text('submit=true'), findsOneWidget);
    expect(find.byKey(PrivacyCover.coverKey), findsNothing);

    await _move(tester, [AppLifecycleState.inactive]);
    expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
    expect(find.text(_synthetic), findsNothing, reason: 'offstage');
    expect(
      find.text('submit=false', skipOffstage: false),
      findsOneWidget,
      reason: 'submissions refused while concealed',
    );
    expect(calls, isEmpty, reason: 'inactive alone does not close the DB');

    await _move(tester, [AppLifecycleState.resumed]);
    expect(find.byKey(PrivacyCover.coverKey), findsNothing);
    expect(find.text(_synthetic), findsOneWidget);
    expect(calls, isEmpty);
  });

  testWidgets('background closes once; foreground reloads before reveal', (
    tester,
  ) async {
    final closing = Completer<void>();
    await pumpCover(
      tester,
      onBackground: () async {
        calls.add('background:start');
        await closing.future;
        calls.add('background:done');
      },
    );

    await _move(tester, _toBackground);
    expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
    expect(calls, ['background:start']);

    // Returning before the close finished keeps the cover up.
    await _move(tester, _toForeground);
    expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
    expect(calls, ['background:start']);

    closing.complete();
    await tester.pump();
    await tester.pump();
    expect(calls, ['background:start', 'background:done', 'foreground']);
    expect(find.byKey(PrivacyCover.coverKey), findsNothing);
    expect(find.text(_synthetic), findsOneWidget);
  });

  testWidgets('drafts survive conceal and reveal', (tester) async {
    await pumpCover(tester);
    await tester.enterText(find.byType(TextField), 'draft 42');
    await _move(tester, _toBackground);
    await _move(tester, _toForeground);
    await tester.pump();
    expect(find.text('draft 42'), findsOneWidget);
    expect(calls, ['background', 'foreground']);
  });

  // Security review: a failed lifecycle pass must not reveal stale content.
  testWidgets('a failed foreground pass keeps content concealed', (
    tester,
  ) async {
    var attempts = 0;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrivacyCover(
            onBackground: () async => throw StateError('close failed'),
            onForeground: () async {
              attempts++;
              if (attempts == 1) throw StateError('reload failed');
            },
            failure: Builder(
              builder: (context) => TextButton(
                onPressed: () => PrivacyCover.retryForeground(context),
                child: const Text('retry'),
              ),
            ),
            child: const _Probe(),
          ),
        ),
      ),
    );
    await _move(tester, _toBackground);
    await _move(tester, _toForeground);
    await tester.pump();
    expect(find.text(_synthetic), findsNothing);
    expect(find.text('submit=false'), findsNothing);
    expect(find.text('retry'), findsOneWidget);

    await tester.tap(find.text('retry'));
    await tester.pump();
    await tester.pump();
    expect(attempts, 2);
    expect(find.text('retry'), findsNothing);
    expect(find.byKey(PrivacyCover.coverKey), findsNothing);
    expect(find.text(_synthetic), findsOneWidget);
  });

  testWidgets('a later resume retries a failed foreground pass', (
    tester,
  ) async {
    var attempts = 0;
    await pumpCover(
      tester,
      onForeground: () async {
        attempts++;
        if (attempts == 1) throw StateError('reload failed');
      },
    );
    await _move(tester, _toBackground);
    await _move(tester, _toForeground);
    await tester.pump();
    expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
    expect(find.text(_synthetic), findsNothing);
    await _move(tester, _toBackground);
    await _move(tester, _toForeground);
    await tester.pump();
    expect(attempts, 2);
    expect(find.byKey(PrivacyCover.coverKey), findsNothing);
    expect(find.text(_synthetic), findsOneWidget);
  });

  // Phase 3 review: background again while a foreground pass is running.
  testWidgets('re-backgrounding during a foreground pass still reveals', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    var foregroundCalls = 0;
    final gate = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrivacyCover(
            onBackground: () async {},
            onForeground: () async {
              foregroundCalls++;
              if (foregroundCalls == 1) await gate.future;
            },
            child: const _Probe(),
          ),
        ),
      ),
    );
    await _move(tester, _toBackground);
    await _move(tester, _toForeground); // pass 1 starts and blocks
    await _move(tester, _toBackground);
    await _move(tester, _toForeground);
    gate.complete();
    await tester.pumpAndSettle();
    expect(foregroundCalls, 2, reason: 'a pass after the second background');
    expect(find.byKey(PrivacyCover.coverKey), findsNothing);
    expect(find.text(_synthetic), findsOneWidget);
  });

  testWidgets('starting while not resumed starts concealed', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpWidget(
      const MaterialApp(home: PrivacyCover(child: Text(_synthetic))),
    );
    expect(find.byKey(PrivacyCover.coverKey), findsOneWidget);
    expect(find.text(_synthetic), findsNothing);
    await _move(tester, [AppLifecycleState.resumed]);
    expect(find.text(_synthetic), findsOneWidget);
  });
}
