import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_voice_composer_adapter.dart';

// Chat-level flows of contextual visual replies on FIXTURE revision files
// (owner decision R13). The prompt transport is the test seam; no gateway,
// Open Design or design_artifact_export helper is involved, so these do
// not count toward gates G4/G5.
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
      Stream.value(utf8.encode(jsonEncode({'error': 'unexpected'}))),
      404,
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

  void finish() => _done?.complete();
}

Future<_Prompt> _pumpChat(
  WidgetTester tester, {
  required List<Map<String, dynamic>> history,
  required Map<String, List<int>> files,
}) async {
  final prompt = _Prompt();
  final filesClient = _Files(files);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'visual-fixture',
          label: 'Fixture',
          host: 'visual.fixture',
          port: 8642,
          apiKey: 'synthetic-key',
        ),
        session: Session(
          id: 'visual-session',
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
          apiKey: 'synthetic-key',
          httpClient: _HistoryClient(history),
        ),
        testRemotePromptSubmit: prompt.submit,
        testMediaFilesClient: (_) => filesClient,
        testArtifactPreviewBuilder: (bytes) => SizedBox(
          height: 200,
          child: Text(
            RegExp(r'Headline \d').firstMatch(utf8.decode(bytes))!.group(0)!,
          ),
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return prompt;
}

Finder _composerField() => find.byType(TextField).hitTestable();

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
  });

  void phoneSize(WidgetTester tester) {
    // Folded Fold8 cover screen width, below the 840dp split breakpoint.
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('a message typed while a revision is on screen carries it as '
      'its referent; the bubble shows only the words (D5)', (tester) async {
    phoneSize(tester);
    final prompt = await _pumpChat(
      tester,
      history: [
        {'role': 'user', 'content': 'make a one-page briefing'},
        {'role': 'assistant', 'content': 'Here it is.\nMEDIA:${_path(1)}'},
      ],
      files: {_path(1): _html(1)},
    );
    expect(find.text('Revision 1'), findsOneWidget);
    await tester.enterText(_composerField(), 'soften the headline');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    expect(
      prompt.sent.single,
      'soften the headline\n\n[viewing artifact]\nproject: proj-1\n'
      'artifact: brief\nrevision: 1\nhead: yes',
    );
    expect(find.text('soften the headline'), findsOneWidget);
    expect(find.textContaining('[viewing artifact]'), findsNothing);
    prompt.finish();
    await tester.pumpAndSettle();
  });

  testWidgets('full view keeps the composer; send keeps it open; the reply '
      'appears above it once available; r2 swaps in place; Back keeps the '
      'chat (D11, D14, R4, R10, R11)', (tester) async {
    phoneSize(tester);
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
    expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
    expect(find.byKey(Key('full-view-document-${_path(1)}')), findsOneWidget);
    // The chat's own composer, under the document.
    final footer = find.byKey(const Key('workspace-footer'));
    expect(footer, findsOneWidget);
    expect(
      find.descendant(of: footer, matching: find.byType(TextField)),
      findsOneWidget,
    );

    await tester.enterText(
      find.descendant(of: footer, matching: find.byType(TextField)),
      'soften the headline',
    );
    await tester.tap(
      find.descendant(of: footer, matching: find.byTooltip('Send')),
    );
    await tester.pump();
    expect(prompt.sent.single, contains('revision: 1\nhead: yes'));
    // Still open, and nothing above the composer before reply text.
    expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
    await tester.pump();
    expect(find.byKey(const Key('full-view-reply')), findsNothing);

    prompt.emit('message.start', {});
    prompt.emit('message.delta', {
      'text': 'I softened the headline.\nMEDIA:${_path(2)}',
    });
    prompt.emit('message.complete', {
      'rendered': 'I softened the headline.\nMEDIA:${_path(2)}',
    });
    prompt.finish();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('full-view-reply')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('full-view-reply')),
        matching: find.textContaining('I softened the headline.'),
      ),
      findsOneWidget,
    );
    // In-place swap to r2.
    expect(find.byKey(Key('full-view-document-${_path(2)}')), findsOneWidget);
    expect(find.text('Headline 2'), findsOneWidget);

    // A draft typed in full view survives Back.
    await tester.enterText(
      find.descendant(of: footer, matching: find.byType(TextField)),
      'half a thought',
    );
    await tester.tap(find.byKey(const Key('workspace-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
    final field = tester.widget<TextField>(_composerField());
    expect(field.controller!.text, 'half a thought');

    // Transcript: message once, reply once, r1 superseded, r2 head.
    expect(find.text('soften the headline'), findsOneWidget);
    expect(find.text('Superseded'), findsOneWidget);
    expect(find.text('Revision 2'), findsOneWidget);
  });

  testWidgets('thanks from full view: reply shown, document unchanged', (
    tester,
  ) async {
    phoneSize(tester);
    final prompt = await _pumpChat(
      tester,
      history: [
        {'role': 'assistant', 'content': 'Here it is.\nMEDIA:${_path(1)}'},
      ],
      files: {_path(1): _html(1)},
    );
    await tester.tap(find.byKey(const Key('media-card-maximize')));
    await tester.pumpAndSettle();
    final footer = find.byKey(const Key('workspace-footer'));
    await tester.enterText(
      find.descendant(of: footer, matching: find.byType(TextField)),
      'thanks',
    );
    await tester.tap(
      find.descendant(of: footer, matching: find.byTooltip('Send')),
    );
    await tester.pump();
    // Same payload shape as from the transcript: referent only.
    expect(prompt.sent.single, startsWith('thanks\n\n[viewing artifact]'));
    prompt.emit('message.start', {});
    prompt.emit('message.delta', {'text': 'You are welcome.'});
    prompt.emit('message.complete', {'rendered': 'You are welcome.'});
    prompt.finish();
    await tester.pumpAndSettle();
    expect(find.byKey(Key('full-view-document-${_path(1)}')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('full-view-reply')),
        matching: find.textContaining('You are welcome.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the composer in full view has the chat composer controls '
      'and nothing more (no new chrome)', (tester) async {
    phoneSize(tester);
    await _pumpChat(
      tester,
      history: [
        {'role': 'assistant', 'content': 'Here it is.\nMEDIA:${_path(1)}'},
      ],
      files: {_path(1): _html(1)},
    );
    final chatTooltips = find
        .descendant(
          of: find.byKey(const Key('chat-composer-overlay')),
          matching: find.byType(Tooltip),
        )
        .evaluate()
        .map((e) => (e.widget as Tooltip).message)
        .toList();
    await tester.tap(find.byKey(const Key('media-card-maximize')));
    await tester.pumpAndSettle();
    final footerTooltips = find
        .descendant(
          of: find.byKey(const Key('workspace-footer')),
          matching: find.byType(Tooltip),
        )
        .evaluate()
        .map((e) => (e.widget as Tooltip).message)
        .toList();
    expect(footerTooltips, chatTooltips);
  });
}
