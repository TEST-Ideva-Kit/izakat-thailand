// 005 T010: the slip inbox and review screens in English and Thai, through
// the real CaptureService and LedgerService over an in-memory ledger
// database (synchronous FFI, so it runs in the widget tester's fake async
// zone), with FakeOcr and FakeImageSource. Nothing posts without the
// user's explicit direction, account and date; "Not read" is a labelled
// state, never a value or zero. Synthetic data only.
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/capture/adapters/unavailable_image_source.dart';
import 'package:mobile/features/capture/application/capture_service.dart';
import 'package:mobile/features/capture/application/ports.dart';
import 'package:mobile/features/capture/domain/capture_item.dart';
import 'package:mobile/features/capture/domain/slip_fields.dart';
import 'package:mobile/features/capture/domain/slip_templates.dart';
import 'package:mobile/features/capture/presentation/capture_review_screen.dart';
import 'package:mobile/features/capture/presentation/inbox_screen.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/presentation/date_confirmation.dart';
import 'package:mobile/l10n/app_localizations.dart';

import '../fixtures/capture_cases.dart' show ocr, slipA, syntheticA;
import '../support/fake_capture_ports.dart';
import '../support/presentation_harness.dart';

const _languages = [('English', Locale('en')), ('Thai', Locale('th'))];

AppLocalizations _l10n(Locale locale) => lookupAppLocalizations(locale);

Uint8List _image(int seed) =>
    Uint8List.fromList(List<int>.generate(64, (i) => (i * 7 + seed) & 0xff));

