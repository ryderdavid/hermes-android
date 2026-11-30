import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/thread_screen.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:hermes_android/core/widgets/thread_steer_bar.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_threads_gateway.dart';
import 'support/thread_chat_harness.dart';

// The worker thread's steer / follow-up input wears the main chat
// composer's floating card (hmy-3hi): the same card surface, borderless
// field, 44dp controls and the overlay that pads the transcript.

final _now = DateTime.utc(2026, 11, 11, 14, 34);

const _tail = '''
14:32:01 user     | kickoff: List every runtime dependency with its licence.
14:32:05 tool     | -> terminal({"command": "flutter pub deps --json"})
14:32:08 result   | terminal ok 3.1s: {}
14:32:20 assistant| 41 of 48 runtime packages are MIT/BSD/Apache.
14:32:21 tool     | -> read_file({"path": "pubspec.lock"})
''';

Future<FakeThreadsGateway> _pump(
  WidgetTester tester, {
  bool finished = false,
}) async {
  final gateway = FakeThreadsGateway(support: ThreadSupport.full)
    ..tailSnapshot = const ThreadTailSnapshot(available: true, text: _tail)
    ..roster = ThreadRosterSnapshot(
      threads: [
        rosterRow(
          'a',
          goal: 'Audit dependency licences',
          tools: 7,
          model: 'claude-sonnet-5-5',
          startedAt: _now.millisecondsSinceEpoch / 1000 - 120,
          childSessionId: 'child-a',
        ),
      ],
    );
  final threads = AgentThreadsController(gateway: gateway, clock: () => _now);
  addTearDown(threads.dispose);
  await threads.seed();
  if (finished) {
    threads.applyEvent(ThreadEventType.complete, {
      'subagent_id': 'a',
      'goal': 'Audit dependency licences',
      'child_session_id': 'child-a',
      'status': 'completed',
    });
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ThreadScreen(
        threads: threads,
        threadId: 'a',
        chatTitle: 'Release 3.2 planning',
        loadHistory: (sessionId, {required limit, required offset}) async =>
            const [],
      ),
    ),
  );
  await threadFrames(tester);
  addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
  return gateway;
}

Finder get _card => find.byKey(const Key('thread-steer-card'));
Finder get _region => find.byKey(const Key('thread-steer-bar'));
Finder get _field => find.byKey(const Key('thread-steer-field'));
Finder get _steer => find.byKey(const Key('thread-steer-send'));
Finder get _continue => find.byKey(const Key('thread-continue-send'));
Finder get _stop => find.byKey(const Key('thread-stop'));

Color? _buttonColor(WidgetTester tester, Finder button) => tester
    .widget<Material>(
      find.descendant(of: button, matching: find.byType(Material)).first,
    )
    .color;

