import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/menu.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/app_notices.dart';
import 'package:hermes_android/core/widgets/message_copy_pill.dart';

import 'support/app_notice_host.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Records what the app writes to the system clipboard.
class _Clipboard {
  String? text;
  int writes = 0;

  /// `HapticFeedback.vibrate` calls, by type.
  final List<String?> haptics = [];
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
      case 'HapticFeedback.vibrate':
        clipboard.haptics.add(call.arguments as String?);
        return null;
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
    child: withAppNoticeHost(context, child),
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

Finder get _pill => find.byKey(MessageCopyPill.pillKey);

/// The painted bubble (inside the bubble's margin).
Finder get _surface => find
    .descendant(
      of: find.byKey(const Key('message-bubble')),
      matching: find.byType(DecoratedBox),
    )
    .first;

/// Long-presses the bubble's bottom padding, clear of any text.
Future<void> _longPressPadding(WidgetTester tester) async {
  final rect = tester.getRect(_surface);
  await tester.longPressAt(Offset(rect.center.dx, rect.bottom - 3));
  await tester.pumpAndSettle();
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
      find.descendant(
        of: _pill,
        matching: find.byIcon(HermesIcons.contentCopy),
      ),
      findsOneWidget,
    );
    // One action only: no second item, no selection step, no sheet.
    expect(find.byType(MenuItemButton), findsOneWidget);
    expect(find.text('Message actions'), findsNothing);
    expect(find.text('Select text'), findsNothing);
    expect(find.text('Select all'), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);

