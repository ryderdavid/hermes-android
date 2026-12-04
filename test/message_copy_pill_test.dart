import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/widgets/message_copy_pill.dart';

/// Records what the app writes to the system clipboard.
class _Clipboard {
  String? text;
  int writes = 0;
}

_Clipboard _mockClipboard() {
  final clipboard = _Clipboard();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    switch (call.method) {
      case 'Clipboard.setData':
        clipboard.writes++;
        clipboard.text =
            (call.arguments as Map<Object?, Object?>)['text'] as String?;
        return null;
      case 'Clipboard.getData':
        return {'text': clipboard.text};
      case 'Clipboard.hasStrings':
        return {'value': clipboard.text != null};
      default:
        return null;
    }
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return clipboard;
}

const _markdown = 'Ship **v2** with `key.properties`, then tell me.';
const _rendered = 'Ship v2 with key.properties, then tell me.';

Widget _app(Widget body, {bool reducedMotion = false}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
    child: child!,
  ),
  home: Scaffold(body: body),
);

/// A user bubble with room above it for the pill.
Widget _roomyBubble({String content = _markdown}) => Padding(
  padding: const EdgeInsets.only(top: 240),
  child: Align(
    alignment: Alignment.topCenter,
    child: MessageBubble(content: content, isUser: true),
  ),
);

Finder get _pill => find.byKey(MessageCopyTarget.pillKey);
Finder get _surface => find.byType(MessageCopySurface);

/// Opacity of the nearest [Opacity] above [finder].
double _opacityAbove(WidgetTester tester, Finder finder) => tester
    .widget<Opacity>(
      find.ancestor(of: finder, matching: find.byType(Opacity)).first,
    )
    .opacity;

/// The scale the surface is drawn at (its [Transform] under the anchor).
double _surfaceScale(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find.descendant(of: _surface, matching: find.byType(Transform)).first,
  );
  // x scale; getMaxScaleOnAxis would also count the untouched z axis.
  return transform.transform.storage[0];
}

