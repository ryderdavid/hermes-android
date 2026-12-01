import 'dart:ui' show Tristate;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/reply_quote.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/composer_harness.dart';

Future<ComposerScaffoldState> _pump(
  WidgetTester tester,
  ComposerHost host,
) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: hermesTheme(Brightness.light),
      home: ComposerScaffold(host: host),
    ),
  );
  await tester.pump();
  return tester.state<ComposerScaffoldState>(find.byType(ComposerScaffold));
}

Finder get _field => find.byKey(const Key('chat-composer-field'));
Finder get _card => find.byKey(ChatComposer.cardKey);
Finder get _send => find.byTooltip('Send');

IconButton _sendButton(WidgetTester tester) =>
    tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.send));

/// The send button renders with the theme's primary only when it can act.
Color? _sendBackground(WidgetTester tester) {
  final material = tester.widget<Material>(
    find
        .descendant(
          of: find.widgetWithIcon(IconButton, Icons.send),
          matching: find.byType(Material),
        )
        .first,
  );
  return material.color;
}

void main() {
  testWidgets('the composer is a floating card detached from the edges', (
    tester,
  ) async {
    await _pump(tester, ComposerHost());
    final screen = tester.getRect(find.byType(Scaffold));
    final bar = tester.getRect(find.byKey(const Key('chat-input-bar')));
    final card = tester.getRect(_card);
    final decoration =
        tester.widget<DecoratedBox>(_card).decoration as BoxDecoration;
    final scheme = Theme.of(tester.element(_card)).colorScheme;

    // 12dp from both side edges and 12dp above the bottom inset.
    expect(card.left - screen.left, ChatComposer.sideMargin);
    expect(screen.right - card.right, ChatComposer.sideMargin);
    expect(bar.bottom - card.bottom, ChatComposer.bottomMargin);
    expect(ChatComposer.sideMargin, 12);
    expect(ChatComposer.bottomMargin, 12);

    // 28dp corners, surfaceContainerLow, a soft shadow.
    expect(decoration.borderRadius, BorderRadius.circular(28));
    expect(decoration.color, scheme.surfaceContainerLow);
    expect(decoration.boxShadow, isNotEmpty);
  });

  testWidgets('the composer is built from the shared floating primitives', (
    tester,
  ) async {
    // The thread view's steer / follow-up input reuses these (hmy-3hi).
    await _pump(tester, ComposerHost());
    final bar = find.byKey(const Key('chat-input-bar'));
    expect(tester.widget(bar), isA<FloatingComposerCard>());
    for (final type in const [
      ComposerFieldLayout,
      ComposerTextField,
      ComposerSendButton,
    ]) {
      expect(
        find.descendant(of: _card, matching: find.byType(type)),
        findsOneWidget,
        reason: '$type',
      );
    }
    expect(
      find.descendant(
        of: find.byType(ComposerTextField),
        matching: find.byKey(const Key('chat-message-composer')),
      ),
      findsOneWidget,
    );
    expect(ChatComposer.cardRadius, FloatingComposerCard.cardRadius);
    expect(ChatComposer.controlSize, FloatingComposerCard.controlSize);
  });

  testWidgets('field spans the card; controls share one row below it', (
    tester,
  ) async {
    await _pump(tester, ComposerHost());
    await expandComposer(tester);
    final card = tester.getRect(_card);
    final field = tester.getRect(_field);

    expect(field.height, greaterThanOrEqualTo(ChatComposer.fieldMinHeight));
    expect(ChatComposer.fieldMinHeight, 52);
    expect(field.left, greaterThanOrEqualTo(card.left));
    expect(field.right, lessThanOrEqualTo(card.right));
    // ~12dp inner padding before the text.
    final text = tester.getRect(find.byType(EditableText));
    expect(text.left - card.left, inInclusiveRange(12, 24));

    final attach = tester.getRect(find.byTooltip('Attach image or file'));
    final mic = tester.getRect(find.byTooltip('Speak to Hermes'));
    final send = tester.getRect(_send);
    for (final control in [attach, mic, send]) {
      // 44dp visual controls, all below the field, on one row.
      expect(control.size, const Size.square(ChatComposer.controlSize));
      expect(control.top, greaterThanOrEqualTo(field.bottom));
      expect(control.center.dy, moreOrLessEquals(send.center.dy));
      expect(card.contains(control.center), isTrue);
    }
    expect(attach.left, lessThan(mic.left));
    expect(mic.right, lessThan(send.left));
    // Two 48dp targets 2dp apart: a 6dp visual gap.
    expect(send.left - mic.right, moreOrLessEquals(6));
  });

  testWidgets('controls keep 48dp touch targets', (tester) async {
    await _pump(tester, ComposerHost(text: 'hi'));
    final semantics = tester.ensureSemantics();
    for (final label in const [
      'Add attachment',
      'Start voice input',
      'Send message',
    ]) {
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      expect(node.rect.width, greaterThanOrEqualTo(48), reason: label);
      expect(node.rect.height, greaterThanOrEqualTo(48), reason: label);
    }
    semantics.dispose();
  });

  testWidgets('the model pill shows model and effort and opens the sheet', (
    tester,
  ) async {
    final host = ComposerHost()
      ..modelLabel = 'fable-5.2'
      ..effortLabel = 'Medium';
    final state = await _pump(tester, host);
    await expandComposer(tester);
    final pill = find.byKey(ChatComposer.modelPillKey);

    expect(pill, findsOneWidget);
    expect(
      find
          .descendant(of: pill, matching: find.byType(RichText))
          .evaluate()
          .any(
            (e) =>
                (e.widget as RichText).text.toPlainText() ==
                'fable-5.2 · Medium',
          ),
      isTrue,
    );
    final attach = tester.getRect(find.byTooltip('Attach image or file'));
    final mic = tester.getRect(find.byTooltip('Speak to Hermes'));
    final pillRect = tester.getRect(pill);
    expect(pillRect.left, greaterThan(attach.right));
    // Sits right after attach (6dp visual gap), not centred in the row.
    expect(pillRect.left - attach.right, moreOrLessEquals(6));
    expect(pillRect.right, lessThan(mic.left));
    expect(pillRect.center.dy, moreOrLessEquals(mic.center.dy));

    await tester.tap(pill);
    expect(host.modelTaps, 1);

    // A running turn disables the pill.
    state.update(() => host.streaming = true);
    await tester.pump();
    await tester.tap(pill, warnIfMissed: false);
    expect(host.modelTaps, 1);
  });

  group('the pill is the only model entry point', () {
    InlineSpan pillSpan(WidgetTester tester) => tester
        .widgetList<RichText>(
          find.descendant(
            of: find.byKey(ChatComposer.modelPillKey),
            matching: find.byType(RichText),
          ),
        )
        .map((text) => text.text)
        .firstWhere((span) => span.toPlainText().startsWith('claude-opus-5-5'));

    testWidgets('model · effort, with the effort muted', (tester) async {
      final host = ComposerHost()
        ..modelLabel = 'claude-opus-5-5'
        ..effortLabel = 'High';
      await _pump(tester, host);
      await expandComposer(tester);

      final span = pillSpan(tester);
      expect(span.toPlainText(), 'claude-opus-5-5 · High');
      final scheme = Theme.of(
        tester.element(find.byKey(ChatComposer.modelPillKey)),
      ).colorScheme;
      TextSpan? effort;
      span.visitChildren((child) {
        if (child is TextSpan && child.text == ' · High') effort = child;
        return effort == null;
      });
      expect(effort?.style?.color, scheme.onSurfaceVariant);
    });

    testWidgets('a null effort shows the model only', (tester) async {
      final host = ComposerHost()..modelLabel = 'claude-opus-5-5';
      await _pump(tester, host);
      await expandComposer(tester);

      expect(pillSpan(tester).toPlainText(), 'claude-opus-5-5');
    });

    testWidgets('a tap opens the sheet; streaming disables it', (tester) async {
      final host = ComposerHost()
        ..modelLabel = 'claude-opus-5-5'
        ..effortLabel = 'High';
      final state = await _pump(tester, host);
      await expandComposer(tester);
      final pill = find.byKey(ChatComposer.modelPillKey);

      await tester.tap(pill);
      expect(host.modelTaps, 1);

      state.update(() => host.streaming = true);
      await tester.pump();
      final semantics = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Model and effort')),
        isSemantics(isButton: true, isEnabled: false),
      );
      semantics.dispose();
      await tester.tap(pill, warnIfMissed: false);
      expect(host.modelTaps, 1);
      expect(
        tester
            .widget<InkWell>(
              find.descendant(of: pill, matching: find.byType(InkWell)),
            )
            .onTap,
        isNull,
      );
    });
  });

  testWidgets(
    'the field grows with a long draft and the controls stay below it',
    (tester) async {
      final host = ComposerHost(
        text: List.generate(4, (i) => 'Line ${i + 1}').join('\n'),
      );
      await _pump(tester, host);
      await expandComposer(tester);

      final field = tester.getRect(_field);
      expect(field.height, greaterThan(ChatComposer.fieldMinHeight));
      expect(tester.getRect(_send).top, greaterThanOrEqualTo(field.bottom));
      expect(tester.getRect(_send).height, ChatComposer.controlSize);
    },
  );

  testWidgets('a short viewport folds to one row without losing the field', (
    tester,
  ) async {
    final host = ComposerHost(text: 'keep me');
    final state = await _pump(tester, host);
    await tester.tap(find.byKey(const Key('chat-message-composer')));
    await tester.pump();
    final editable = tester.state<EditableTextState>(find.byType(EditableText));
    expect(
      tester.getRect(_send).top,
      greaterThanOrEqualTo(tester.getRect(_field).bottom),
    );

    // Landscape with the keyboard up: below the regular card's minimum.
    state.update(() => host.availableHeight = 90);
    await tester.pumpAndSettle();
    final field = tester.getRect(_field);
    final attach = tester.getRect(find.byTooltip('Attach image or file'));
    final send = tester.getRect(_send);
    expect(attach.right, lessThanOrEqualTo(field.left));
    expect(send.left, greaterThanOrEqualTo(field.right));
    expect(send.bottom, moreOrLessEquals(field.bottom, epsilon: 2));
    expect(tester.takeException(), isNull);
    // Same editable, still focused, draft intact.
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(editable),
    );
    expect(editable.widget.focusNode.hasFocus, isTrue);
    expect(host.textController.text, 'keep me');

    state.update(() => host.availableHeight = 600);
    await tester.pumpAndSettle();
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(editable),
    );
    expect(editable.widget.focusNode.hasFocus, isTrue);
  });

  testWidgets('attachment drafts keep a usable tray: a height that fits the '
      'regular card but not the tray goes compact', (tester) async {
    // 168dp: landscape with the keyboard up under the 64dp app bar. The
    // regular card fits (0.85 × 168 ≥ regularMinHeight) but would leave the
    // tray a sliver.
    const height = 168.0;
    expect(height * 0.85, greaterThanOrEqualTo(ChatComposer.regularMinHeight));
    final host = ComposerHost(
      attachments: [ComposerHost.photo(0), ComposerHost.photo(1)],
    )..availableHeight = height;
    await _pump(tester, host);

    final field = tester.getRect(_field);
    final attach = tester.getRect(find.byTooltip('Attach image or file'));
    // Compact: attach sits beside the field, not on a row below it.
    expect(attach.right, lessThanOrEqualTo(field.left));
    final tray = tester.getRect(
      find.descendant(
        of: find.byKey(ChatComposer.cardKey),
        matching: find.byType(ListView),
      ),
    );
    // The tray gets its full share (0.32 × height), not a sliver.
    expect(tray.height, moreOrLessEquals(height * 0.32, epsilon: 1));

    // Without drafts the same height keeps the regular card.
    final plain = ComposerHost()..availableHeight = height;
    await _pump(tester, plain);
    await expandComposer(tester);
    expect(
      tester.getRect(find.byTooltip('Attach image or file')).top,
      greaterThanOrEqualTo(tester.getRect(_field).bottom),
    );
  });

  testWidgets('send goes empty → typing → streaming → stopped', (tester) async {
    final host = ComposerHost();
    final state = await _pump(tester, host);
    final scheme = Theme.of(tester.element(_field)).colorScheme;

    // Empty: disabled-styled (sending an empty draft is a no-op upstream).
    expect(_sendBackground(tester), isNot(scheme.primary));

    // Typing: an enabled primary Send.
    await tester.enterText(
      find.byKey(const Key('chat-message-composer')),
      'Hi',
    );
    await tester.pump();
    expect(_sendBackground(tester), scheme.primary);
    await tester.tap(_send);
    expect(host.sends, 1);

    // Streaming: a separate Stop appears; Send stays as Steer in its slot.
    state.update(() => host.streaming = true);
    await tester.pump();
    expect(find.byTooltip('Stop response'), findsOneWidget);
    expect(find.byKey(ChatComposer.steerKey), findsOneWidget);
    await tester.tap(find.byTooltip('Stop response'));
    expect(host.stops, 1);
    expect(host.sends, 1, reason: 'Stop never submits');
    expect(host.textController.text, 'Hi', reason: 'Stop keeps the draft');

    // Stopped: back to Send with the draft intact.
    state.update(() => host.streaming = false);
    await tester.pump();
    expect(_sendButton(tester).onPressed, isNotNull);
    expect(host.textController.text, 'Hi');
  });

  testWidgets('attachments alone make send look enabled', (tester) async {
    await _pump(tester, ComposerHost(attachments: [ComposerHost.photo(0)]));
    final scheme = Theme.of(tester.element(_field)).colorScheme;

    expect(_sendBackground(tester), scheme.primary);
    expect(find.bySemanticsLabel('Attachment drafts'), findsOneWidget);
  });

  testWidgets('without a model the composer holds attach, field, mic, send', (
    tester,
  ) async {
    await _pump(tester, ComposerHost());

    // Spoken replies live in the overflow menu, and no pill shows without
    // a model.
    expect(find.byKey(ChatComposer.modelPillKey), findsNothing);
    expect(find.byKey(const Key('chat-spoken-replies-chip')), findsNothing);
    expect(find.byType(IconButton), findsNWidgets(3));
  });

  testWidgets('Stop springs to a rounded square; Send is round', (
    tester,
  ) async {
    final host = ComposerHost(text: 'Hi');
    final state = await _pump(tester, host);
    double radius(IconData icon) {
      final button = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, icon),
      );
      final shape =
          button.style!.shape!.resolve(<WidgetState>{})!
              as RoundedRectangleBorder;
      return (shape.borderRadius as BorderRadius).topLeft.x;
    }

    expect(radius(Icons.send), ChatComposer.controlSize / 2);
    state.update(() => host.streaming = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(radius(Icons.stop_rounded), closeTo(14, 0.5));
  });

  testWidgets('keeps upstream field behaviour: Enter is a newline', (
    tester,
  ) async {
    await _pump(tester, ComposerHost());
    await expandComposer(tester);
    final field = tester.widget<TextField>(
      find.byKey(const Key('chat-message-composer')),
    );

    expect(field.textInputAction, TextInputAction.newline);
    expect(field.keyboardType, TextInputType.multiline);
    expect(field.minLines, 1);
    expect(field.maxLines, 5);
    expect(field.textCapitalization, TextCapitalization.sentences);
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('one-line text is vertically centred in the field at $scale', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: hermesTheme(Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: ComposerScaffold(host: ComposerHost()),
        ),
      );
      await tester.pump();
      await expandComposer(tester);

      final field = tester.getRect(_field);
      final text = tester.getRect(find.byType(EditableText));
      expect(text.center.dy, moreOrLessEquals(field.center.dy, epsilon: 0.5));
    });
  }

  /// Accessibility services (TalkBack, voice keyboards pressing Send via
  /// ACTION_CLICK) see a merged semantics node for the send/stop button. The
  /// merge must keep the tap action: a button node with no tap action is
  /// reported to Android as a non-clickable button and cannot be pressed.
  testWidgets('send button stays a tappable button to accessibility services', (
    tester,
  ) async {
    final host = ComposerHost(text: 'hello');
    await _pump(tester, host);
    // Keep the semantics tree alive after getSemantics, or performAction
    // (below) dispatches into a disposed tree.
    final semantics = tester.ensureSemantics();

    final node = tester.getSemantics(
      find.widgetWithIcon(IconButton, Icons.send),
    );
    final data = node.getSemanticsData();
    expect(data.label, 'Send message');
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isEnabled, Tristate.isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);

    // What a voice keyboard's ACTION_CLICK does.
    node.owner?.performAction(node.id, SemanticsAction.tap);
    await tester.pump();
    expect(host.sends, 1);
    semantics.dispose();
  });

  testWidgets('stop button stays a tappable button while streaming', (
    tester,
  ) async {
    final host = ComposerHost()..streaming = true;
    await _pump(tester, host);
    final semantics = tester.ensureSemantics();

    final node = tester.getSemantics(
      find.widgetWithIcon(IconButton, Icons.stop_rounded),
    );
    final data = node.getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isEnabled, Tristate.isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);

    node.owner?.performAction(node.id, SemanticsAction.tap);
    await tester.pump();
    expect(host.stops, 1);
    semantics.dispose();
  });

  testWidgets('Steer holds the Send slot while streaming and submits', (
    tester,
  ) async {
    final host = ComposerHost()..streaming = true;
    await _pump(tester, host);

    // No draft: Steer is shown but looks disabled.
    final scheme = Theme.of(tester.element(_field)).colorScheme;
    expect(find.byKey(ChatComposer.steerKey), findsOneWidget);
    expect(_sendBackground(tester), isNot(scheme.primary));

    await tester.enterText(find.byType(TextField), 'prefer sqlite');
    await tester.pump();
    expect(_sendBackground(tester), scheme.primary);

    await tester.tap(find.byKey(ChatComposer.steerKey));
    await tester.pump();
    expect(host.sends, 1);
    expect(host.stops, 0);
  });

  for (final height in [800.0, 300.0]) {
    final layout = height > 400 ? 'regular' : 'compact';
    testWidgets('$layout: Voice and Send centres do not move when Stop '
        'appears; Stop sits left of Voice', (tester) async {
      for (final draft in ['', 'Hi']) {
        final host = ComposerHost(text: draft)..availableHeight = height;
        final state = await _pump(tester, host);
        final field = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        final mic = find.byTooltip('Speak to Hermes');
        Offset micAt() => tester.getCenter(mic);
        Offset sendAt() => tester.getCenter(find.byIcon(Icons.send));
        final idleMic = micAt();
        final idleSend = sendAt();
        expect(find.byKey(ChatComposer.stopKey), findsNothing);

        state.update(() => host.streaming = true);
        await tester.pump();
        expect(micAt(), idleMic);
        expect(sendAt(), idleSend);
        final stop = tester.getRect(find.byKey(ChatComposer.stopKey));
        expect(stop.center.dx, lessThan(idleMic.dx));
        expect(stop.width, greaterThanOrEqualTo(48));
        expect(stop.height, greaterThanOrEqualTo(48));
        // The same field instance keeps the draft.
        expect(tester.state(find.byType(EditableText)), same(field));
        expect(host.textController.text, draft);

        state.update(() => host.streaming = false);
        await tester.pump();
        expect(micAt(), idleMic);
        expect(sendAt(), idleSend);
        expect(find.byKey(ChatComposer.stopKey), findsNothing);
      }
    });
  }

  // chat-review-and-compose D7: while the field does not have focus the
  // composer folds to one row; focusing it restores the expanded composer.
  group('folded idle composer', () {
    Finder preview() => find.byKey(ComposerTextField.foldedPreviewKey);
    EditableTextState editable(WidgetTester tester) =>
        tester.state<EditableTextState>(find.byType(EditableText));
    bool focused(WidgetTester tester) =>
        editable(tester).widget.focusNode.hasFocus;
    Rect fieldRect(WidgetTester tester) => tester.getRect(_field);

    /// One row: attach, the field, then the trailing controls, all centred
    /// on the field's row inside the card.
    void expectOneRow(WidgetTester tester, List<Finder> trailing) {
      final card = tester.getRect(_card);
      final field = fieldRect(tester);
      final attach = tester.getRect(find.byTooltip('Attach image or file'));
      expect(field.height, 48);
      expect(attach.right, lessThanOrEqualTo(field.left));
      var left = field.right;
      for (final finder in trailing) {
        final rect = tester.getRect(finder);
        expect(rect.left, greaterThanOrEqualTo(left - 0.01));
        expect(rect.center.dy, moreOrLessEquals(field.center.dy, epsilon: 2));
        expect(card.contains(rect.center), isTrue);
        left = rect.right;
      }
    }

    testWidgets('reading the chat: one row with "Tap to type…", mic and a '
        'disabled Send; no model pill', (tester) async {
      final host = ComposerHost()
        ..modelLabel = 'fable-5.2'
        ..effortLabel = 'Medium';
      await _pump(tester, host);

      expect(preview(), findsOneWidget);
      expect(find.text('Tap to type…', findRichText: true), findsOneWidget);
      expect(find.byKey(ChatComposer.modelPillKey), findsNothing);
      expectOneRow(tester, [find.byTooltip('Speak to Hermes'), _send]);
      final scheme = Theme.of(tester.element(_card)).colorScheme;
      expect(_sendBackground(tester), isNot(scheme.primary));

      // The regular card margins, not the short-viewport compact ones.
      final screen = tester.getRect(find.byType(Scaffold));
      final bar = tester.getRect(find.byKey(const Key('chat-input-bar')));
      final card = tester.getRect(_card);
      expect(card.left - screen.left, ChatComposer.sideMargin);
      expect(screen.right - card.right, ChatComposer.sideMargin);
      expect(bar.bottom - card.bottom, ChatComposer.bottomMargin);
      expect(card.top - bar.top, ChatComposer.topMargin);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping the field focuses it and restores the expanded '
        'composer with the model pill', (tester) async {
      final host = ComposerHost()
        ..modelLabel = 'fable-5.2'
        ..effortLabel = 'Medium';
      await _pump(tester, host);
      final before = editable(tester);

      await tester.tap(find.byType(TextField));
      await tester.pump();

      expect(focused(tester), isTrue);
      expect(editable(tester), same(before));
      expect(preview(), findsNothing);
      expect(find.byKey(ChatComposer.modelPillKey), findsOneWidget);
      final field = fieldRect(tester);
      expect(field.height, greaterThanOrEqualTo(ChatComposer.fieldMinHeight));
      for (final control in [
        find.byTooltip('Attach image or file'),
        find.byKey(ChatComposer.modelPillKey),
        find.byTooltip('Speak to Hermes'),
        _send,
      ]) {
        expect(tester.getRect(control).top, greaterThanOrEqualTo(field.bottom));
      }
      expect(
        tester.widget<TextField>(find.byType(TextField)).maxLines,
        5,
        reason: 'expanded keeps the field as it was',
      );
    });

    testWidgets('a typing pause and a hidden keyboard keep it expanded', (
      tester,
    ) async {
      final host = ComposerHost()..modelLabel = 'fable-5.2';
      await _pump(tester, host);
      await expandComposer(tester);
      await tester.enterText(find.byType(TextField), 'Half a thou');
      await tester.pump(const Duration(seconds: 30));
      expect(focused(tester), isTrue);
      expect(preview(), findsNothing);
      expect(find.byKey(ChatComposer.modelPillKey), findsOneWidget);

      // The keyboard goes away while the field keeps focus.
      tester.testTextInput.hide();
      await tester.pump();
      expect(focused(tester), isTrue);
      expect(preview(), findsNothing);
      expect(find.byKey(ChatComposer.modelPillKey), findsOneWidget);
    });

    testWidgets('an unsent two-line draft folds to its first line with the '
        'same field, cursor and selection', (tester) async {
      final host = ComposerHost();
      await _pump(tester, host);
      await expandComposer(tester);
      final field = editable(tester);
      await tester.enterText(find.byType(TextField), 'First line\nsecond line');
      const selection = TextSelection(baseOffset: 0, extentOffset: 5);
      host.textController.selection = selection;
      await tester.pump();

      // The screen takes the focus away (ChatScreen does on a transcript
      // tap; see chat_history_scroll_test).
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      expect(focused(tester), isFalse);
      expect(preview(), findsOneWidget);
      final previewText = tester.widget<RichText>(
        find.text('First line…', findRichText: true),
      );
      expect(previewText.maxLines, 1);
      expect(previewText.overflow, TextOverflow.ellipsis);
      expect(fieldRect(tester).height, 48);
      expect(
        tester.widget<TextField>(find.byType(TextField)).maxLines,
        5,
        reason: 'folding never filters line breaks',
      );
      final scheme = Theme.of(tester.element(_card)).colorScheme;
      expect(_sendBackground(tester), scheme.primary);
      expect(editable(tester), same(field));
      expect(host.textController.text, 'First line\nsecond line');
      expect(host.textController.selection, selection);

      // A single tap later (not a double tap, which selects a word) lands
      // mid-draft, yet the field keeps the selection it had.
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focused(tester), isTrue);
      expect(editable(tester), same(field));
      expect(host.textController.text, 'First line\nsecond line');
      expect(host.textController.selection, selection);
      expect(fieldRect(tester).height, greaterThan(48));
    });

    testWidgets('taps on the card\'s own controls keep it expanded', (
      tester,
    ) async {
      final host = ComposerHost()..modelLabel = 'fable-5.2';
      await _pump(tester, host);
      await expandComposer(tester);
      await tester.enterText(find.byType(TextField), 'Hi');
      await tester.pump();

      await tester.tap(_send);
      await tester.pump();
      expect(host.sends, 1);
      expect(focused(tester), isTrue);
      expect(preview(), findsNothing);
    });

    testWidgets('a running turn folds to Stop, mic and Steer; Stop stops', (
      tester,
    ) async {
      final host = ComposerHost(text: 'prefer sqlite')..streaming = true;
      await _pump(tester, host);
      await tester.pump(const Duration(milliseconds: 400));

      expect(preview(), findsOneWidget);
      expectOneRow(tester, [
        find.byKey(ChatComposer.stopKey),
        find.byTooltip('Speak to Hermes'),
        find.byKey(ChatComposer.steerKey),
      ]);

      await tester.tap(find.byKey(ChatComposer.stopKey));
      expect(host.stops, 1);
      expect(host.sends, 0);
      await tester.tap(find.byKey(ChatComposer.steerKey));
      expect(host.sends, 1);
      expect(host.textController.text, 'prefer sqlite');
    });

    testWidgets('folded Send sends the draft, as expanded Send does', (
      tester,
    ) async {
      final host = ComposerHost(text: 'Ship it');
      await _pump(tester, host);
      expect(preview(), findsOneWidget);
      await tester.tap(_send);
      expect(host.sends, 1);
    });

    testWidgets('attachments, a quote, compaction or dictation keep it '
        'expanded without focus', (tester) async {
      Future<void> expectExpanded(ComposerHost host, String reason) async {
        await _pump(tester, host);
        expect(focused(tester), isFalse, reason: reason);
        expect(preview(), findsNothing, reason: reason);
        expect(
          tester.getRect(find.byTooltip('Attach image or file')).top,
          greaterThanOrEqualTo(fieldRect(tester).bottom),
          reason: reason,
        );
      }

      await expectExpanded(
        ComposerHost(
          attachments: [ComposerHost.photo(0), ComposerHost.photo(1)],
        ),
        'attachments',
      );
      // The drafts tray keeps its move and remove controls.
      expect(find.bySemanticsLabel('Attachment drafts'), findsOneWidget);
      await expectExpanded(
        ComposerHost(replyQuote: const ReplyQuote(text: 'The fade stops.')),
        'quote',
      );

      final compacting = ComposerHost();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: hermesTheme(Brightness.light),
          home: Scaffold(
            body: Column(
              children: [
                const Expanded(child: SizedBox.shrink()),
                ChatComposer(
                  compacting: true,
                  availableHeight: 600,
                  textController: compacting.textController,
                  textEnabled: true,
                  attachments: const [],
                  attachmentsBusy: false,
                  onMoveAttachment: (_, _) {},
                  onRetryAttachment: (_) {},
                  onRemoveAttachment: (_) {},
                  voiceComposer: compacting.voiceComposer,
                  onStartVoice: () {},
                  onAttach: () {},
                  streaming: false,
                  onSend: () {},
                  onStop: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(preview(), findsNothing, reason: 'compaction');

      final dictating = ComposerHost();
      final state = await _pump(tester, dictating);
      expect(preview(), findsOneWidget);
      await tester.runAsync(() => dictating.voiceComposer.start());
      state.update(() {});
      await tester.pump();
      expect(dictating.voiceComposer.listening, isTrue);
      expect(preview(), findsNothing, reason: 'dictation');
      await tester.runAsync(() => dictating.voiceComposer.cancel());
      state.update(() {});
      await tester.pump();
      expect(preview(), findsOneWidget, reason: 'dictation ended');
    });

    testWidgets('folded controls are labelled buttons with 48dp targets and '
        'the field still reads as the message field', (tester) async {
      final host = ComposerHost(text: 'hi');
      final state = await _pump(tester, host);
      final semantics = tester.ensureSemantics();
      for (final label in const [
        'Add attachment',
        'Start voice input',
        'Send message',
      ]) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node.rect.width, greaterThanOrEqualTo(48), reason: label);
        expect(node.rect.height, greaterThanOrEqualTo(48), reason: label);
        // Voice only becomes tappable once speech is available.
        if (label != 'Start voice input') {
          expect(
            node.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
            reason: label,
          );
        }
      }
      final field = tester.getSemantics(find.byType(EditableText));
      expect(field.getSemanticsData().flagsCollection.isTextField, isTrue);
      expect(field.getSemanticsData().value, 'hi');
      // The preview text is not read a second time.
      expect(find.bySemanticsLabel('hi'), findsNothing);

      // A running turn adds Stop in its own 48dp target.
      state.update(() => host.streaming = true);
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.getSize(find.byKey(ChatComposer.stopKey)),
        const Size.square(48),
      );
      semantics.dispose();
    });

    for (final width in [320.0, 840.0]) {
      testWidgets('folds without overflow at ${width.toInt()}dp', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await _pump(
          tester,
          ComposerHost(
            text: 'A long draft that cannot fit on one folded row ' * 4,
          )..streaming = true,
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expectOneRow(tester, [
          find.byKey(ChatComposer.stopKey),
          find.byTooltip('Speak to Hermes'),
          find.byKey(ChatComposer.steerKey),
        ]);
        expect(
          tester.getRect(_card).right,
          lessThanOrEqualTo(width - ChatComposer.sideMargin),
        );
      });
    }

    testWidgets('a disabled field stays folded and cannot be focused', (
      tester,
    ) async {
      final host = ComposerHost();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: hermesTheme(Brightness.light),
          home: Scaffold(
            body: Column(
              children: [
                const Expanded(child: SizedBox.shrink()),
                ChatComposer(
                  availableHeight: 600,
                  textController: host.textController,
                  textEnabled: false,
                  attachments: const [],
                  attachmentsBusy: false,
                  onMoveAttachment: (_, _) {},
                  onRetryAttachment: (_) {},
                  onRemoveAttachment: (_) {},
                  voiceComposer: host.voiceComposer,
                  onStartVoice: null,
                  onAttach: null,
                  streaming: false,
                  onSend: null,
                  onStop: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focused(tester), isFalse);
      expect(preview(), findsOneWidget);
    });
  });
}
