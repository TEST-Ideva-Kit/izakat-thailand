// FR-020: no text field on a financial screen lets the keyboard learn from,
// suggest or autocorrect what is typed; every field goes through
// PrivateTextField, which also bounds the length (kept drafts fit their
// limits). A source scan keeps new fields from bypassing it.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/ledger/data/draft_repository.dart';
import 'package:mobile/features/ledger/presentation/command_ids.dart';
import 'package:mobile/features/ledger/presentation/private_text_field.dart';
import 'package:mobile/l10n/app_localizations.dart';

void main() {
  test('kept form fields are never truncated; oversize forms are refused', () {
    expect(formDraftFields({'a': 'x', 'b': ''}), {'a': 'x'});
    expect(
      formDraftFields({'a': 'x' * (FormDraftBody.maxValueLength + 1)}),
      isNull,
    );
    // The longest PrivateTextField text always fits.
    expect(formDraftFields({'note': 'x' * maxFreeTextLength}), isNotNull);
    expect(maxFreeTextLength, lessThanOrEqualTo(FormDraftBody.maxValueLength));
  });

  test('every text field in the app goes through PrivateTextField', () {
    final offenders = <String>[];
    final raw = RegExp(r'(?<![A-Za-z_])(TextField|TextFormField)\(');
    for (final dir in ['lib/features', 'lib/app', 'lib/platform']) {
      for (final file in Directory(dir).listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        if (file.path.endsWith('private_text_field.dart')) continue;
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i].trimLeft();
          if (line.startsWith('//')) continue;
          if (raw.hasMatch(lines[i])) offenders.add('${file.path}:${i + 1}');
        }
      }
    }
    expect(offenders, isEmpty);
  });

  testWidgets('an obscured PrivateTextField hides its text and shows no '
      'length counter (005 backup passphrases)', (tester) async {
    final controller = TextEditingController(text: 'x' * 127);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(
          child: PrivateTextField(
            controller: controller,
            obscureText: true,
            maxLength: 128,
          ),
        ),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);
    expect(field.enableSuggestions, isFalse);
    expect(field.autocorrect, isFalse);
    expect(field.enableIMEPersonalizedLearning, isFalse);
    expect(find.textContaining('127'), findsNothing);
  });

  for (final initial in [null, 'Synthetic']) {
    testWidgets('PrivateTextField turns off learning, suggestions and '
        'autocorrect (${initial == null ? 'controller' : 'initial'})', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: PrivateTextField(
              initialValue: initial,
              keyboardType: initial == null
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : null,
            ),
          ),
        ),
      );
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enableIMEPersonalizedLearning, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.autocorrect, isFalse);
      expect(
        field.maxLength,
        initial == null ? maxNumberTextLength : maxFreeTextLength,
      );
    });
  }

  testWidgets('the length is shown near the limit, never cut silently', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Material(child: PrivateTextField(maxLength: 10)),
      ),
    );
    await tester.enterText(find.byType(TextField), '1234');
    await tester.pump();
    expect(find.text('4/10'), findsNothing);
    await tester.enterText(find.byType(TextField), '123456789');
    await tester.pump();
    expect(find.text('9/10'), findsOneWidget);
  });
}