/// Long-presses the bubble's bottom padding, clear of any text.
Future<void> _longPressPadding(WidgetTester tester) async {
  final rect = tester.getRect(_surface);
  await tester.longPressAt(Offset(rect.center.dx, rect.bottom - 3));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('a long press on the bubble padding opens one Copy pill', (
    tester,
  ) async {
    _mockClipboard();
    await tester.pumpWidget(_app(_roomyBubble()));
    // The press point really is outside the text run.
    final text = tester.getRect(find.text(_rendered));
    final surface = tester.getRect(_surface);
    expect(surface.bottom - 3, greaterThan(text.bottom));

    await _longPressPadding(tester);

    expect(_pill, findsOneWidget);
    expect(
      find.descendant(of: _pill, matching: find.text('Copy')),
      findsOneWidget,
    );
    expect(
      find.byIcon(Icons.content_copy_rounded),
      findsOneWidget,
      reason: 'a rounded Material copy glyph leads the label',
    );
    // One action only: no second item, no selection step, no sheet.
    expect(find.text('Message actions'), findsNothing);
    expect(find.text('Select text'), findsNothing);
    expect(find.text('Select all'), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byKey(MessageCopyTarget.scrimKey), findsOneWidget);

    // 48dp stadium, right-aligned 10dp above the bubble's resting edge.
    final pill = tester.getRect(_pill);
    expect(pill.height, 48);
    expect(pill.right, moreOrLessEquals(surface.right, epsilon: 0.5));
    expect(pill.bottom, moreOrLessEquals(surface.top - 10, epsilon: 0.5));

    // The bubble is lifted.
    expect(_surfaceScale(tester), moreOrLessEquals(1.025, epsilon: 0.002));
  });

  testWidgets('a long press on the text opens the pill, not a selection', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_roomyBubble()));
    await tester.longPressAt(
      tester.getRect(find.text(_rendered)).topLeft + const Offset(6, 8),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(_pill, findsOneWidget);
    expect(find.text('Select all'), findsNothing);
    final region = tester.state<SelectableRegionState>(
      find.byType(SelectableRegion),
    );
    expect(
      region.contextMenuButtonItems.map((item) => item.type),
      isNot(contains(ContextMenuButtonType.copy)),
      reason: 'the bubble long press wins; no word gets selected',
    );
  });

  testWidgets('holding presses the bubble in before it opens', (tester) async {
    await tester.pumpWidget(_app(_roomyBubble()));
    final rect = tester.getRect(_surface);
    final gesture = await tester.startGesture(
      Offset(rect.center.dx, rect.bottom - 3),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(_surfaceScale(tester), moreOrLessEquals(0.985, epsilon: 0.001));
    expect(_pill, findsNothing);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_surfaceScale(tester), 1);
    expect(_pill, findsNothing, reason: 'released before the long press');
  });

  testWidgets('Copy copies the exact text, shows Copied, then dissolves', (
    tester,
  ) async {
    final clipboard = _mockClipboard();
    await tester.pumpWidget(_app(_roomyBubble()));
    await _longPressPadding(tester);

    await tester.tap(_pill);
    await tester.pump();
    expect(clipboard.text, _markdown, reason: 'markdown included, verbatim');
    await tester.pump(const Duration(milliseconds: 300));
    expect(_opacityAbove(tester, find.text('Copied')), 1);
    expect(_opacityAbove(tester, find.text('Copy')), 0);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    final pill = tester.widget<DecoratedBox>(
      find.descendant(of: _pill, matching: find.byType(DecoratedBox)).first,
    );
    final scheme = Theme.of(tester.element(_pill)).colorScheme;
    expect((pill.decoration as ShapeDecoration).color, scheme.primary);

    // A second tap while it says Copied does nothing.
    await tester.tap(_pill, warnIfMissed: false);
    await tester.pump();
    expect(clipboard.writes, 1);

    await tester.pump(const Duration(milliseconds: 500));
    expect(_pill, findsOneWidget, reason: 'Copied holds for ~950ms');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_pill, findsNothing);
    expect(find.byKey(MessageCopyTarget.scrimKey), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(_surfaceScale(tester), 1, reason: 'the bubble settles back');
  });

  testWidgets('a tap outside dismisses without copying', (tester) async {
    final clipboard = _mockClipboard();
    await tester.pumpWidget(_app(_roomyBubble()));
    await _longPressPadding(tester);
    expect(_pill, findsOneWidget);

    await tester.tapAt(const Offset(12, 560));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_pill, findsNothing);
    expect(clipboard.text, isNull);
  });

  testWidgets('a scroll dismisses it', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        ListView(
          controller: controller,
          children: [
            const SizedBox(height: 240),
            const MessageBubble(content: _markdown, isUser: true),
            for (var i = 0; i < 20; i++)
              SizedBox(height: 80, child: Text('$i')),
          ],
        ),
      ),
    );
    await _longPressPadding(tester);
    expect(_pill, findsOneWidget);

    controller.jumpTo(40);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_pill, findsNothing);
  });

  testWidgets('Back and Esc dismiss it; the screen stays', (tester) async {
    await tester.pumpWidget(_app(_roomyBubble()));
    await _longPressPadding(tester);
    expect(_pill, findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    await tester.pump();
    expect(_pill, findsNothing);
    expect(find.byType(MessageBubble), findsOneWidget);

    await _longPressPadding(tester);
    expect(_pill, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_pill, findsNothing);
  });

  testWidgets('without room above, the pill sits below the bubble', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [MessageBubble(content: _markdown, isUser: true)],
        ),
      ),
    );
    await _longPressPadding(tester);
    final surface = tester.getRect(_surface);
    final pill = tester.getRect(_pill);
    expect(pill.top, moreOrLessEquals(surface.bottom + 10, epsilon: 0.5));
    expect(pill.right, moreOrLessEquals(surface.right, epsilon: 0.5));
  });

  testWidgets('opening another bubble closes the first', (tester) async {
    await tester.pumpWidget(
      _app(
        const Padding(
          padding: EdgeInsets.only(top: 200),
          child: Column(
            children: [
              MessageBubble(content: 'First message', isUser: true),
              SizedBox(height: 120),
              MessageBubble(content: 'Second message', isUser: true),
            ],
          ),
        ),
      ),
    );
    await tester.longPress(find.text('First message'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_pill, findsOneWidget);

    await tester.longPress(find.text('Second message'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(_pill, findsOneWidget);
    final second = tester.getRect(_surface.last);
    expect(
      tester.getRect(_pill).bottom,
      moreOrLessEquals(second.top - 10, epsilon: 0.5),
    );
  });

  testWidgets('a reply long press opens no pill', (tester) async {
    await tester.pumpWidget(
      _app(
        const Padding(
          padding: EdgeInsets.only(top: 240),
          child: MessageBubble(content: 'A Hermes reply', isUser: false),
        ),
      ),
    );
    await tester.longPressAt(
      tester.getRect(find.text('A Hermes reply')).topLeft + const Offset(6, 8),
    );
    await tester.pumpAndSettle();
    expect(_pill, findsNothing);
    expect(find.byType(MessageCopySurface), findsNothing);
    expect(find.text('Copy'), findsOneWidget, reason: 'word selection toolbar');
  });

  testWidgets('screen readers copy directly and hear Copied', (tester) async {
    final semantics = tester.ensureSemantics();
    final clipboard = _mockClipboard();
    final announcements = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        final map = message! as Map<Object?, Object?>;
        if (map['type'] == 'announce') {
          announcements.add(
            (map['data']! as Map<Object?, Object?>)['message']! as String,
          );
        }
        return null;
      },
    );
    addTearDown(
      () => messenger.setMockDecodedMessageHandler<Object?>(
        SystemChannels.accessibility,
        null,
      ),
    );
    var edits = 0;
    await tester.pumpWidget(
      _app(
        Padding(
          padding: const EdgeInsets.only(top: 240),
          child: MessageBubble(
            content: _markdown,
            isUser: true,
            onEdit: () => edits++,
          ),
        ),
      ),
    );

    final node = tester.getSemantics(find.byKey(const Key('message-bubble')));
    final actions = {
      for (final id in node.getSemanticsData().customSemanticsActionIds ?? [])
        CustomSemanticsAction.getAction(id)!.label: id,
    };
    expect(actions.keys, containsAll(['Copy message', 'Edit and resend']));
    expect(actions.keys, isNot(contains('Message actions')));

    node.owner!.performAction(
      node.id,
      SemanticsAction.customAction,
      actions['Copy message'],
    );
    await tester.pump();
    await tester.pump();
    expect(clipboard.text, _markdown);
    expect(announcements, ['Copied']);
    expect(_pill, findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    node.owner!.performAction(
      node.id,
      SemanticsAction.customAction,
      actions['Edit and resend'],
    );
    await tester.pump();
    expect(edits, 1);
    semantics.dispose();
  });

  testWidgets('reduced motion: no scaling, shorter Copied hold', (
    tester,
  ) async {
    final clipboard = _mockClipboard();
    await tester.pumpWidget(_app(_roomyBubble(), reducedMotion: true));
    final rect = tester.getRect(_surface);
    final gesture = await tester.startGesture(
      Offset(rect.center.dx, rect.bottom - 3),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(_surfaceScale(tester), 1, reason: 'no press-in');
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.pump();

    expect(_pill, findsOneWidget, reason: 'appears at once');
    expect(_surfaceScale(tester), 1, reason: 'no lift scale');
    expect(
      find.ancestor(of: _pill, matching: find.byType(Transform)),
      findsNothing,
      reason: 'no spring scale on the pill',
    );

    await tester.tap(_pill);
    await tester.pump();
    expect(clipboard.text, _markdown);
    await tester.pump();
    expect(_opacityAbove(tester, find.text('Copied')), 1);
    await tester.pump(const Duration(milliseconds: 650));
    expect(_pill, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(_pill, findsNothing);
  });
}
