import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/attachment_draft.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/attachment_draft_service.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/posted_attachment_store.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/utils/chat_inline_images.dart';
import 'package:hermes_android/core/utils/posted_attachments.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_voice_composer_adapter.dart';

// hmy-nl9e: a legacy `file.attach` turn goes out as caption + `@file:` ref,
// and the gateway stores it expanded with its model-only Attached Context
// block. History replay must show the caption and the sent thumbnail.

const _png =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
const _path = '/Users/fixture/.hermes/attachments/scaled_8880.jpg';
const _caption = 'Is the thread page wrong?';
const _prompt = '$_caption\n\n@file:$_path';
const _stored =
    '$_prompt\n\n--- Attached Context ---\n\n'
    '📎 @file:$_path (image/jpeg, 185.3 KB) — binary file, not inlined as '
    'text. It is available on disk at $_path. Use your tools to work with it.';

PostedAttachmentRecord _record({
  String prompt = _prompt,
  String caption = _caption,
  int at = 1,
  String? path = _path,
}) => PostedAttachmentRecord(
  prompt: prompt,
  caption: caption,
  items: [
    PostedAttachmentItem(
      name: 'scaled_8880.jpg',
      isImage: true,
      gatewayPath: path,
    ),
  ],
  createdAtMs: at,
);

class _Uploads extends AttachmentDraftService {
  @override
  Future<String> readDataUrl(AttachmentDraft draft) async => _png;

  @override
  Future<void> removeCachedFile(AttachmentDraft draft) async {}
}

class _FakeFiles implements RemoteFilesDataSource {
  final List<String> requested = [];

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
    requested.add(path);
    final bytes = base64.decode(_png.split(',').last);
    return RemoteFileDownload(filename: path.split('/').last, bytes: bytes);
  }
}

