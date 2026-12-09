import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'studio_harness.dart';

void main() {
  testWidgets('Comment mode off: a tap picks nothing', (tester) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    await h.pick(tester, 'row_2');
    expect(find.byKey(const Key('mock-comment-box')), findsNothing);
    expect(h.page.of('comment_mode').last['on'], isFalse);
  });

  testWidgets('Send now on sends one comment at once', (tester) async {
    final h = StudioHarness(prefs: {'mock_studio.send_now': true});
    await h.pump(tester);
    await h.ready(tester);
    await h.commentMode(tester);
    expect(h.page.of('comment_mode').last['on'], isTrue);
    await h.pick(tester, 'row_2');
    expect(find.byKey(const Key('mock-comment-box')), findsOneWidget);
    expect(find.text('Label of row_2'), findsOneWidget);
    // Checked: the button reads Send.
    expect(find.widgetWithText(FilledButton, 'Send'), findsOneWidget);
    await h.write(tester, 'make this 3nm');
    expect(h.sends, hasLength(1));
    expect(h.sends.single.$1, '1. make this 3nm');
    expect(h.sends.single.$2, {
      'surface_id': 's_m0c4d1e5f6a7',
      'revision': 2,
      'comments': [
        {
          'n': 1,
          'element_id': 'row_2',
          'label': 'Label of row_2',
          // The single view's frame (design MS8b).
          'frame': {'state': 'populated', 'pack': 'android-m3e'},
        },
      ],
    });
    // Sent: nothing waits, its pin is open.
    expect(find.byKey(const Key('mock-tray-send')), findsNothing);
    expect(h.lastPins(), [
      {
        'n': 1,
        'mid': 'row_2',
        'status': 'open',
        'frame': {'state': 'populated', 'pack': 'android-m3e'},
      },
    ]);
  });

  testWidgets('Send now off holds three and sends them as one message', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    await h.commentMode(tester);
    for (final (mid, text) in [
      ('row_1', 'shorter title'),
      ('row_2', 'move this up'),
      ('row_3', 'use the error colour'),
    ]) {
      await h.pick(tester, mid);
      expect(find.widgetWithText(FilledButton, 'Add'), findsOneWidget);
      await h.write(tester, text);
    }
    expect(h.sends, isEmpty);
    expect(find.text('3 comments'), findsOneWidget);
    expect(h.lastPins().map((p) => (p['n'], p['status'])), [
      (1, 'unsent'),
      (2, 'unsent'),
      (3, 'unsent'),
    ]);
    await tester.tap(find.byKey(const Key('mock-tray-send')));
    await tester.pumpAndSettle();
    expect(h.sends, hasLength(1));
    expect(
      h.sends.single.$1,
      '1. shorter title\n2. move this up\n3. use the error colour',
    );
    expect(
      (h.sends.single.$2!['comments'] as List).map((c) => c['element_id']),
      ['row_1', 'row_2', 'row_3'],
    );
  });

  testWidgets('21 waiting comments disable Send', (tester) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    final comments = h.binding.commentsFor(h.envelope.surfaceId);
    for (var i = 0; i < 21; i++) {
      comments.add(mid: 'row_1', label: 'Row', text: 'note $i');
    }
    await tester.pump();
    final send = tester.widget<FilledButton>(
      find.byKey(const Key('mock-tray-send')),
    );
    expect(send.onPressed, isNull);
    expect(find.text('Send up to 20 at a time'), findsOneWidget);
    comments.delete(comments.drafts.last.id);
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('mock-tray-send')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('without ui.mock nothing is sent and the comments wait', (
    tester,
  ) async {
    final h = StudioHarness(prefs: {'mock_studio.send_now': true});
    h.gateway.supported = false;
    await h.pump(tester);
    await h.ready(tester);
    await h.commentMode(tester);
    await h.pick(tester, 'row_2');
    await h.write(tester, 'later');
    expect(h.sends, isEmpty);
    expect(find.text('1 comment'), findsOneWidget);
    expect(find.byKey(const Key('mock-tray-note')), findsOneWidget);
  });

  testWidgets('folded: comment and send without closing the Studio', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(tester, size: const Size(360, 780));
    await h.ready(tester);
    await h.commentMode(tester);
    await h.pick(tester, 'row_1');
    // Below 840dp the box is a bottom sheet.
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byKey(const Key('mock-anchored-card')), findsNothing);
    await h.write(tester, 'tighter');
    await tester.tap(find.byKey(const Key('mock-tray-send')));
    await tester.pumpAndSettle();
    expect(h.sends.single.$1, '1. tighter');
    expect(find.byKey(const Key('fake-studio-page')), findsOneWidget);
  });

  testWidgets('unfolded: the box is a card beside the part', (tester) async {
    final h = StudioHarness();
    await h.pump(tester, size: const Size(1200, 800));
    await h.ready(tester);
    await h.commentMode(tester);
    await h.pick(tester, 'row_1');
    expect(find.byKey(const Key('mock-anchored-card')), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    final card = tester.getTopLeft(find.byKey(const Key('mock-anchored-card')));
    expect(card.dx, greaterThan(316)); // beside the 16..316 box
    await h.write(tester, 'beside');
    expect(find.byKey(const Key('mock-anchored-card')), findsNothing);
    expect(find.text('1 comment'), findsOneWidget);
  });

  testWidgets('a failed send keeps the comments in the tray', (tester) async {
    final h = StudioHarness();
    h.submitOk = false;
    await h.pump(tester);
    await h.ready(tester);
    await h.commentMode(tester);
    await h.pick(tester, 'row_1');
    await h.write(tester, 'keep me');
    await tester.tap(find.byKey(const Key('mock-tray-send')));
    await tester.pumpAndSettle();
    expect(h.sends, hasLength(1));
    expect(find.text('1 comment'), findsOneWidget);
  });
}