void _useView(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('steer: the main composer\'s floating card, field and 44dp '
      'controls', (tester) async {
    _useView(tester, const Size(412, 892));
    await _pump(tester);

    // The same primitives as the chat composer, not a copy of its styling.
    expect(
      find.descendant(
        of: find.byType(ThreadSteerBar),
        matching: find.byType(FloatingComposerCard),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _card, matching: find.byType(ComposerTextField)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _card, matching: find.byType(ComposerSendButton)),
      findsOneWidget,
    );
    expect(find.byType(ChatComposer), findsNothing);

    final screen = tester.getRect(find.byType(Scaffold));
    final region = tester.getRect(_region);
    final card = tester.getRect(_card);
    final decoration =
        tester.widget<DecoratedBox>(_card).decoration as BoxDecoration;
    final scheme = Theme.of(tester.element(_card)).colorScheme;
    expect(card.left - screen.left, ChatComposer.sideMargin);
    expect(screen.right - card.right, ChatComposer.sideMargin);
    expect(region.bottom - card.bottom, ChatComposer.bottomMargin);
    expect(decoration.borderRadius, BorderRadius.circular(28));
    expect(decoration.color, scheme.surfaceContainerLow);
    expect(decoration.boxShadow, hasLength(2));

    // Borderless field inside the card, with no prefix icon.
    final field = tester.widget<TextField>(_field);
    expect(find.descendant(of: _card, matching: _field), findsOneWidget);
    expect(field.decoration!.filled, isFalse);
    expect(field.decoration!.border, InputBorder.none);
    expect(field.decoration!.prefixIcon, isNull);
    expect(field.decoration!.hintText, 'Steer this thread…');

    // Stop and Steer: 44dp, on the row below the field, Steer at the end.
    final fieldRect = tester.getRect(
      find.descendant(of: _card, matching: find.byType(ComposerTextField)),
    );
    // The tooltip wraps the 44dp visual; the keyed IconButton is the padded
    // 48dp target.
    final steer = tester.getRect(find.byTooltip('Steer'));
    final stop = tester.getRect(find.byTooltip('Stop thread'));
    expect(tester.getSize(_steer), const Size.square(48));
    for (final control in [steer, stop]) {
      expect(control.size, const Size.square(ChatComposer.controlSize));
      expect(control.top, greaterThanOrEqualTo(fieldRect.bottom));
      expect(card.contains(control.center), isTrue);
    }
    expect(stop.right, lessThan(steer.left));
    expect(card.right - steer.right, lessThanOrEqualTo(12));

    // Main-only controls stay out of the worker composer.
    expect(find.byTooltip('Attach image or file'), findsNothing);
    expect(find.byTooltip('Speak to Hermes'), findsNothing);
    expect(find.byKey(ChatComposer.modelPillKey), findsNothing);
  });

  testWidgets('steer: Send looks disabled until there is text, then is the '
      'primary round button', (tester) async {
    await _pump(tester);
    final scheme = Theme.of(tester.element(_card)).colorScheme;

    expect(tester.widget<IconButton>(_steer).onPressed, isNull);
    expect(_buttonColor(tester, _steer), isNot(scheme.primary));

    await tester.enterText(_field, 'Skip dev-only dependencies');
    await tester.pump();
    expect(tester.widget<IconButton>(_steer).onPressed, isNotNull);
    expect(_buttonColor(tester, _steer), scheme.primary);
  });

  testWidgets('follow-up: the same card; Continue is the round primary send', (
    tester,
  ) async {
    final gateway = await _pump(tester, finished: true);
    final scheme = Theme.of(tester.element(_card)).colorScheme;

    expect(find.byType(FloatingComposerCard), findsOneWidget);
    expect(
      tester.widget<TextField>(_field).decoration!.hintText,
      'Send a follow-up…',
    );
    expect(find.descendant(of: _card, matching: _continue), findsOneWidget);
    expect(_stop, findsNothing);
    expect(_buttonColor(tester, _continue), isNot(scheme.primary));

    await tester.enterText(_field, 'Make the summary shorter');
    await tester.pump();
    expect(_buttonColor(tester, _continue), scheme.primary);
    await tester.tap(_continue);
    await threadFrames(tester);
    expect(gateway.calls, contains('continue a|Make the summary shorter'));
  });

  testWidgets('the transcript scrolls its last row clear of the floating '
      'card', (tester) async {
    _useView(tester, const Size(412, 420));
    await _pump(tester);

    final overlay = tester.getRect(
      find.byKey(const Key('thread-composer-overlay')),
    );
    final list = tester.widget<ListView>(
      find.byKey(const Key('thread-transcript')),
    );
    final padding = list.padding!.resolve(TextDirection.ltr);
    expect(padding.bottom, greaterThanOrEqualTo(overlay.height));

    await tester.drag(
      find.byKey(const Key('thread-transcript')),
      const Offset(0, -2000),
    );
    await threadFrames(tester);
    final last = tester.getRect(find.text('Read file: pubspec.lock'));
    expect(last.bottom, lessThanOrEqualTo(tester.getRect(_card).top));
    // The transcript runs under the card, as in the chat.
    expect(
      tester.getRect(find.byKey(const Key('thread-transcript'))).bottom,
      greaterThan(tester.getRect(_card).top),
    );
  });

  testWidgets('the keyboard opening keeps the same focused field above it', (
    tester,
  ) async {
    _useView(tester, const Size(412, 892));
    await _pump(tester);

    await tester.tap(_field);
    await tester.pump();
    final editable = tester.state<EditableTextState>(
      find.descendant(of: _field, matching: find.byType(EditableText)),
    );
    expect(editable.widget.focusNode.hasFocus, isTrue);

    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    addTearDown(tester.view.resetViewInsets);
    await threadFrames(tester);

    expect(
      tester.state<EditableTextState>(
        find.descendant(of: _field, matching: find.byType(EditableText)),
      ),
      same(editable),
    );
    expect(editable.widget.focusNode.hasFocus, isTrue);
    expect(
      tester.getRect(_card).bottom,
      moreOrLessEquals(892 - 340 - ChatComposer.bottomMargin),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short landscape viewport folds to one row without losing '
      'the field', (tester) async {
    _useView(tester, const Size(860, 412));
    await _pump(tester);
    await tester.enterText(_field, 'keep me');
    await tester.pump();
    final editable = tester.state<EditableTextState>(
      find.descendant(of: _field, matching: find.byType(EditableText)),
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: 230);
    addTearDown(tester.view.resetViewInsets);
    await threadFrames(tester);

    final field = tester.getRect(
      find.descendant(of: _card, matching: find.byType(ComposerTextField)),
    );
    final steer = tester.getRect(_steer);
    expect(steer.left, greaterThanOrEqualTo(field.right));
    expect(steer.bottom, moreOrLessEquals(field.bottom, epsilon: 2));
    expect(
      tester.state<EditableTextState>(
        find.descendant(of: _field, matching: find.byType(EditableText)),
      ),
      same(editable),
    );
    expect(tester.widget<TextField>(_field).controller!.text, 'keep me');
    expect(tester.takeException(), isNull);
  });

  testWidgets('controls are labelled buttons with 48dp targets', (
    tester,
  ) async {
    await _pump(tester);
    await tester.enterText(_field, 'Skip dev-only dependencies');
    await tester.pump();
    final semantics = tester.ensureSemantics();
    for (final label in const ['Steer', 'Stop thread']) {
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      expect(node.rect.width, greaterThanOrEqualTo(48), reason: label);
      expect(node.rect.height, greaterThanOrEqualTo(48), reason: label);
      expect(
        node.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
        reason: label,
      );
    }
    semantics.dispose();
  });

  testWidgets('the steer card clears the unfolded taskbar over an opaque '
      'navigation backdrop (hmy-qwu, hmy-f7t)', (tester) async {
    tester.view.physicalSize = const Size(884, 1032);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 56);
    tester.view.viewPadding = const FakeViewPadding(bottom: 56);
    tester.view.systemGestureInsets = const FakeViewPadding(bottom: 56);
    addTearDown(tester.view.reset);
    await _pump(tester);

    final card = tester.getRect(_card);
    expect(card.bottom, moreOrLessEquals(1032 - 56 - 12));
    final backdrop = find.byKey(FloatingComposerLayer.navigationBackdropKey);
    expect(backdrop, findsOneWidget);
    expect(tester.getRect(backdrop).bottom, 1032);
    expect(tester.getRect(backdrop).top, greaterThan(card.top));
  });
}
