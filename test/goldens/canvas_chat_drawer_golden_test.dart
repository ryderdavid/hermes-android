// The Canvas chat drawer in fixture states (openspec
// android-canvas-chat-drawer, task 4.1), compared with the approved r1
// design (assets/canvas-chat-drawer.r1.html): the Fold cover screen
// collapsed with an unread reply, at peek and expanded; the unfolded inner
// screen with the trailing drawer open, flat and with a half-open hinge.
import 'dart:ui' show DisplayFeature;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/animation_settle.dart';
import '../support/canvas_chat_drawer_fixture.dart';
import '../support/fake_canvas.dart';
import 'golden_harness.dart';

/// The platform view stand-in drawn as r1 draws the canvas viewport: a dot
/// grid, so what the drawer covers is visible in the images.
class _DottedCanvasPage extends FakeCanvasPage {
  @override
  Widget buildView(BuildContext context) => CustomPaint(
    key: const Key('fake-canvas-page'),
    painter: _Dots(Theme.of(context).colorScheme.outlineVariant),
    child: const SizedBox.expand(),
  );
}

class _Dots extends CustomPainter {
  _Dots(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 10.0; y < size.height; y += 20) {
      for (var x = 10.0; x < size.width; x += 20) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dots old) => old.color != color;
}

/// The canvas chat, then a few more turns: the canvas card (whose times are
/// shown in the runner's local zone) scrolls out of the drawer, as in r1.
final _history = <Map<String, dynamic>>[
  ...canvasChatRowsBefore,
  {'id': 5, 'role': 'user', 'content': 'Which steps can run side by side?'},
  {
    'id': 6,
    'role': 'assistant',
    'content':
        'Tests and the model picker fix can run in parallel. Ship waits '
        'for both, and the canvas page card stays stale until it is read.',
  },
  {'id': 7, 'role': 'user', 'content': 'What is holding up the release?'},
  {
    'id': 8,
    'role': 'assistant',
    'content':
        'Fix the build is the only red step. Tap it on the canvas and ask, '
        'and I will look at the failing run.',
  },
];

final _handle = find.byKey(const Key('canvas-chat-handle'));

Future<CanvasDrawerChat> _pump(
  WidgetTester tester,
  GoldenVariant variant, {
  required Size size,
  List<DisplayFeature> features = const [],
}) async {
  mockCanvasImagePicker();
  final chat = CanvasDrawerChat(
    newPage: _DottedCanvasPage.new,
    history: _history,
  );
  // pumpGolden's tear-down resets the view, display features included.
  tester.view.displayFeatures = features;
  await pumpGolden(tester, chat.screen(), variant: variant, size: size);
  await openCanvasFromCard(tester, chat);
  return chat;
}

/// Selects the "Fix the build" step and asks about it.
Future<void> _ask(WidgetTester tester, CanvasDrawerChat chat) async {
  chat.page.say('selection', {
    'ids': ['n_fix'],
    'labels': ['Fix the build'],
  });
  await tester.pumpAndSettle();
  chat.page.say('action', {'name': 'ask_about', 'element_id': 'n_fix'});
  // The waiting mark morphs until the reply: fixed frames, not settle.
  await settle(tester);
}

/// Lets the stored history replace the live reply row.
Future<void> _readHistory(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

/// Cover: Ask, tuck the drawer away, the reply arrives unread.
Future<CanvasDrawerChat> _coverWithUnread(
  WidgetTester tester,
  GoldenVariant variant,
) async {
  final chat = await _pump(tester, variant, size: canvasDrawerCover);
  await _ask(tester, chat);
  await tester.tap(_handle);
  await settle(tester);
  await deliverCanvasAskReply(tester, chat);
  await _readHistory(tester);
  return chat;
}

/// Unfolded: Ask with the trailing drawer open; the reply is read there.
Future<void> _unfolded(
  WidgetTester tester,
  GoldenVariant variant, {
  List<DisplayFeature> features = const [],
}) async {
  final chat = await _pump(
    tester,
    variant,
    size: canvasDrawerUnfolded,
    features: features,
  );
  await _ask(tester, chat);
  await deliverCanvasAskReply(tester, chat);
  await _readHistory(tester);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  final lightDark = goldenMatrix.where(
    (variant) => variant.name == 'light_blue' || variant.name == 'dark_blue',
  );
  for (final variant in lightDark) {
    String path(String state) =>
        'canvas/canvas_chat_drawer_${state}_${variant.name}.png';

    testWidgets('canvas chat drawer cover collapsed unread ${variant.name}', (
      tester,
    ) async {
      await _coverWithUnread(tester, variant);
      expect(find.text('1 new reply'), findsOneWidget);
      await matchGolden(tester, path('cover_collapsed_unread'));
    });

    testWidgets('canvas chat drawer cover peek ${variant.name}', (
      tester,
    ) async {
      await _coverWithUnread(tester, variant);
      await tester.tap(_handle);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('canvas-chat-new-divider')), findsOneWidget);
      await matchGolden(tester, path('cover_peek'));
    });

    testWidgets('canvas chat drawer cover expanded ${variant.name}', (
      tester,
    ) async {
      await _coverWithUnread(tester, variant);
      await tester.tap(_handle);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('canvas-chat-expand')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Show less of the chat'), findsOneWidget);
      await matchGolden(tester, path('cover_expanded'));
    });

    testWidgets('canvas chat drawer unfolded trailing open ${variant.name}', (
      tester,
    ) async {
      await _unfolded(tester, variant);
      await matchGolden(tester, path('unfolded_trailing_open'));
    });

    testWidgets('canvas chat drawer unfolded half-open hinge ${variant.name}', (
      tester,
    ) async {
      await _unfolded(tester, variant, features: [canvasDrawerHalfOpenHinge]);
      final surface = find.byKey(const Key('canvas-chat-drawer-surface'));
      // The drawer fills the region after the hinge, clear of it.
      expect(tester.getTopLeft(surface).dx, greaterThanOrEqualTo(444));
      await matchGolden(tester, path('unfolded_half_open_hinge'));
    });
  }
}