    // Right-aligned, 8dp above the bubble, which does not move.
    final pill = tester.getRect(_pill);
    expect(pill.height, greaterThanOrEqualTo(kMinInteractiveDimension));
    expect(pill.right, moreOrLessEquals(surface.right, epsilon: 0.5));
    expect(pill.bottom, moreOrLessEquals(surface.top - 8, epsilon: 0.5));
    expect(tester.getRect(_surface), surface);
  });

  testWidgets('the hold ticks once as the pill opens, Copy ticks once', (
    tester,
  ) async {
    final clipboard = _mockClipboard();
    await tester.pumpWidget(_app(_roomyBubble()));
    await _longPressPadding(tester);
    expect(_pill, findsOneWidget);
    expect(clipboard.haptics, ['HapticFeedbackType.lightImpact']);

    await tester.tap(find.descendant(of: _pill, matching: find.text('Copy')));
    await tester.pumpAndSettle();
    expect(clipboard.haptics, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.selectionClick',
    ]);
    expect(clipboard.text, _markdown);
  });

  testWidgets('a dismissed pill adds no second tick', (tester) async {
    final clipboard = _mockClipboard();
    await tester.pumpWidget(_app(_roomyBubble()));
    await _longPressPadding(tester);
    await tester.tapAt(const Offset(12, 560));
    await tester.pumpAndSettle();
    expect(clipboard.haptics, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('the pill is the Expressive menu surface, with no scrim', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_roomyBubble()));
    await _longPressPadding(tester);

    expect(
      find.ancestor(of: _pill, matching: find.byType(ExpressiveMenuTransition)),
      findsOneWidget,
    );
    final material = tester.widget<Material>(
      find.descendant(of: _pill, matching: find.byType(Material)).first,
    );
    final scheme = Theme.of(tester.element(_pill)).colorScheme;
    expect(material.color, scheme.surfaceContainerHigh);
    expect(material.elevation, 3);
    expect(
      (material.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(ExpressiveMenuSurface.radius),
    );
    // Nothing dims the rest of the screen.
    for (final barrier in tester.widgetList<ModalBarrier>(
      find.byType(ModalBarrier),
    )) {
      expect(barrier.color, anyOf(isNull, Colors.transparent));
    }
  });

  testWidgets('it opens in 200ms and closes in 120ms', (tester) async {
    await tester.pumpWidget(_app(_roomyBubble()));
    final rect = tester.getRect(_surface);
    await tester.longPressAt(Offset(rect.center.dx, rect.bottom - 3));
    await tester.pump();
    final route = ModalRoute.of(tester.element(_pill))!;
    expect(route.transitionDuration, const Duration(milliseconds: 200));
    expect(route.reverseTransitionDuration, const Duration(milliseconds: 120));
    await tester.pump(); // The route's ticker starts on this frame.
    await tester.pump(const Duration(milliseconds: 100));
    expect(route.animation!.value, inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(route.animation!.value, 1, reason: 'open after 200ms');

    await tester.tapAt(const Offset(12, 560));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_pill, findsOneWidget, reason: 'still closing');
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(_pill, findsNothing, reason: 'closed after 120ms');
  });

  testWidgets('a long press on the text opens the pill, not a selection', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_roomyBubble()));
    await tester.longPressAt(
      tester.getRect(find.text(_rendered)).topLeft + const Offset(6, 8),
    );
    await tester.pumpAndSettle();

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

  testWidgets('Copy copies the exact text and closes, with no notice', (
    tester,
  ) async {
    final clipboard = _mockClipboard();
    await tester.pumpWidget(_app(_roomyBubble()));
    await _longPressPadding(tester);

    await tester.tap(find.descendant(of: _pill, matching: find.text('Copy')));
    await tester.pump();
    expect(clipboard.text, _markdown, reason: 'markdown included, verbatim');
    expect(clipboard.writes, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    expect(_pill, findsNothing);
    // No visual confirmation: no notice, toast, SnackBar or label swap.
    await tester.pumpAndSettle();
    expect(appNotices.toast, isNull);
    expect(find.text('Message copied'), findsNothing);
    expect(find.text('Copied'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(clipboard.writes, 1);
  });

  testWidgets('a tap outside dismisses without copying', (tester) async {
    final clipboard = _mockClipboard();
    await tester.pumpWidget(_app(_roomyBubble()));
    await _longPressPadding(tester);
    expect(_pill, findsOneWidget);

    await tester.tapAt(const Offset(12, 560));
    await tester.pumpAndSettle();
    expect(_pill, findsNothing);
    expect(clipboard.text, isNull);
    expect(find.text('Message copied'), findsNothing);
  });

  testWidgets('starting a scroll dismisses it', (tester) async {
    await tester.pumpWidget(
      _app(
        ListView(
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

    final gesture = await tester.startGesture(const Offset(200, 500));
    await tester.pump();
    await gesture.moveBy(const Offset(0, -120));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_pill, findsNothing);
  });

  testWidgets('Back and Esc dismiss it; the screen stays', (tester) async {
    await tester.pumpWidget(_app(_roomyBubble()));
    await _longPressPadding(tester);
    expect(_pill, findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_pill, findsNothing);
    expect(find.byType(MessageBubble), findsOneWidget);

    await _longPressPadding(tester);
    expect(_pill, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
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
    expect(pill.top, moreOrLessEquals(surface.bottom + 8, epsilon: 0.5));
    expect(pill.right, moreOrLessEquals(surface.right, epsilon: 0.5));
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

    node.owner!.performAction(
      node.id,
      SemanticsAction.customAction,
      actions['Edit and resend'],
    );
    await tester.pump();
    expect(edits, 1);
    semantics.dispose();
  });

  testWidgets('reduced motion: the pill appears at once, without scaling', (
    tester,
  ) async {
    final clipboard = _mockClipboard();
    await tester.pumpWidget(_app(_roomyBubble(), reducedMotion: true));
    final rect = tester.getRect(_surface);
    await tester.longPressAt(Offset(rect.center.dx, rect.bottom - 3));
    await tester.pump();

    expect(_pill, findsOneWidget);
    final route = ModalRoute.of(tester.element(_pill))!;
    expect(route.animation!.status, AnimationStatus.completed);
    expect(
      find.ancestor(of: _pill, matching: find.byType(Transform)),
      findsNothing,
      reason: 'fade only',
    );

    await tester.tap(find.descendant(of: _pill, matching: find.text('Copy')));
    await tester.pump();
    expect(clipboard.text, _markdown);
    await tester.pump();
    expect(_pill, findsNothing);
  });
}