void main() {
  group('postedPromptMatches', () {
    test('matches the exact prompt and the gateway footers only', () {
      expect(postedPromptMatches(_prompt, _prompt), isTrue);
      expect(postedPromptMatches(_stored, _prompt), isTrue);
      expect(
        postedPromptMatches(
          '$_prompt\n\n--- Context Warnings ---\n- x',
          _prompt,
        ),
        isTrue,
      );
      // Not the same message: extra human text, or a different upload.
      expect(postedPromptMatches('$_prompt and more', _prompt), isFalse);
      expect(postedPromptMatches('$_prompt\n\nmore words', _prompt), isFalse);
      expect(
        postedPromptMatches('$_caption\n\n@file:/etc/passwd.png', _prompt),
        isFalse,
      );
      expect(postedPromptMatches(_caption, _prompt), isFalse);
    });
  });

  group('applyPostedAttachmentRecords', () {
    test(
      'replaces only the recorded turn with caption and its receipt path',
      () {
        final rows = <Map<String, dynamic>>[
          // Human text quoting an @file ref and a footer is left alone.
          {
            'role': 'user',
            'content':
                'look at @file:/tmp/other.png\n\n--- Attached Context ---\n\nx',
          },
          {'role': 'user', 'content': _stored},
          {'role': 'assistant', 'content': _stored},
        ];
        applyPostedAttachmentRecords(rows, [
          _record(),
        ], fileLabel: 'Attached file');

        expect(rows[0]['content'], startsWith('look at @file:/tmp/other.png'));
        expect(rows[2]['content'], _stored);
        final pieces = chatDisplayPieces(rows[1]['content']);
        expect((pieces.first as ChatTextPiece).text, _caption);
        final image = (pieces.last as ChatImagePiece).image;
        expect(image.kind, ChatInlineImageKind.gatewayPath);
        expect(image.gatewayPath, _path);
        expect(messageText(rows[1]), isNot(contains('Attached Context')));
      },
    );

    test('each record claims one row; typed gateway rows are skipped', () {
      final rows = <Map<String, dynamic>>[
        {'role': 'user', 'content': _stored, 'display_kind': 'steer'},
        {'role': 'user', 'content': _stored},
        {'role': 'user', 'content': _stored},
      ];
      applyPostedAttachmentRecords(rows, [
        _record(),
      ], fileLabel: 'Attached file');
      expect(rows[0]['content'], _stored);
      expect(chatContentHasInlineImage(rows[1]['content']), isTrue);
      expect(rows[2]['content'], _stored);
    });

    test('a non-raster or missing receipt path keeps the file label', () {
      final rows = <Map<String, dynamic>>[
        {'role': 'user', 'content': _stored},
      ];
      applyPostedAttachmentRecords(rows, [
        _record(path: null),
      ], fileLabel: 'Attached file');
      expect(chatContentHasInlineImage(rows.single['content']), isFalse);
      expect(
        messageText(rows.single),
        '$_caption\n[Attached file: scaled_8880.jpg]',
      );
    });
  });

  test('a live refresh keeps posted pixels when the gateway expands refs', () {
    final previous = <Map<String, dynamic>>[
      {
        'role': 'user',
        '_posted_prompt': _prompt,
        'content': [
          {'type': 'text', 'text': _caption},
          {
            'type': 'image_url',
            'image_url': {'url': _png},
          },
        ],
      },
    ];
    final incoming = <Map<String, dynamic>>[
      {'role': 'user', 'content': _stored},
    ];
    restorePostedImages(previous, incoming);
    final pieces = chatDisplayPieces(incoming.single['content']);
    expect((pieces.first as ChatTextPiece).text, _caption);
    expect((pieces.last as ChatImagePiece).image.url, _png);
  });

  test('store round-trips records and keeps the newest', () async {
    SharedPreferences.setMockInitialValues({});
    final store = PostedAttachmentStore(await SharedPreferences.getInstance());
    for (var i = 0; i < PostedAttachmentStore.maxPerConnection + 2; i++) {
      await store.add(
        connectionIdentity: 'conn',
        record: _record(prompt: '$_prompt-$i', at: i),
      );
    }
    final read = store.read(connectionIdentity: 'conn');
    expect(read, hasLength(PostedAttachmentStore.maxPerConnection));
    expect(read.first.createdAtMs, 2);
    expect(read.last.items.single.gatewayPath, _path);
    expect(store.read(connectionIdentity: 'other'), isEmpty);
  });

  testWidgets('a sent screenshot replays as a thumbnail after reopen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    var historyRows = <Map<String, dynamic>>[];
    final files = _FakeFiles();
    String? submitted;

    Future<void> pumpChat(
      Key key, {
      List<AttachmentDraft> drafts = const [],
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ChatScreen(
            key: key,
            connection: SavedConnection(
              id: 'posted-replay',
              label: 'Fixture',
              host: 'fixture.invalid',
              port: 8642,
              apiKey: 'fixture',
            ),
            session: Session(
              id: 'posted-session',
              title: 'Chat',
              model: 'fixture',
              source: 'test',
              messageCount: 0,
              isActive: true,
              preview: '',
              startedAt: 1,
            ),
            initialAttachmentDrafts: drafts,
            testAttachmentDraftService: _Uploads(),
            testApiClient: ApiClient(
              baseUrl: 'http://fixture.invalid',
              apiKey: 'fixture',
              httpClient: MockClient((request) async {
                if (request.url.path.endsWith('/messages')) {
                  return http.Response.bytes(
                    utf8.encode(jsonEncode({'data': historyRows})),
                    200,
                    headers: {
                      'content-type': 'application/json; charset=utf-8',
                    },
                  );
                }
                return http.Response('{"data":[]}', 200);
              }),
            ),
            testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
            testMediaFilesClient: (_) => files,
            testRemoteAttachmentUpload:
                ({required draft, required dataUrl}) async =>
                    const AttachmentUploadReceipt(
                      refText: '@file:$_path',
                      gatewayPath: _path,
                    ),
            testRemotePromptSubmit:
                ({
                  required sessionId,
                  required text,
                  required onEvent,
                  required onSent,
                }) async {
                  submitted = text;
                  onSent();
                },
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await pumpChat(
      const ValueKey('first'),
      drafts: [
        AttachmentDraft(
          id: 'shot',
          cachedPath: '/fixture/shot.jpg',
          name: 'scaled_8880.jpg',
          byteLength: 68,
          mediaType: 'image/jpeg',
          kind: AttachmentDraftKind.image,
          sanitized: true,
        ),
      ],
    );
    await tester.enterText(
      find.byKey(const Key('chat-message-composer')),
      _caption,
    );
    await tester.tap(find.byTooltip('Send'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(submitted, _prompt);
    expect(find.byKey(const Key('chat-inline-image')), findsOneWidget);

    // Reopen: history now holds the gateway's expanded row.
    historyRows = [
      {'role': 'user', 'content': _stored},
      {'role': 'assistant', 'content': 'Looking at it.'},
    ];
    await pumpChat(const ValueKey('reopened'));

    expect(
      find.textContaining('Attached Context', findRichText: true),
      findsNothing,
    );
    expect(find.textContaining('@file:', findRichText: true), findsNothing);
    expect(find.textContaining(_caption, findRichText: true), findsOneWidget);
    expect(find.byKey(const Key('media-card-image-$_path')), findsOneWidget);
    // Only the path from this device's own upload receipt was fetched.
    expect(files.requested.toSet(), {_path});
  });
}

String messageText(Map<String, dynamic> row) {
  final content = row['content'];
  if (content is String) return content;
  return [
    for (final part in content as List)
      if (part is Map && part['type'] == 'text') part['text'],
  ].join('\n');
}
