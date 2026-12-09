// Reply to a specific Hermes reply (assistant-reply-actions: Reply to a
// specific reply; chat-composer: Reply quote above the draft). Reply on one
// completed reply quotes exactly that reply above the draft without sending;
// switching or removing the quote keeps the draft, attachments and focus;
// Send carries the exact quote ahead of the user's words, and the sent and
// reopened bubble draws the quote apart from them. Ordinary prompts are
// untouched, and a rejected send, a retry or an edit never leaks a stale
// quote or shows the raw quote in the draft.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/models/attachment_draft.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/utils/reply_quote.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/widgets/reply_footer.dart';
import 'package:hermes_android/core/widgets/reply_quote_view.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_voice_composer_adapter.dart';

/// The older reply has blank lines, indentation, a blockquote and a code
/// fence, so an exact round trip is visible.
const _olderAnswer =
    'The fade stops above the navigation buttons.\n'
    '\n'
    '  Indented line\n'
    '> a line that starts with a quote mark\n'
    '```\n'
    'code();\n'
    '```';
const _newerAnswer = 'The thumbnails wrap to the next row.';

List<Map<String, dynamic>> _rows() => [
  {'id': 11, 'role': 'user', 'content': 'first question', 'timestamp': 1.0},
  {'id': 12, 'role': 'assistant', 'content': _olderAnswer, 'timestamp': 2.0},
  {'id': 13, 'role': 'user', 'content': 'second question', 'timestamp': 3.0},
  {'id': 14, 'role': 'assistant', 'content': _newerAnswer, 'timestamp': 4.0},
];

class _HistoryClient extends http.BaseClient {
  _HistoryClient(this.rows);

  List<Map<String, dynamic>> rows;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method != 'GET' || !request.url.path.endsWith('/messages')) {
      return http.StreamedResponse(Stream.value(utf8.encode('{}')), 404);
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode({'data': rows}))),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

class _Submits {
  final texts = <String>[];

  /// Completes the open turn; null answers at once.
  Completer<void>? hold;
  Object? reject;

  Future<void> call({
    required String sessionId,
    required String text,
    required StreamCallback onEvent,
    required void Function() onSent,
  }) async {
    texts.add(text);
    final failure = reject;
    if (failure != null) {
      reject = null;
      throw failure;
    }
    onSent();
    await hold?.future;
  }
}

const _session = Session(
  id: 'reply-quote-session',
  title: 'Reply quote',
  model: 'fixture-model',
  source: 'api_server',
  messageCount: 4,
  isActive: false,
  preview: '',
  startedAt: 1,
);