Future<void> _settle(WidgetTester tester, [int frames = 40]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

/// Pops the top route (the back button's tooltip is localized).
Future<void> _back(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await _settle(tester);
  // Let the exit transition finish before the next tap.
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _enter(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.enterText(finder, text);
  await _settle(tester, 5);
}

/// One open in-memory ledger with two accounts and the capture service.
final class _World {
  _World({ImageSourcePort? source, ImageSourcePort? camera})
    : source = source ?? FakeImageSource(),
      camera = camera ?? FakeImageSource();

  final MemoryLedger ledger = MemoryLedger(today: CalendarDate(2026, 10, 18));
  final FakeOcr ocr = FakeOcr();
  final ImageSourcePort source;
  final ImageSourcePort camera;
  late final CaptureService capture = CaptureService(
    store: ledger.store,
    ledger: ledger.service,
    ocr: ocr,
    templates: SlipTemplateRegistry([syntheticA]),
    clock: ledger.clock,
    ids: ledger.ids,
  );
  late AccountId cash;
  late AccountId bank;
  final List<OperationId> openedEntries = [];

  Future<void> seed(WidgetTester tester) async {
    cash = await ledger.account(
      tester,
      'Synthetic cash',
      opening: baht(40000),
      date: CalendarDate(2026, 1, 1),
    );
    bank = await ledger.account(
      tester,
      'Synthetic bank',
      opening: baht(1000),
      date: CalendarDate(2026, 1, 1),
    );
  }

  Widget review(BuildContext context, CaptureItemId id) => CaptureReviewScreen(
    capture: capture,
    service: ledger.service,
    clock: ledger.clock,
    itemId: id,
    onOpenCapture: (other) =>
        Navigator.of(context)
            .push<void>(MaterialPageRoute(builder: (c) => review(c, other))),
    onOpenEntry: (operation) async => openedEntries.add(operation),
  );

  Widget inbox(BuildContext context) => InboxScreen(
    capture: capture,
    imageSource: source,
    camera: camera,
    onReview: (id) =>
        Navigator.of(context)
            .push<void>(MaterialPageRoute(builder: (c) => review(c, id))),
  );

  Future<int> cashMinor(WidgetTester tester) async {
    final view = await ledger.run(
      tester,
      () => ledger.service.readLedgerView(asOf: ledger.today),
    );
    final balance = view.accounts
        .singleWhere((a) => a.account.id == cash)
        .balance;
    return (balance as KnownBalance).amount.minorUnits;
  }

  Future<List<CaptureRecord>> items(WidgetTester tester) =>
      ledger.run(tester, capture.inbox);

  /// Ledger revisions recorded with source `slip`.
  Future<int> slipOperations(WidgetTester tester) => ledger.database(
    tester,
    (db) async =>
        (await db
                .customSelect(
                  'SELECT COUNT(*) AS c FROM operation_revisions '
                  'WHERE entry_source = ?',
                  variables: [Variable.withString(EntrySource.slip.name)],
                )
                .getSingle())
            .read<int>('c'),
  );
}

Future<void> _pumpInbox(
  WidgetTester tester,
  _World world, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  await pumpRoute(
    tester,
    (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: world.inbox(context),
    ),
    locale: locale,
  );
  await _settle(tester);
}

/// Imports one slip through the fake image source and OCR.
Future<void> _importSlip(
  WidgetTester tester,
  _World world, {
  int seed = 1,
  String? text,
}) async {
  (world.source as FakeImageSource).script([
    ImagePicked(_image(seed), ImageMediaType.jpeg),
  ]);
  world.ocr.script([
    OcrRecognized(
      text == null ? slipA : ocr(text),
      engineId: 'fake-ocr',
      engineVersion: '1',
    ),
  ]);
}

DateCandidate _beReading(CalendarDate date, String text) => DateCandidate(
  date: date,
  interpretation: DateInterpretation(
    calendar: DateCalendar.buddhistEra,
    order: DateFieldOrder.dayMonthYear,
    originalText: text,
  ),
);

void main() {
  for (final (language, locale) in _languages) {
    final l10n = _l10n(locale);

    group('$language:', () {
      testWidgets('manual entry posts one slip entry only after the user '
          'chose a direction, an account and a date; every field starts as '
          '"Not read", never zero, and the posted item links to its entry', (
        tester,
      ) async {
        final world = _World();
        await world.seed(tester);
        final before = await world.cashMinor(tester);
        await _pumpInbox(tester, world, locale: locale);
        expect(find.text(l10n.captureInboxEmpty), findsOneWidget);
        expect(find.text(l10n.captureInboxIntro), findsOneWidget);

        await _tap(tester, find.byKey(InboxKeys.enterManually));
        expect(find.byType(CaptureReviewScreen), findsOneWidget);
        expect(find.byKey(CaptureReviewKeys.viewSlip), findsNothing);
        final confirm = find.byKey(CaptureReviewKeys.confirm);
        expect(confirm.hitTestable(), findsOneWidget);
        expect(
          find.byKey(CaptureReviewKeys.field(SlipField.reference)),
          findsNothing,
        );
        await _tap(tester, find.byKey(CaptureReviewKeys.slipDetails));
        expect(confirm.hitTestable(), findsOneWidget);
        // Every field is labelled "Not read"; nothing shows a zero.
        for (final field in SlipField.values) {
          expect(
            find.descendant(
              of: find.byKey(CaptureReviewKeys.fieldState(field)),
              matching: find.text(l10n.captureFieldNotRead),
            ),
            findsOneWidget,
            reason: field.name,
          );
        }
        expect(find.text('0'), findsNothing);
        expect(find.text('0.00'), findsNothing);
        // No direction and no account is preselected.
        expect(
          tester
              .widget<RadioGroup<CaptureDirection>>(
                find.byType(RadioGroup<CaptureDirection>),
              )
              .groupValue,
          isNull,
        );

        await _enter(
          tester,
          find.byKey(CaptureReviewKeys.field(SlipField.amount)),
          '1,250.00',
        );
        await _enter(
          tester,
          find.byKey(CaptureReviewKeys.field(SlipField.currency)),
          'thb',
        );
        // Confirming now names every missing choice; nothing posts.
        await _tap(tester, find.byKey(CaptureReviewKeys.confirm));
        expect(find.text(l10n.captureIssueDirectionRequired), findsOneWidget);
        expect(find.text(l10n.captureIssueDateRequired), findsOneWidget);
        expect(await world.slipOperations(tester), 0);
        expect(await world.cashMinor(tester), before);

        await _tap(
          tester,
          find.byKey(CaptureReviewKeys.direction(CaptureDirection.spending)),
        );
        expect(
          tester
              .widget<RadioGroup<AccountId>>(find.byType(RadioGroup<AccountId>))
              .groupValue,
          isNull,
        );
        await _tap(tester, find.byKey(CaptureReviewKeys.account(world.cash)));
        // A Buddhist Era date through the 002 date-confirmation flow.
        await _enter(
          tester,
          find.byKey(DateConfirmationKeys.text),
          '17/10/2569',
        );
        expect(find.text(l10n.dateNeedsChoice), findsOneWidget);
        await _tap(tester, find.byKey(CaptureReviewKeys.confirm));
        expect(await world.slipOperations(tester), 0);
        await _tap(
          tester,
          find.byKey(
            DateConfirmationKeys.candidate(
              _beReading(CalendarDate(2026, 10, 17), '17/10/2569'),
            ),
          ),
        );
        await _tap(tester, find.byKey(CaptureReviewKeys.confirm));

        expect(find.text(l10n.capturePostedTitle), findsOneWidget);
        expect(await world.slipOperations(tester), 1);
        expect(await world.cashMinor(tester), before - 125000);
        final posted = (await world.items(tester)).single;
        expect(posted.item.state, CaptureState.posted);
        expect(
          posted.item.fields[SlipField.amount],
          const FieldUserEntered('1250.00'),
        );
        expect(posted.item.fields[SlipField.currency]!.value, 'THB');

        await _tap(tester, find.byKey(CaptureReviewKeys.openEntry));
        expect(world.openedEntries, [posted.item.postedOperationId]);

        // Back in the inbox the item reads as posted, in words.
        await _back(tester);
        expect(find.byType(InboxScreen), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(InboxKeys.item(posted.item.id)),
            matching: find.text(l10n.captureStatePosted),
          ),
          findsOneWidget,
        );
      });

      testWidgets('a recognized slip shows read and ambiguous fields; the '
          'date needs an explicit reading; a corrected amount is labelled '
          'and posted, never the misread one', (tester) async {
        final world = _World();
        await world.seed(tester);
        final before = await world.cashMinor(tester);
        await _importSlip(tester, world);
        await _pumpInbox(tester, world, locale: locale);
        await _tap(tester, find.byKey(InboxKeys.addPhoto));
        expect(find.byType(CaptureReviewScreen), findsOneWidget);
        expect(find.byKey(CaptureReviewKeys.viewSlip), findsOneWidget);
        expect(find.byKey(CaptureReviewKeys.categoryDetails), findsOneWidget);

        Finder state(SlipField field, String text) => find.descendant(
          of: find.byKey(CaptureReviewKeys.fieldState(field)),
          matching: find.text(text),
        );
        expect(state(SlipField.amount, l10n.captureFieldRead), findsOneWidget);
        expect(
          state(SlipField.date, l10n.captureFieldAmbiguous),
          findsOneWidget,
        );
        expect(state(SlipField.time, l10n.captureFieldNotRead), findsNothing);
        // The slip's readings are offered; none is chosen for the user.
        final be = _beReading(CalendarDate(2026, 10, 17), '17 ต.ค. 69');
        final ce = DateCandidate(
          date: CalendarDate(2069, 10, 17),
          interpretation: const DateInterpretation(
            calendar: DateCalendar.gregorian,
            order: DateFieldOrder.dayMonthYear,
            originalText: '17 ต.ค. 69',
          ),
        );
        expect(find.byKey(CaptureReviewKeys.slipDate(be)), findsOneWidget);
        expect(find.byKey(CaptureReviewKeys.slipDate(ce)), findsOneWidget);
        expect(find.text(l10n.dateNeedsChoice), findsOneWidget);

        // Correct the amount, as if OCR had misread it.
        await _enter(
          tester,
          find.byKey(CaptureReviewKeys.field(SlipField.amount)),
          '1200.00',
        );
        await _tap(
          tester,
          find.byKey(CaptureReviewKeys.direction(CaptureDirection.spending)),
        );
        await _tap(tester, find.byKey(CaptureReviewKeys.account(world.cash)));
        await _tap(tester, find.byKey(CaptureReviewKeys.slipDate(be)));
        await _tap(tester, find.byKey(CaptureReviewKeys.confirm));

        expect(find.text(l10n.capturePostedTitle), findsOneWidget);
        expect(await world.cashMinor(tester), before - 120000);
        final item = (await world.items(tester)).single.item;
        expect(item.fields[SlipField.amount], isA<FieldUserCorrected>());
        expect(
          (item.fields[SlipField.amount]! as FieldUserCorrected)
              .originalReadValue,
          '1250.00',
        );
        expect(
          state(SlipField.amount, l10n.captureFieldUserCorrected),
          findsOneWidget,
        );
      });

      testWidgets('the original slip opens without posting the entry', (
        tester,
      ) async {
        final world = _World();
        await world.seed(tester);
        final bytes = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4'
          'nGNQaDAAAAGUANHragfEAAAAAElFTkSuQmCC',
        );
        (world.source as FakeImageSource).script([
          ImagePicked(bytes, ImageMediaType.png),
        ]);
        await _pumpInbox(tester, world, locale: locale);
        await _tap(tester, find.byKey(InboxKeys.addPhoto));
        await _tap(tester, find.byKey(CaptureReviewKeys.viewSlip));
        expect(find.byType(InteractiveViewer), findsOneWidget);
        final preview = tester.widget<Image>(find.byType(Image));
        expect((preview.image as MemoryImage).bytes, bytes);
        await _back(tester);
        expect(find.byType(InteractiveViewer), findsNothing);
        expect(find.byKey(CaptureReviewKeys.confirm).hitTestable(), findsOne);
        expect(await world.slipOperations(tester), 0);
      });

      testWidgets('a probable duplicate blocks posting until the user '
          'decides; the banner links to the other slip and offers "This is '
          'a separate payment"', (tester) async {
        final world = _World();
        await world.seed(tester);
        await _importSlip(tester, world, seed: 1);
        await _pumpInbox(tester, world, locale: locale);
        await _tap(tester, find.byKey(InboxKeys.addPhoto));
        await _back(tester);
        // A different image of the same payment.
        await _importSlip(tester, world, seed: 2);
        await _tap(tester, find.byKey(InboxKeys.addPhoto));
        final records = await world.items(tester);
        final second = records.singleWhere((r) => r.flags.isNotEmpty);
        expect(find.byKey(CaptureReviewKeys.duplicateBanner), findsOneWidget);
        expect(find.text(l10n.captureDuplicateTitle), findsOneWidget);
        expect(find.byKey(CaptureReviewKeys.openOther(0)), findsOneWidget);

        await _tap(
          tester,
          find.byKey(CaptureReviewKeys.direction(CaptureDirection.spending)),
        );
        await _tap(tester, find.byKey(CaptureReviewKeys.account(world.cash)));
        await _tap(
          tester,
          find.byKey(
            CaptureReviewKeys.slipDate(
              _beReading(CalendarDate(2026, 10, 17), '17 ต.ค. 69'),
            ),
          ),
        );
        await _tap(tester, find.byKey(CaptureReviewKeys.confirm));
        expect(find.text(l10n.captureDuplicateDecide), findsWidgets);
        expect(await world.slipOperations(tester), 0);

        // The link opens the other slip.
        await _tap(tester, find.byKey(CaptureReviewKeys.openOther(0)));
        expect(
          find.byType(CaptureReviewScreen, skipOffstage: false),
          findsNWidgets(2),
        );
        await _back(tester);

        for (var i = 0; i < second.flags.length; i++) {
          await _tap(tester, find.byKey(CaptureReviewKeys.separate(i)));
        }
        expect(find.text(l10n.captureDuplicateSeparateRecorded), findsWidgets);
        await _tap(tester, find.byKey(CaptureReviewKeys.confirm));
        expect(find.text(l10n.capturePostedTitle), findsOneWidget);
        expect(await world.slipOperations(tester), 1);
      });

      testWidgets('dismiss and delete use distinct wording; dismissing keeps '
          'the item, deleting removes it; neither changes the ledger', (
        tester,
      ) async {
        final world = _World();
        await world.seed(tester);
        final before = await world.cashMinor(tester);
        await _importSlip(tester, world, seed: 1);
        await _pumpInbox(tester, world, locale: locale);
        await _tap(tester, find.byKey(InboxKeys.addPhoto));

        await _tap(tester, find.byKey(CaptureReviewKeys.dismiss));
        expect(find.text(l10n.captureDismissBody), findsOneWidget);
        expect(find.text(l10n.captureDeleteBody), findsNothing);
        await _tap(tester, find.byKey(CaptureReviewKeys.dialogConfirm));
        expect(
          (await world.items(tester)).single.item.state,
          CaptureState.dismissed,
        );
        expect(find.text(l10n.captureStateDismissed), findsWidgets);

        await _tap(tester, find.byKey(CaptureReviewKeys.delete));
        expect(find.text(l10n.captureDeleteBody), findsOneWidget);
        expect(find.text(l10n.captureDismissBody), findsNothing);
        expect(l10n.captureDeleteBody, isNot(l10n.captureDismissBody));
        await _tap(tester, find.byKey(CaptureReviewKeys.dialogConfirm));
        expect(find.byType(InboxScreen), findsOneWidget);
        expect(await world.items(tester), isEmpty);
        expect(find.text(l10n.captureInboxEmpty), findsOneWidget);
        expect(await world.cashMinor(tester), before);
      });

      testWidgets('every image-source outcome has its own message and keeps '
          '"Enter manually" available', (tester) async {
        final source = FakeImageSource();
        final world = _World(source: source);
        await world.seed(tester);
        await _pumpInbox(tester, world, locale: locale);
        final messages = <String>{};
        for (final outcome in ImageSourceOutcome.values) {
          source.script([ImageSourceRefused(outcome)]);
          await _tap(tester, find.byKey(InboxKeys.addPhoto));
          final text = imageSourceOutcomeText(l10n, outcome);
          expect(find.text(text), findsOneWidget, reason: outcome.name);
          messages.add(text);
          expect(
            tester
                .widget<ButtonStyleButton>(find.byKey(InboxKeys.enterManually))
                .enabled,
            isTrue,
          );
        }
        expect(messages, hasLength(ImageSourceOutcome.values.length));
        expect(await world.items(tester), isEmpty);
      });

      // T028: the camera is a second image source port.
      testWidgets('"Take a photo of a slip" imports through the camera port '
          'only, and its outcomes have the same messages', (tester) async {
        final camera = FakeImageSource();
        final gallery = FakeImageSource();
        final world = _World(source: gallery, camera: camera);
        await world.seed(tester);
        await _pumpInbox(tester, world, locale: locale);
        expect(find.text(l10n.captureTakePhotoAction), findsOneWidget);
        camera.script([
          const ImageSourceRefused(ImageSourceOutcome.permissionDenied),
        ]);
        await _tap(tester, find.byKey(InboxKeys.takePhoto));
        expect(find.text(l10n.captureImagePermissionDenied), findsOneWidget);
        camera.script([ImagePicked(_image(7), ImageMediaType.jpeg)]);
        world.ocr.script([const OcrNotRecognized(OcrFailure.unavailable)]);
        await _tap(tester, find.byKey(InboxKeys.takePhoto));
        expect(find.byType(CaptureReviewScreen), findsOneWidget);
        expect(camera.calls, ['pick', 'pick']);
        expect(gallery.calls, isEmpty);
        final items = await world.items(tester);
        expect(items.single.item.source, CaptureSource.imagePick);
      });

      testWidgets('both photo buttons say a photo is not available on this '
          'phone while UnavailableImageSource is wired', (tester) async {
        final world = _World(
          source: const UnavailableImageSource(),
          camera: const UnavailableImageSource(),
        );
        await world.seed(tester);
        await _pumpInbox(tester, world, locale: locale);
        await _tap(tester, find.byKey(InboxKeys.addPhoto));
        expect(find.text(l10n.captureImageUnavailable), findsOneWidget);
        await _tap(tester, find.byKey(InboxKeys.takePhoto));
        expect(find.text(l10n.captureImageUnavailable), findsOneWidget);
        expect(
          imageSourceOutcomeText(l10n, ImageSourceOutcome.unavailable),
          l10n.captureImageUnavailable,
        );
        await _tap(tester, find.byKey(InboxKeys.enterManually));
        expect(find.byType(CaptureReviewScreen), findsOneWidget);
      });

      testWidgets('semantics labels, tap targets and text scale 2.0 on the '
          'inbox and review screens', (tester) async {
        final semantics = tester.ensureSemantics();
        final world = _World();
        await world.seed(tester);
        await _importSlip(tester, world);
        await _pumpInbox(tester, world, locale: locale, textScale: 2);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await _tap(tester, find.byKey(InboxKeys.addPhoto));
        expect(tester.takeException(), isNull);
        for (final label in [
          l10n.captureFieldAmount,
          l10n.captureFieldCurrency,
          l10n.dateTextLabel,
        ]) {
          expect(
            find.bySemanticsLabel(RegExp(RegExp.escape(label))),
            findsWidgets,
            reason: label,
          );
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        // Field states carry an icon and words, not colour alone.
        await _tap(tester, find.byKey(CaptureReviewKeys.slipDetails));
        final notRead = find.descendant(
          of: find.byKey(CaptureReviewKeys.fieldState(SlipField.time)),
          matching: find.byType(Icon),
        );
        expect(notRead, findsOneWidget);
        semantics.dispose();
      });
    });
  }

  test('state, field and outcome texts are distinct and non-empty in both '
      'languages', () {
    for (final (_, locale) in _languages) {
      final l10n = _l10n(locale);
      final fieldTexts = {
        for (final s in FieldState.values) captureFieldStateText(l10n, s),
      };
      expect(fieldTexts, hasLength(FieldState.values.length));
      final stateTexts = {
        for (final s in CaptureState.values) captureStateText(l10n, s),
      };
      expect(stateTexts, hasLength(CaptureState.values.length));
      for (final t in [...fieldTexts, ...stateTexts]) {
        expect(t.trim(), isNotEmpty);
      }
    }
  });
}
