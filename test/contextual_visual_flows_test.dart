import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/artifact_full_view.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:hermes_android/core/widgets/gateway_connection_card.dart';
import 'package:hermes_android/core/widgets/reply_footer.dart';
import 'package:hermes_android/core/widgets/terminal_approval_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/catalog_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/fake_voice_composer_adapter.dart';
import 'support/either_material.dart';

// Chat-level flows of contextual visual replies on FIXTURE revision files
// and a FIXTURE surfaces gateway (owner decision R13). The prompt transport
// is the test seam: no live gateway, Open Design or design_artifact_export
// helper is involved, so none of this counts toward gates G4/G5.
const _root = '/h/.hermes/artifacts/design/proj-1/brief';
String _path(int n) => '$_root/q3-briefing.r$n.html';

List<int> _html(int n) => utf8.encode(
  '<html><head><meta name="hermes-artifact" content="project=proj-1;'
  'artifact=brief;revision=od$n;n=$n;title=Q3 briefing"></head>'
  '<body><h1>Headline $n</h1></body></html>',
);

class _Files implements RemoteFilesDataSource {
  _Files(this.files);
  final Map<String, List<int>> files;

  @override
  Future<RemoteDirectory> defaultDirectory() async =>
      throw UnimplementedError();

  @override
  Future<List<RemoteFileEntry>> listDirectory(String path) async =>
      throw UnimplementedError();

  @override
  Future<RemoteTextPreview> readText(String path) async =>
      throw UnimplementedError();

  @override
  Future<RemoteFileDownload> download(String path) async {
    final bytes = files[path];
    if (bytes == null) throw Exception('offline');
    return RemoteFileDownload(filename: path.split('/').last, bytes: bytes);
  }
}

class _HistoryClient extends http.BaseClient {
  _HistoryClient(this.history);
  final List<Map<String, dynamic>> history;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method == 'GET' && request.url.path.endsWith('/messages')) {
      return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({'data': history}))),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode('{}')),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

class _Prompt {
  final List<String> sent = [];
  StreamCallback? _onEvent;
  Completer<void>? _done;

  Future<void> submit({
    required String sessionId,
    required String text,
    required StreamCallback onEvent,
    required void Function() onSent,
  }) async {
    sent.add(text);
    onSent();
    _onEvent = onEvent;
    _done = Completer<void>();
    await _done!.future;
  }

  void emit(String type, Map<String, dynamic> data) =>
      _onEvent!(StreamEvent(type: type, data: data));

  /// One whole assistant reply, then the turn ends.
  void reply(String text) {
    emit('message.start', {});
    emit('message.delta', {'text': text});
    emit('message.complete', {'rendered': text});
    _done?.complete();
  }
}

Future<_Prompt> _pumpChat(
  WidgetTester tester, {
  required List<Map<String, dynamic>> history,
  Map<String, List<int>> files = const {},
  FakeSurfacesGateway? surfaces,
  FakeVoiceComposerAdapter? voice,
  Locale? locale,
}) async {
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
  final prompt = _Prompt();
  final filesClient = _Files(files);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'visual-flows',
          label: 'Fixture',
          host: 'visual.fixture',
          port: 8642,
          apiKey: 'k',
        ),
        session: Session(
          id: 'visual-flows-session',
          title: 'Visual chat',
          model: 'fixture-model',
          source: 'test',
          messageCount: history.length,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testApiClient: ApiClient(
          baseUrl: 'http://visual.fixture',
          apiKey: 'k',
          httpClient: _HistoryClient(history),
        ),
        testRemotePromptSubmit: prompt.submit,
        testMediaFilesClient: (_) => filesClient,
        testArtifactPreviewBuilder: (bytes) => SizedBox(
          height: 200,
          child: Text(
            RegExp(r'Headline \d').firstMatch(utf8.decode(bytes))?.group(0) ??
                'Plain document',
          ),
        ),
        testVoiceComposerAdapter: voice ?? FakeVoiceComposerAdapter(),
        testSurfacesGateway: surfaces,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return prompt;
}