Widget _chat(
  _HistoryClient client,
  _Submits submits, {
  Session session = _session,
  List<AttachmentDraft> drafts = const [],
  double textScale = 1,
}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: preferredSupportedLocales(),
  localeListResolutionCallback: resolvePreferredLocale,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: ChatScreen(
    connection: SavedConnection(
      id: 'reply-quote-fixture',
      label: 'Reply quote fixture',
      host: 'reply-quote.invalid',
      port: 8642,
      apiKey: 'fixture-key',
    ),
    session: session,
    testApiClient: ApiClient(
      baseUrl: 'https://reply-quote.invalid',
      apiKey: 'fixture-key',
      httpClient: client,
    ),
    testRemotePromptSubmit: submits.call,
    testInitialAttachmentDrafts: drafts,
    testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  _HistoryClient client,
  _Submits submits, {
  List<AttachmentDraft> drafts = const [],
  double textScale = 1,
}) async {
  SharedPreferences.setMockInitialValues({'verbose_mode': false});
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
  await tester.pumpWidget(
    _chat(client, submits, drafts: drafts, textScale: textScale),
  );
  await tester.pumpAndSettle();
}

Finder get _transcript => find
    .descendant(
      of: find.byKey(const ValueKey<String>('chat-transcript')),
      matching: find.byType(Scrollable),
    )
    .first;

Finder _bubble(String text, {bool user = false}) => find.byWidgetPredicate(
  (widget) =>
      widget is MessageBubble &&
      widget.isUser == user &&
      widget.content == text,
);

final _field = find.byKey(const Key('chat-message-composer'));
final _editable = find.descendant(
  of: _field,
  matching: find.byType(EditableText),
);

String _draft(WidgetTester tester) =>
    tester.widget<TextField>(_field).controller!.text;

Future<void> _tapReply(WidgetTester tester, String reply) async {
  final bubble = _bubble(reply);
  await tester.scrollUntilVisible(bubble, -200, scrollable: _transcript);
  await tester.pumpAndSettle();
  final target = find.descendant(
    of: bubble,
    matching: find.byKey(ReplyFooter.replyKey),
  );
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
}

ReplyQuote? _composerQuote(WidgetTester tester) =>
    tester.widget<ChatComposer>(find.byType(ChatComposer)).replyQuote;

AttachmentDraft _attachedDraft(String name) => AttachmentDraft(
  id: name,
  cachedPath: 'C:/synthetic/$name.txt',
  name: '$name.txt',
  byteLength: 4,
  mediaType: 'text/plain',
  kind: AttachmentDraftKind.genericFile,
  status: AttachmentDraftStatus.attached,
  refText: '@file:$name-ref',
);

void main() {
  group('wire format', () {
    test('round-trips the exact quote and body', () {
      const quote = ReplyQuote(text: _olderAnswer);
      const body = '> my own quote\n\nand my words';
      final wire = attachReplyQuote(body, quote);
      expect(
        wire,
        '$kReplyQuoteHeader\n'
        '> The fade stops above the navigation buttons.\n'
        '>\n'
        '>   Indented line\n'
        '> > a line that starts with a quote mark\n'
        '> ```\n'
        '> code();\n'
        '> ```\n'
        '\n'
        '$body',
      );
      final split = splitReplyQuote(wire);
      expect(split.quote?.text, _olderAnswer);
      expect(split.body, body);
      // A quote with no words of the user's (attachments only).
      final bare = splitReplyQuote(attachReplyQuote('', quote));
      expect(bare.quote?.text, _olderAnswer);
      expect(bare.body, '');
    });

    test('ordinary prompts are untouched both ways', () {
      expect(attachReplyQuote('hello', null), 'hello');
      expect(attachReplyQuote('hello', const ReplyQuote(text: '')), 'hello');
      for (final text in [
        'hello',
        '> a blockquote of my own\n\ntext',
        '$kReplyQuoteHeader is what the app writes',
        '$kReplyQuoteHeader\nno quote marks here',
        '$kReplyQuoteHeader\n> quoted\nlazy continuation',
        '$kReplyQuoteHeader\n',
        ' $kReplyQuoteHeader\n> x',
      ]) {
        final split = splitReplyQuote(text);
        expect(split.quote, isNull, reason: text);
        expect(split.body, text, reason: text);
      }
    });

    test('a quote drops only outer blank lines and trailing space', () {
      final quote = ReplyQuote.ofReply(
        '\n\n  first\nsecond  \n\n',
        sourceId: 7,
      );
      expect(quote.text, '  first\nsecond');
      expect(quote.sourceId, '7');
      expect(quote.isFrom('other text', 7), isTrue);
      expect(quote.isFrom('  first\nsecond', 8), isFalse);
      expect(const ReplyQuote(text: 'a').isFrom('a\n', null), isTrue);
    });
  });

  group('in the chat', () {
    testWidgets('Reply on the older of two replies quotes exactly it, keeps '
        'the draft and sends nothing; Send carries it with the reply', (
      tester,
    ) async {
      final client = _HistoryClient(_rows());
      final submits = _Submits()..hold = Completer<void>();
      await _pump(tester, client, submits);

      await tester.enterText(_field, 'Can you show me an example?');
      await _tapReply(tester, _olderAnswer);

      expect(submits.texts, isEmpty, reason: 'Reply never sends');
      expect(_draft(tester), 'Can you show me an example?');
      expect(_composerQuote(tester)?.text, _olderAnswer);
      expect(_composerQuote(tester)?.sourceId, '12');
      final quoteCard = find.byKey(ReplyQuoteView.composerKey);
      expect(quoteCard, findsOneWidget);
      expect(
        find.descendant(
          of: quoteCard,
          matching: find.text('Replying to Hermes'),
        ),
        findsOneWidget,
      );
      // The quote sits above the draft, apart from it, inside the card.
      final card = tester.getRect(find.byKey(ChatComposer.cardKey));
      final quoteRect = tester.getRect(quoteCard);
      expect(quoteRect.bottom, lessThanOrEqualTo(tester.getRect(_field).top));
      expect(card.contains(quoteRect.topLeft), isTrue);
      // The straight bar is inset inside the tonal bubble.
      final bar = tester.getRect(
        find.descendant(
          of: quoteCard,
          matching: find.byKey(ReplyQuoteView.barKey),
        ),
      );
      expect(bar.width, ReplyQuoteView.barWidth);
      expect(bar.left - quoteRect.left, ReplyQuoteView.barInset);
      // The selected reply's Reply is marked; the other's is not.
      ReplyFooter footerOf(String reply) => tester.widget<ReplyFooter>(
        find.descendant(of: _bubble(reply), matching: find.byType(ReplyFooter)),
      );
      expect(footerOf(_olderAnswer).replySelected, isTrue);
      await tester.scrollUntilVisible(
        _bubble(_newerAnswer),
        200,
        scrollable: _transcript,
      );
      expect(footerOf(_newerAnswer).replySelected, isFalse);
      // The raw quote never enters the visible draft.
      expect(_draft(tester), isNot(contains(kReplyQuoteHeader)));

      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      await tester.pump();

      expect(submits.texts, [
        attachReplyQuote(
          'Can you show me an example?',
          const ReplyQuote(text: _olderAnswer),
        ),
      ]);
      expect(_composerQuote(tester), isNull, reason: 'sent with the message');
      expect(_draft(tester), isEmpty);

      // The sent bubble shows the quote apart from the user's words.
      final sent = _bubble('Can you show me an example?', user: true);
      expect(sent, findsOneWidget);
      expect(tester.widget<MessageBubble>(sent).replyQuote?.text, _olderAnswer);
      final sentQuote = find.descendant(
        of: sent,
        matching: find.byKey(ReplyQuoteView.sentKey),
      );
      expect(sentQuote, findsOneWidget);
      expect(
        tester.getRect(sentQuote).bottom,
        lessThanOrEqualTo(
          tester
              .getRect(
                find.descendant(
                  of: sent,
                  matching: find.text('Can you show me an example?'),
                ),
              )
              .top,
        ),
      );
      expect(find.textContaining(kReplyQuoteHeader), findsNothing);

      submits.hold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('a reopened chat draws a stored reply quote apart from the '
        'words, and Edit puts both back without the raw quote', (tester) async {
      final wire = attachReplyQuote(
        'Show me an example',
        const ReplyQuote(text: _olderAnswer),
      );
      final client = _HistoryClient([
        ..._rows(),
        {'id': 15, 'role': 'user', 'content': wire, 'timestamp': 5.0},
        {'id': 16, 'role': 'assistant', 'content': 'Here', 'timestamp': 6.0},
      ]);
      final submits = _Submits();
      await _pump(tester, client, submits);

      final sent = _bubble('Show me an example', user: true);
      expect(sent, findsOneWidget);
      expect(
        find.descendant(of: sent, matching: find.byKey(ReplyQuoteView.sentKey)),
        findsOneWidget,
      );
      expect(find.textContaining(kReplyQuoteHeader), findsNothing);
      // An ordinary user prompt has no quote.
      await tester.scrollUntilVisible(
        _bubble('second question', user: true),
        -200,
        scrollable: _transcript,
      );
      expect(
        tester
            .widget<MessageBubble>(_bubble('second question', user: true))
            .replyQuote,
        isNull,
      );

      tester.widget<MessageBubble>(sent).onEdit!();
      await tester.pump();
      expect(_draft(tester), 'Show me an example');
      expect(_composerQuote(tester)?.text, _olderAnswer);
      expect(submits.texts, isEmpty);
    });

    testWidgets('switching and removing the quote keep the draft, the '
        'attachments and the focused field', (tester) async {
      final client = _HistoryClient(_rows());
      final submits = _Submits();
      await _pump(tester, client, submits, drafts: [_attachedDraft('notes')]);

      await tester.showKeyboard(_field);
      await tester.enterText(_field, 'Draft in progress');
      final editable = tester.state<EditableTextState>(_editable);
      expect(editable.widget.focusNode.hasFocus, isTrue);

      await _tapReply(tester, _olderAnswer);
      expect(_composerQuote(tester)?.text, _olderAnswer);
      await _tapReply(tester, _newerAnswer);
      expect(_composerQuote(tester)?.text, _newerAnswer);
      expect(_draft(tester), 'Draft in progress');
      expect(find.text('notes.txt'), findsOneWidget);
      expect(tester.state<EditableTextState>(_editable), same(editable));
      expect(editable.widget.focusNode.hasFocus, isTrue);

      await tester.tap(find.byKey(ReplyQuoteView.removeKey));
      await tester.pump();
      expect(_composerQuote(tester), isNull);
      expect(find.byKey(ReplyQuoteView.composerKey), findsNothing);
      expect(_draft(tester), 'Draft in progress');
      expect(find.text('notes.txt'), findsOneWidget);
      expect(tester.state<EditableTextState>(_editable), same(editable));
      expect(editable.widget.focusNode.hasFocus, isTrue);
      expect(find.byTooltip('Remove quote'), findsNothing);
      expect(submits.texts, isEmpty);
    });

    testWidgets('an ordinary prompt is sent exactly as typed', (tester) async {
      final client = _HistoryClient(_rows());
      final submits = _Submits();
      await _pump(tester, client, submits);
      await tester.enterText(_field, 'Just a question');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(submits.texts, ['Just a question']);
      expect(find.byKey(ReplyQuoteView.sentKey), findsNothing);
    });

    testWidgets('a rejected send gives back the draft and its quote; a quote '
        'chosen meanwhile is kept', (tester) async {
      final client = _HistoryClient(_rows());
      final submits = _Submits()
        ..reject = JsonRpcError('prompt.submit', 'connection closed');
      await _pump(tester, client, submits);

      await tester.enterText(_field, 'My reply');
      await _tapReply(tester, _olderAnswer);
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(submits.texts.single, startsWith(kReplyQuoteHeader));
      expect(_draft(tester), 'My reply');
      expect(_composerQuote(tester)?.text, _olderAnswer);
      expect(find.byKey(ReplyQuoteView.sentKey), findsNothing);

      // Send again, now accepted: the quote goes once and is consumed.
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(submits.texts, hasLength(2));
      expect(submits.texts.last, submits.texts.first);
      expect(_composerQuote(tester), isNull);
    });

    testWidgets('Regenerate resends the stored quoted prompt and leaves the '
        'composer quote alone', (tester) async {
      final wire = attachReplyQuote(
        'Why?',
        const ReplyQuote(text: _newerAnswer),
      );
      final client = _HistoryClient([
        ..._rows(),
        {'id': 15, 'role': 'user', 'content': wire, 'timestamp': 5.0},
        {'id': 16, 'role': 'assistant', 'content': 'Because', 'timestamp': 6.0},
      ]);
      final submits = _Submits();
      await _pump(tester, client, submits);

      await _tapReply(tester, _olderAnswer);
      await tester.scrollUntilVisible(
        _bubble('Because'),
        200,
        scrollable: _transcript,
      );
      await tester.widget<MessageBubble>(_bubble('Because')).onRetry!();
      await tester.pumpAndSettle();

      expect(submits.texts, [wire]);
      expect(_composerQuote(tester)?.text, _olderAnswer);
      expect(_draft(tester), isNot(contains(kReplyQuoteHeader)));
    });

    testWidgets('typed text that looks like an empty reply quote stays literal '
        'prose, byte for byte, through Edit and resend (hmy-2pi)', (
      tester,
    ) async {
      // Only blank or whitespace quoted lines, at the end of the text or
      // before a blank separator and a body, are authored text, not a quote.
      for (final text in [
        '$kReplyQuoteHeader\n>',
        '$kReplyQuoteHeader\n>\n>',
        '$kReplyQuoteHeader\n>   ',
        '$kReplyQuoteHeader\n>\n',
        '$kReplyQuoteHeader\n>\n> \t\n\nmy words',
        '$kReplyQuoteHeader\n>\n\n',
      ]) {
        final split = splitReplyQuote(text);
        expect(split.quote, isNull, reason: text);
        expect(split.body, text, reason: text);
      }
      // A real quote with blank and whitespace lines among its words still
      // round-trips exactly, with or without a body.
      const spaced = 'first\n\n  \nsecond\n\n\nthird';
      for (final body in ['', 'and my words', '\nafter a blank']) {
        final split = splitReplyQuote(
          attachReplyQuote(body, const ReplyQuote(text: spaced)),
        );
        expect(split.quote?.text, spaced, reason: body);
        expect(split.body, body, reason: body);
      }

      const typed = '$kReplyQuoteHeader\n>';
      final client = _HistoryClient([
        ..._rows(),
        {'id': 15, 'role': 'user', 'content': typed, 'timestamp': 5.0},
        {'id': 16, 'role': 'assistant', 'content': 'Noted', 'timestamp': 6.0},
      ]);
      final submits = _Submits();
      await _pump(tester, client, submits);

      final sent = _bubble(typed, user: true);
      expect(sent, findsOneWidget, reason: 'drawn as written');
      expect(tester.widget<MessageBubble>(sent).replyQuote, isNull);
      expect(find.byKey(ReplyQuoteView.sentKey), findsNothing);

      tester.widget<MessageBubble>(sent).onEdit!();
      await tester.pump();
      expect(_draft(tester), typed);
      expect(_composerQuote(tester), isNull);

      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(submits.texts, [typed]);
    });

    testWidgets('Regenerate on a stored attachment-only quoted message sends '
        'nothing and keeps an unsent draft, its quote and focus (hmy-e1a)', (
      tester,
    ) async {
      // Sent with a quote and attachments but no words; the attachments are
      // not replayed, and the composer has none to send now.
      final wire = attachReplyQuote('', const ReplyQuote(text: _newerAnswer));
      final client = _HistoryClient([
        ..._rows(),
        {'id': 15, 'role': 'user', 'content': wire, 'timestamp': 5.0},
        {'id': 16, 'role': 'assistant', 'content': 'Seen', 'timestamp': 6.0},
      ]);
      final submits = _Submits();
      await _pump(tester, client, submits);

      await _tapReply(tester, _olderAnswer);
      await tester.showKeyboard(_field);
      await tester.enterText(_field, 'Unsent draft');
      final editable = tester.state<EditableTextState>(_editable);
      final selection = tester.widget<TextField>(_field).controller!.selection;
      expect(editable.widget.focusNode.hasFocus, isTrue);

      await tester.scrollUntilVisible(
        _bubble('Seen'),
        200,
        scrollable: _transcript,
      );
      final retry = tester.widget<MessageBubble>(_bubble('Seen')).onRetry;
      expect(retry, isNotNull);
      await retry!();
      await tester.pumpAndSettle();

      expect(submits.texts, isEmpty, reason: 'no new submission');
      expect(_draft(tester), 'Unsent draft');
      expect(tester.widget<TextField>(_field).controller!.selection, selection);
      expect(editable.widget.focusNode.hasFocus, isTrue);
      expect(_composerQuote(tester)?.text, _olderAnswer);
    });

    testWidgets('narrow screen, large text and an open keyboard: a long quote '
        'is bounded and the field and Send stay reachable', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      final longAnswer = List.filled(
        40,
        'A long reply line that keeps going.',
      ).join('\n');
      final client = _HistoryClient([
        {'id': 1, 'role': 'user', 'content': 'q', 'timestamp': 1.0},
        {'id': 2, 'role': 'assistant', 'content': longAnswer, 'timestamp': 2.0},
      ]);
      final submits = _Submits();
      await _pump(tester, client, submits, textScale: 1.5);
      await tester.enterText(_field, 'Short reply');
      await _tapReply(tester, longAnswer);

      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final quoteText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(ReplyQuoteView.composerKey),
          matching: find.text(longAnswer),
        ),
      );
      expect(quoteText.maxLines, 3);
      final screen = Offset.zero & const Size(320, 640 - 260);
      final send = tester.getRect(find.byTooltip('Send'));
      expect(screen.contains(send.center), isTrue);
      final field = tester.getRect(_field);
      expect(screen.contains(field.center), isTrue);
      // The whole reply still goes with the message.
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(splitReplyQuote(submits.texts.single).quote?.text, longAnswer);
    });

    testWidgets('a different chat never inherits the quote', (tester) async {
      final client = _HistoryClient(_rows());
      final submits = _Submits();
      await _pump(tester, client, submits);
      await _tapReply(tester, _newerAnswer);
      expect(_composerQuote(tester), isNotNull);

      await tester.pumpWidget(
        _chat(
          client,
          submits,
          session: const Session(
            id: 'another-session',
            title: 'Another',
            model: 'fixture-model',
            source: 'api_server',
            messageCount: 4,
            isActive: false,
            preview: '',
            startedAt: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_composerQuote(tester), isNull);
      expect(find.byKey(ReplyQuoteView.composerKey), findsNothing);
    });
  });
}