void _phone(WidgetTester tester) {
  // Folded Fold8 cover screen width, below the 840dp split breakpoint.
  tester.view.physicalSize = const Size(412 * 3, 915 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// The inline poster of the card for [path] (the transcript holds no live
/// view, W1).
Finder _posterOf(String path) => find.byKey(Key('media-card-poster-$path'));

Finder get _footer => find.byKey(const Key('workspace-footer'));
Finder get _footerField => find.descendant(of: _footer, matching: anyTextField);
Finder get _chatField => anyTextField.hitTestable();

Future<void> _sendFromFooter(WidgetTester tester, String text) async {
  await tester.enterText(_footerField, text);
  await tester.tap(
    find.descendant(of: _footer, matching: find.byTooltip('Send')),
  );
  await tester.pump();
}

ScrollController _transcript(WidgetTester tester) =>
    tester.widget<ListView>(find.byType(ListView).first).controller!;

String _filler(String tag) =>
    List.generate(24, (i) => '$tag filler paragraph $i.').join('\n\n');

Map<String, dynamic> _surfaceRow(int id) => {
  'id': id,
  'role': 'tool',
  'tool_call_id': 'call_cmp',
  'tool_name': 'ui_render',
  'content': 'Surface shown.',
  'display_kind': 'ui_surface',
  'display_metadata': {
    'surface_id': 's_compare',
    'name': 'test_surface',
    'renderer': 'a2ui',
    'revision': 1,
    'title': 'Storage plans',
    'status': 'ready',
    'fallback_text': 'Plan B is cheapest.',
  },
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
  });

  group('question vs edit in full view (D5, D11, D14)', () {
    testWidgets('a question gets its full answer above the composer and the '
        'document does not change; an edit then swaps in place', (
      tester,
    ) async {
      _phone(tester);
      final prompt = await _pumpChat(
        tester,
        history: [
          {'role': 'user', 'content': 'make a one-page briefing'},
          {'role': 'assistant', 'content': 'Here it is.\nMEDIA:${_path(1)}'},
        ],
        files: {_path(1): _html(1), _path(2): _html(2)},
      );
      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();

      await _sendFromFooter(tester, 'what does it say about the Q3 budget?');
      // Same payload shape as a change request: the referent only.
      expect(
        prompt.sent.last,
        'what does it say about the Q3 budget?\n\n[viewing artifact]\n'
        'project: proj-1\nartifact: brief\nrevision: 1\nhead: yes',
      );
      expect(find.byKey(const Key('full-view-reply')), findsNothing);
      const answer =
          'The Q3 budget is flat at 1.2M, with travel cut by 10% and '
          'hiring paused until October.';
      prompt.reply(answer);
      await tester.pumpAndSettle();
      // The whole answer, not a teaser; the document is still r1.
      expect(
        find.descendant(
          of: find.byKey(const Key('full-view-reply')),
          matching: find.textContaining(answer),
        ),
        findsOneWidget,
      );
      expect(find.byKey(Key('full-view-document-${_path(1)}')), findsOneWidget);

      await _sendFromFooter(tester, 'soften the headline');
      // The previous answer is gone; nothing until the new reply has text.
      expect(find.byKey(const Key('full-view-reply')), findsNothing);
      prompt.reply('Softened.\nMEDIA:${_path(2)}');
      await tester.pumpAndSettle();
      expect(find.byKey(Key('full-view-document-${_path(2)}')), findsOneWidget);
      expect(find.text('Headline 2'), findsOneWidget);

      // Back: each message and reply once in the transcript, in order.
      await tester.tap(find.byKey(const Key('workspace-close')));
      await tester.pumpAndSettle();
      final scroll = _transcript(tester);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      double offsetOf(Finder finder) {
        // Lay out lazily-built rows by walking down from the top.
        while (finder.evaluate().isEmpty &&
            scroll.position.pixels < scroll.position.maxScrollExtent) {
          scroll.jumpTo(
            (scroll.position.pixels + 200).clamp(
              0,
              scroll.position.maxScrollExtent,
            ),
          );
          tester.binding.scheduleFrame();
          tester.binding.handleBeginFrame(Duration.zero);
          tester.binding.handleDrawFrame();
        }
        expect(finder, findsOneWidget);
        return scroll.position.pixels + tester.getTopLeft(finder).dy;
      }

      final question = offsetOf(
        find.text('what does it say about the Q3 budget?'),
      );
      final answerAt = offsetOf(find.textContaining('The Q3 budget is flat'));
      final edit = offsetOf(find.text('soften the headline'));
      expect(question, lessThan(answerAt));
      expect(answerAt, lessThan(edit));
    });
  });

  group('r1/r2 conflict (D10)', () {
    testWidgets('r1 opened while r2 exists is sent as a non-head referent; '
        'the agent\'s question shows and nothing swaps', (tester) async {
      _phone(tester);
      final prompt = await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'Here it is.\nMEDIA:${_path(1)}'},
          {'role': 'user', 'content': 'make it shorter'},
          {'role': 'assistant', 'content': 'Shorter.\nMEDIA:${_path(2)}'},
        ],
        files: {_path(1): _html(1), _path(2): _html(2)},
      );
      expect(find.text('Superseded'), findsOneWidget);
      _transcript(tester).jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('media-card-maximize')).first);
      await tester.pumpAndSettle();
      expect(find.byKey(Key('full-view-document-${_path(1)}')), findsOneWidget);
      await _sendFromFooter(tester, 'soften the headline');
      expect(prompt.sent.last, endsWith('revision: 1\nhead: no'));
      prompt.reply(
        'Revision 2 is the latest. Apply this to revision 2, or start '
        'again from revision 1?',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('full-view-reply')),
          matching: find.textContaining('Revision 2 is the latest'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(Key('full-view-document-${_path(1)}')), findsOneWidget);
    });

    testWidgets('a revision that arrives while a draft is in progress keeps '
        'the referent revision but sends it as non-head', (tester) async {
      _phone(tester);
      final prompt = await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'Here it is.\nMEDIA:${_path(1)}'},
        ],
        files: {_path(1): _html(1), _path(2): _html(2)},
      );
      // A turn is running (the owner asked for something else).
      await tester.enterText(_chatField, 'also make a shorter one');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(prompt.sent.last, endsWith('revision: 1\nhead: yes'));
      // The owner starts the next draft with r1 on screen...
      await tester.enterText(_chatField, 'soften the headline');
      await tester.pump();
      // ...and r2 lands mid-draft.
      prompt.reply('Shorter.\nMEDIA:${_path(2)}');
      await tester.pumpAndSettle();
      expect(find.text('Superseded'), findsOneWidget);
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(
        prompt.sent.last,
        'soften the headline\n\n[viewing artifact]\nproject: proj-1\n'
        'artifact: brief\nrevision: 1\nhead: no',
      );
      prompt.reply('Revision 2 is the latest. Which one?');
      await tester.pumpAndSettle();
    });
  });

  group('visible subject precedence (D5, R8)', () {
    testWidgets('typing takes the most visible card; dictation started on r2 '
        'keeps r2 after scrolling to r1; a cleared draft re-snapshots', (
      tester,
    ) async {
      _phone(tester);
      final voice = FakeVoiceComposerAdapter();
      final prompt = await _pumpChat(
        tester,
        voice: voice,
        history: [
          {'role': 'assistant', 'content': 'First.\nMEDIA:${_path(1)}'},
          {'role': 'user', 'content': 'shorter'},
          {'role': 'assistant', 'content': _filler('a')},
          {'role': 'assistant', 'content': 'Second.\nMEDIA:${_path(2)}'},
        ],
        files: {_path(1): _html(1), _path(2): _html(2)},
      );
      final scroll = _transcript(tester);
      expect(scroll.position.pixels, scroll.position.maxScrollExtent);

      // At the end r2 is the most visible card.
      await tester.tap(find.bySemanticsLabel('Start voice input'));
      await tester.pump();
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(_posterOf(_path(1)), findsOneWidget);
      voice.emitFinal('soften the headline');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(prompt.sent.last, endsWith('revision: 2\nhead: yes'));
      prompt.reply('Which part?');
      await tester.pumpAndSettle();

      // A new draft typed with r1 on screen takes r1; clearing it and
      // typing again with r2 on screen takes r2.
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.enterText(_chatField, 'x');
      await tester.pump();
      await tester.enterText(_chatField, '');
      await tester.pump();
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.enterText(_chatField, 'and the title');
      await tester.pump();
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(prompt.sent.last, endsWith('revision: 2\nhead: yes'));
      prompt.reply('Done.');
      await tester.pumpAndSettle();
    });

    testWidgets('an inline comparison shows its content with no tap; '
        'expanded over a briefing it is the referent, the briefing is not '
        'attached, the reply shows above the composer and Back returns', (
      tester,
    ) async {
      _phone(tester);
      surfacesEnabled.value = true;
      addTearDown(() => surfacesEnabled.value = false);
      final gateway = FakeSurfacesGateway()
        ..surfaces['s_compare'] = optionCompareSurface();
      final prompt = await _pumpChat(
        tester,
        surfaces: gateway,
        history: [
          {'id': 1, 'role': 'user', 'content': 'compare storage plans'},
          {
            'id': 2,
            'role': 'assistant',
            'content': 'Comparing.',
            'tool_calls': [
              {
                'id': 'call_cmp',
                'type': 'function',
                'function': {'name': 'ui_render', 'arguments': '{}'},
              },
            ],
          },
          _surfaceRow(3),
          {
            'id': 4,
            'role': 'assistant',
            'content': 'And the briefing.\nMEDIA:${_path(1)}',
          },
        ],
        files: {_path(1): _html(1)},
      );
      // D12: the comparison's values are in the transcript with no tap.
      final scroll = _transcript(tester);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('Plan A'), findsWidgets);
      expect(find.text('40 GBP / month'), findsWidgets);

      // The briefing is the most visible card at the end, but the
      // expanded comparison covers it and wins.
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(_posterOf(_path(1)).hitTestable(), findsOneWidget);
      final opened = scroll.position.pixels;
      // Expand without scrolling, so the briefing stays the most visible
      // card underneath the expanded view.
      final expand = find.byKey(
        const Key('surface-card-expand'),
        skipOffstage: false,
      );
      (tester.widget(expand) as dynamic).onPressed!();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      expect(find.byKey(const ValueKey('a2ui-workspace:s_compare')), findsOne);
      expect(
        find.descendant(
          of: find.byKey(const Key('workspace-fullscreen')),
          matching: find.text('40 GBP / month'),
        ),
        findsWidgets,
      );
      await _sendFromFooter(tester, 'which option is cheapest?');
      expect(
        prompt.sent.last,
        'which option is cheapest?\n\n[viewing surface]\nsurface: s_compare\n'
        'revision: 1',
      );
      expect(prompt.sent.last, isNot(contains('[viewing artifact]')));
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      expect(find.byKey(const Key('full-view-reply')), findsNothing);
      prompt.reply('Plan A is cheapest at 40 GBP a month.');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('full-view-reply')),
          matching: find.textContaining('Plan A is cheapest'),
        ),
        findsOneWidget,
      );

      // System Back closes the expanded view and the transcript is where
      // it was when the view opened.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      // It opened at the end of the chat, and the end is where it returns:
      // the exchange sent from full view is the newest thing in it.
      expect(opened, greaterThan(0));
      expect(scroll.position.pixels, scroll.position.maxScrollExtent);
      expect(find.text('which option is cheapest?'), findsOneWidget);
    });
  });

  group('Back restores the chat (D11, R10)', () {
    testWidgets('system Back from mid-transcript: same scroll position, '
        'draft and selection kept, composer keeps focus', (tester) async {
      _phone(tester);
      await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'First.\nMEDIA:${_path(1)}'},
          {'role': 'user', 'content': 'thanks'},
          {'role': 'assistant', 'content': _filler('b')},
        ],
        files: {_path(1): _html(1)},
      );
      final scroll = _transcript(tester);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      final before = scroll.position.pixels;
      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();

      await tester.enterText(_footerField, 'half a thought');
      final controller = (tester.widget(_footerField) as dynamic).controller!;
      controller.selection = const TextSelection(
        baseOffset: 5,
        extentOffset: 6,
      );
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      expect(scroll.position.pixels, closeTo(before, 0.01));
      final field = (tester.widget(_chatField) as dynamic);
      expect(field.controller!.text, 'half a thought');
      expect(
        field.controller!.selection,
        const TextSelection(baseOffset: 5, extentOffset: 6),
      );
      expect(field.focusNode?.hasFocus ?? false, isTrue);
    });

    testWidgets('dictation started in full view keeps listening and its '
        'referent across Back', (tester) async {
      _phone(tester);
      final voice = FakeVoiceComposerAdapter();
      final prompt = await _pumpChat(
        tester,
        voice: voice,
        history: [
          {'role': 'assistant', 'content': 'First.\nMEDIA:${_path(1)}'},
        ],
        files: {_path(1): _html(1)},
      );
      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: _footer,
          matching: find.bySemanticsLabel('Start voice input'),
        ),
      );
      await tester.pump();
      voice.emitPartial('soften');
      await tester.pump();
      expect(
        (tester.widget(_footerField) as dynamic).controller!.text,
        'soften',
      );

      await tester.tap(find.byKey(const Key('workspace-close')));
      await tester.pumpAndSettle();
      voice.emitFinal('soften the headline');
      await tester.pump();
      expect(
        (tester.widget(_chatField) as dynamic).controller!.text,
        'soften the headline',
      );
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(prompt.sent.last, endsWith('revision: 1\nhead: yes'));
      prompt.reply('Softened.');
      await tester.pumpAndSettle();
    });
  });

  group('revision history (D6)', () {
    testWidgets('choosing a sibling in the actions sheet scrolls to its card', (
      tester,
    ) async {
      _phone(tester);
      await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'First.\nMEDIA:${_path(1)}'},
          {'role': 'user', 'content': 'shorter'},
          {'role': 'assistant', 'content': _filler('c')},
          {'role': 'assistant', 'content': 'Second.\nMEDIA:${_path(2)}'},
        ],
        files: {_path(1): _html(1), _path(2): _html(2)},
      );
      final scroll = _transcript(tester);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(_posterOf(_path(2)), findsNothing);
      await tester.longPress(_posterOf(_path(1)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-menu-revision-2')), findsOne);
      await tester.tap(find.byKey(const Key('media-card-menu-revision-2')));
      await tester.pumpAndSettle();
      // Scrolled to the r2 card; no full view was opened for it.
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      expect(_posterOf(_path(2)).hitTestable(), findsOneWidget);
    });

    testWidgets('offline with r1 never downloaded: label, superseded state '
        'and siblings hold, and the sheet reaches r1\'s card', (tester) async {
      _phone(tester);
      await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'First.\nMEDIA:${_path(1)}'},
          {'role': 'assistant', 'content': 'Second.\nMEDIA:${_path(2)}'},
        ],
        // r1 was never downloaded and the phone is offline for it.
        files: {_path(2): _html(2)},
      );
      expect(find.text('Superseded'), findsOneWidget);
      expect(find.text('Revision 1'), findsOneWidget);
      await tester.longPress(_posterOf(_path(2)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('media-card-menu-revision-1')));
      await tester.pumpAndSettle();
      // Its card is built, so the sheet scrolls to it rather than opening.
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
    });

    testWidgets('an unfetchable revision in full view shows the unavailable '
        'state with its own revision number, never other content', (
      tester,
    ) async {
      final shown = ValueNotifier(MediaTagRef(path: _path(1)));
      addTearDown(shown.dispose);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ArtifactFullViewBody(
              shown: shown,
              filesClient: () => _Files({_path(2): _html(2)}),
              previewBuilder: (bytes) => Text(utf8.decode(bytes)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('full-view-document-error')), findsOne);
      expect(find.text('Could not preview file'), findsOneWidget);
      expect(find.text('Revision 1'), findsOneWidget);
      expect(find.textContaining('offline'), findsNothing);
      expect(find.textContaining('Headline'), findsNothing);
      // The swap target loads normally.
      shown.value = MediaTagRef(path: _path(2));
      await tester.pumpAndSettle();
      expect(find.textContaining('Headline 2'), findsOneWidget);
    });
  });

  group('localization', () {
    testWidgets('revision label and superseded state follow the locale', (
      tester,
    ) async {
      _phone(tester);
      await _pumpChat(
        tester,
        locale: const Locale('de'),
        history: [
          {'role': 'assistant', 'content': 'Eins.\nMEDIA:${_path(1)}'},
          {'role': 'assistant', 'content': 'Zwei.\nMEDIA:${_path(2)}'},
        ],
        files: {_path(1): _html(1), _path(2): _html(2)},
      );
      expect(find.text('Überholt'), findsOneWidget);
      expect(find.text('Superseded'), findsNothing);
      expect(find.text('Revision 2'), findsOneWidget);
    });
  });

  group('older gateway fallback', () {
    testWidgets('an ordinary HTML file (no artifact identity) adds no '
        'referent, in the transcript or in full view', (tester) async {
      _phone(tester);
      const plain = '/h/.hermes/cache/report.html';
      final prompt = await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'Report.\nMEDIA:$plain'},
        ],
        files: {plain: utf8.encode('<html><body>Plain</body></html>')},
      );
      expect(find.text('Revision 1'), findsNothing);
      await tester.enterText(_chatField, 'thanks');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(prompt.sent.last, 'thanks');
      prompt.reply('Any time.');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      await _sendFromFooter(tester, 'what is in it?');
      expect(prompt.sent.last, 'what is in it?');
      prompt.reply('Numbers.');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
    });

    testWidgets('a gateway without ui.surfaces: no surface card, no '
        'surface referent', (tester) async {
      _phone(tester);
      surfacesEnabled.value = true;
      addTearDown(() => surfacesEnabled.value = false);
      final prompt = await _pumpChat(
        tester,
        surfaces: FakeSurfacesGateway(supported: false)
          ..surfaces['s_compare'] = optionCompareSurface(),
        history: [
          {'id': 1, 'role': 'user', 'content': 'compare storage plans'},
          {
            'id': 2,
            'role': 'assistant',
            'content': 'Comparing.',
            'tool_calls': [
              {
                'id': 'call_cmp',
                'type': 'function',
                'function': {'name': 'ui_render', 'arguments': '{}'},
              },
            ],
          },
          _surfaceRow(3),
          {'id': 4, 'role': 'assistant', 'content': 'Plan B is cheapest.'},
        ],
      );
      expect(find.byKey(const Key('surface-card-expand')), findsNothing);
      await tester.enterText(_chatField, 'which is cheapest?');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(prompt.sent.last, 'which is cheapest?');
      prompt.reply('B.');
      await tester.pumpAndSettle();
    });
  });

  group('integration findings (acceptance §4)', () {
    testWidgets('full view adds no buttons beyond close and the composer; '
        'Download and Share are in the actions sheet from the title and are '
        'screen reader actions there (§4.2)', (tester) async {
      _phone(tester);
      final semantics = tester.ensureSemantics();
      await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'Here.\nMEDIA:${_path(1)}'},
        ],
        files: {_path(1): _html(1)},
      );
      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      final bar = find.descendant(
        of: find.byKey(const Key('workspace-fullscreen')),
        matching: find.byType(AppBar),
      );
      expect(
        find.descendant(of: bar, matching: anyIconButton),
        findsOneWidget,
        reason: 'only the existing close',
      );
      expect(
        find.byKey(const Key('media-card-fullscreen-download')),
        findsNothing,
      );
      expect(find.byKey(const Key('media-card-open-external')), findsNothing);

      final title = find.byKey(const Key('workspace-title'));
      final data = tester.getSemantics(title).getSemanticsData();
      expect(data.customSemanticsActionIds, hasLength(2));

      await tester.longPress(title);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-menu-download')), findsOneWidget);
      expect(find.byKey(const Key('media-card-menu-share')), findsOneWidget);
      expect(
        find.byKey(const Key('media-card-menu-open-full-view')),
        findsNothing,
      );
      expect(find.text('q3-briefing.r1.html'), findsOneWidget);
      // Dismissing the sheet leaves full view and its composer as they were.
      await tester.tapAt(const Offset(200, 40));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      expect(_footerField, findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a versioned card offers Open in full view in its actions '
        'sheet and as a screen reader action; an ordinary report does not '
        '(§4.1)', (tester) async {
      _phone(tester);
      final semantics = tester.ensureSemantics();
      const plain = '/h/.hermes/cache/report.html';
      final prompt = await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'Report.\nMEDIA:$plain'},
          {'role': 'assistant', 'content': 'Brief.\nMEDIA:${_path(1)}'},
        ],
        files: {
          plain: utf8.encode('<html><body>Plain</body></html>'),
          _path(1): _html(1),
        },
      );
      await tester.longPress(_posterOf(plain));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('media-card-menu-open-full-view')),
        findsNothing,
      );
      await tester.tapAt(const Offset(200, 40));
      await tester.pumpAndSettle();

      final card = find.bySemanticsLabel(RegExp(r'revision 1'));
      final labels = <String>[];
      final data = tester.getSemantics(card).getSemanticsData();
      for (final id in data.customSemanticsActionIds ?? const <int>[]) {
        labels.add(CustomSemanticsAction.getAction(id)!.label ?? '');
      }
      expect(
        labels,
        containsAll(['Download file', 'Share', 'Open in full view']),
      );

      await tester.longPress(_posterOf(_path(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('media-card-menu-open-full-view')));
      await tester.pumpAndSettle();
      // The chat's full view, with its composer: a send carries the
      // referent and keeps it open.
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      await _sendFromFooter(tester, 'thanks');
      expect(prompt.sent.last, endsWith('revision: 1\nhead: yes'));
      prompt.reply('Any time.');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('closing full view with the composer unfocused returns '
        'accessibility focus to the card that opened it', (tester) async {
      _phone(tester);
      final semantics = tester.ensureSemantics();
      final events = <Map<Object?, Object?>>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
            message,
          ) async {
            if (message is Map) events.add(message);
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'Here.\nMEDIA:${_path(1)}'},
        ],
        files: {_path(1): _html(1)},
      );
      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      events.clear();
      await tester.tap(find.byKey(const Key('workspace-close')));
      await tester.pumpAndSettle();
      final focus = events.where((e) => e['type'] == 'focus').toList();
      expect(focus, hasLength(1));
      final cardNode = tester.getSemantics(
        find.bySemanticsLabel(RegExp(r'revision 1')),
      );
      // The event is sent from the card's own node or its nearest ancestor
      // node, never from somewhere else in the chat.
      final ids = <int>{};
      SemanticsNode? node = cardNode;
      while (node != null) {
        ids.add(node.id);
        node = node.parent;
      }
      void collect(SemanticsNode n) {
        ids.add(n.id);
        n.visitChildren((c) {
          collect(c);
          return true;
        });
      }

      collect(cardNode);
      expect(ids, contains(focus.single['nodeId']));
      expect(
        (tester.widget(_chatField) as dynamic).focusNode?.hasFocus,
        isFalse,
      );
      semantics.dispose();
    });

    testWidgets('folded composer in full view: idle it folds, a tap unfolds '
        'it, and a quote chosen before opening goes out ahead of the words '
        'with the referent last', (tester) async {
      _phone(tester);
      final prompt = await _pumpChat(
        tester,
        history: [
          {'role': 'user', 'content': 'make a one-page briefing'},
          {'role': 'assistant', 'content': 'Here.\nMEDIA:${_path(1)}'},
          {'role': 'user', 'content': 'what is the budget?'},
          {'role': 'assistant', 'content': 'Budget is flat.'},
        ],
        files: {_path(1): _html(1)},
      );
      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: _footer,
          matching: find.byKey(const Key('composer-folded-preview')),
        ),
        findsOneWidget,
      );
      await tester.tap(_footerField);
      await tester.pump();
      await tester.pump();
      expect(
        find.descendant(
          of: _footer,
          matching: find.byKey(const Key('composer-folded-preview')),
        ),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('workspace-close')));
      await tester.pumpAndSettle();

      // Quote a reply, then open full view: the quote stays with the draft.
      final reply = find.descendant(
        of: find.byWidgetPredicate(
          (w) =>
              w is MessageBubble && !w.isUser && w.content == 'Budget is flat.',
        ),
        matching: find.byKey(ReplyFooter.replyKey),
      );
      await tester.ensureVisible(reply);
      await tester.pumpAndSettle();
      await tester.tap(reply);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: _footer, matching: find.text('Budget is flat.')),
        findsOneWidget,
      );
      await _sendFromFooter(tester, 'cut this line');
      final sent = prompt.sent.last;
      expect(sent, contains('Budget is flat.'));
      expect(
        sent.indexOf('Budget is flat.'),
        lessThan(sent.indexOf('cut this line')),
      );
      expect(
        sent,
        endsWith(
          'cut this line\n\n[viewing artifact]\n'
          'project: proj-1\nartifact: brief\nrevision: 1\nhead: yes',
        ),
      );
      prompt.reply('Cut.');
      await tester.pumpAndSettle();
    });

    testWidgets('an approval raised by a full-view send is never hidden '
        'behind full view: the chat returns with its card, the draft kept', (
      tester,
    ) async {
      _phone(tester);
      final prompt = await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'Here.\nMEDIA:${_path(1)}'},
        ],
        files: {_path(1): _html(1)},
      );
      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      await _sendFromFooter(tester, 'export it as a PDF');
      await tester.enterText(_footerField, 'next idea');
      await tester.pump();
      prompt.emit('approval.request', {
        'request_id': 'g-1',
        'command': 'pandoc brief.html -o brief.pdf',
        'description': 'Converts the briefing to PDF.',
        'choices': ['once', 'deny'],
      });
      // The turn is still running (busy marks animate): pump frames.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      expect(find.text('Converts the briefing to PDF.'), findsOneWidget);
      expect(find.byType(TerminalApprovalCard), findsOneWidget);
      expect(
        (tester.widget(_chatField) as dynamic).controller!.text,
        'next idea',
      );
      prompt.reply('Waiting for approval.');
      await tester.pumpAndSettle();
    });

    testWidgets('a connection request raised while full view covers the '
        'chat is never hidden: the chat returns with its card, draft kept', (
      tester,
    ) async {
      _phone(tester);
      final prompt = await _pumpChat(
        tester,
        history: [
          {'role': 'assistant', 'content': 'Here.\nMEDIA:${_path(1)}'},
        ],
        files: {_path(1): _html(1)},
      );
      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      await _sendFromFooter(tester, 'connect open design');
      await tester.enterText(_footerField, 'next idea');
      await tester.pump();
      prompt.emit('connection.request', {
        'session_id': 'runtime-1',
        'op_id': 'op-1',
        'seq': 0,
        'deadline_at': 2000000000.0,
        'timeout_seconds': 600.0,
        'targets': [
          {
            'name': 'open-design',
            'kind': 'mcp',
            'action': 'install',
            'state': 'pending',
            'resolved': false,
            'launch': {'kind': 'stdio', 'target': '/opt/homebrew/bin/docker'},
          },
        ],
      });
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      expect(find.byType(GatewayConnectionCard), findsOneWidget);
      expect(
        (tester.widget(_chatField) as dynamic).controller!.text,
        'next idea',
      );
      prompt.reply('Waiting for the connection.');
      await tester.pumpAndSettle();
    });
  });

  // Moved from contextual-visual-replies (cvr 4.5, 5.4) into
  // surface-guardrails-and-baseline tasks 4.1 and 4.2.
  group(
    'inline and expanded native surfaces (surface-guardrails 4.1, 4.2)',
    () {
      List<Map<String, dynamic>> comparisonHistory() => [
        {'id': 1, 'role': 'user', 'content': 'compare storage plans'},
        {
          'id': 2,
          'role': 'assistant',
          'content': 'Comparing.',
          'tool_calls': [
            {
              'id': 'call_cmp',
              'type': 'function',
              'function': {'name': 'ui_render', 'arguments': '{}'},
            },
          ],
        },
        _surfaceRow(3),
      ];

      Finder inSurfaceCard(Finder matching) => find.descendant(
        of: find.byKey(const ValueKey<String>('surface-card-s_compare')),
        matching: matching,
      );

      List<String> tooltipsUnder(Finder root) => find
          .descendant(of: root, matching: find.byType(Tooltip))
          .evaluate()
          .map((e) => (e.widget as Tooltip).message ?? '')
          .toList();

      testWidgets('4.1: a comparison surface and the head revision card show '
          'their content in the transcript with no tap (cvr D12)', (
        tester,
      ) async {
        _phone(tester);
        surfacesEnabled.value = true;
        addTearDown(() => surfacesEnabled.value = false);
        final gateway = FakeSurfacesGateway()
          ..surfaces['s_compare'] = optionCompareSurface();
        await _pumpChat(
          tester,
          surfaces: gateway,
          history: [
            ...comparisonHistory(),
            {
              'id': 4,
              'role': 'assistant',
              'content': 'The first briefing.\nMEDIA:${_path(1)}',
            },
            {
              'id': 5,
              'role': 'assistant',
              'content': 'The revised briefing.\nMEDIA:${_path(2)}',
            },
          ],
          files: {_path(1): _html(1), _path(2): _html(2)},
        );
        // Nothing is tapped in this test: only the transcript is scrolled.
        expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
        final scroll = _transcript(tester);
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
        // The comparison's rows and values are drawn inside its card.
        expect(
          inSurfaceCard(find.text('Plan A')).hitTestable(),
          findsOneWidget,
        );
        expect(
          inSurfaceCard(find.text('40 GBP / month')).hitTestable(),
          findsOneWidget,
        );
        expect(inSurfaceCard(find.text('Plan B')), findsOneWidget);
        expect(inSurfaceCard(find.text('28 GBP / month')), findsOneWidget);

        // The head revision (r2) shows its content in its card with no tap.
        // Since transcript-placement 6.1 (hmy-b9hc.2.5) that content is its
        // static poster, not a live page (rule W1), as task 4.1 anticipates.
        scroll.jumpTo(scroll.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(find.text('Revision 2'), findsOneWidget);
        final drawnPoster = find.byWidgetPredicate((w) {
          final key = w.key;
          return key is ValueKey<String> &&
              key.value.startsWith('media-card-poster-') &&
              !key.value.startsWith('media-card-poster-pending-');
        });
        expect(drawnPoster.hitTestable(), findsWidgets);
        expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      });

      testWidgets('4.2: an expanded comparison shows its content and the chat '
          'composer; a question keeps it open with the comparison as referent '
          'and the answer above the composer; close returns to the transcript '
          '(cvr D11, D13)', (tester) async {
        _phone(tester);
        surfacesEnabled.value = true;
        addTearDown(() => surfacesEnabled.value = false);
        final gateway = FakeSurfacesGateway()
          ..surfaces['s_compare'] = optionCompareSurface();
        final prompt = await _pumpChat(
          tester,
          surfaces: gateway,
          history: comparisonHistory(),
        );
        final chatControls = tooltipsUnder(
          find.byKey(const Key('chat-composer-overlay')),
        );
        expect(chatControls, contains('Send'));

        final expand = inSurfaceCard(
          find.byKey(const Key('surface-card-expand')),
        );
        await tester.ensureVisible(expand);
        await tester.pumpAndSettle();
        await tester.tap(expand);
        await tester.pumpAndSettle();

        // The same surface, expanded: its content with no further tap.
        final view = find.byKey(const Key('workspace-fullscreen'));
        expect(view, findsOneWidget);
        expect(
          find.byKey(const ValueKey('a2ui-workspace:s_compare')),
          findsOne,
        );
        for (final value in ['Plan A', '40 GBP / month', '28 GBP / month']) {
          expect(
            find.descendant(of: view, matching: find.text(value)).hitTestable(),
            findsWidgets,
            reason: value,
          );
        }
        // The chat's own composer, with exactly its controls.
        expect(_footerField, findsOneWidget);
        expect(tooltipsUnder(_footer), chatControls);

        await _sendFromFooter(tester, 'which option is cheapest?');
        expect(
          prompt.sent.last,
          'which option is cheapest?\n\n[viewing surface]\nsurface: s_compare\n'
          'revision: 1',
        );
        expect(view, findsOneWidget);
        expect(find.byKey(const Key('full-view-reply')), findsNothing);
        prompt.reply('Plan B is cheapest at 28 GBP a month.');
        await tester.pumpAndSettle();
        expect(view, findsOneWidget);
        final reply = find.descendant(
          of: find.byKey(const Key('full-view-reply')),
          matching: find.textContaining('Plan B is cheapest'),
        );
        expect(reply, findsOneWidget);
        expect(
          tester.getRect(find.byKey(const Key('full-view-reply'))).bottom,
          lessThanOrEqualTo(tester.getRect(_footerField).top),
        );
        // Accessibility floors (4.3): every control in the expanded view,
        // its close and the composer, is at least 48dp and labelled.
        final semantics = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();

        // The existing close returns to the transcript, where the question
        // and its answer appear once each, in order, below the comparison.
        await tester.tap(find.byKey(const Key('workspace-close')));
        await tester.pumpAndSettle();
        expect(view, findsNothing);
        expect(_chatField, findsOneWidget);
        final question = find.text('which option is cheapest?');
        final answer = find.textContaining('Plan B is cheapest');
        expect(question, findsOneWidget);
        expect(answer, findsOneWidget);
        expect(
          tester.getTopLeft(question).dy,
          lessThan(tester.getTopLeft(answer).dy),
        );
        expect(
          find.byKey(
            const ValueKey<String>('surface-card-s_compare'),
            skipOffstage: false,
          ),
          findsOneWidget,
        );
      });
    },
  );
}
