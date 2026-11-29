import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/widgets/chat_inline_image.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

const _png =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakeFiles implements RemoteFilesDataSource {
  _FakeFiles(this.files);

  final Map<String, List<int>> files;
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
    final bytes = files[path];
    if (bytes == null) throw Exception('no such file: $path');
    return RemoteFileDownload(filename: path.split('/').last, bytes: bytes);
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required bool isUser,
  required String content,
  required Map<String, dynamic> metadata,
  RemoteFilesDataSource Function()? filesClient,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SizedBox(
          width: 320,
          child: MessageBubble(
            content: content,
            isUser: isUser,
            metadata: metadata,
            mediaFilesClient: filesClient,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('user data-url image part renders pixels, not [Image]', (
    tester,
  ) async {
    await _pump(
      tester,
      isUser: true,
      content: 'caption\n\n[Image]',
      metadata: {
        'role': 'user',
        'content': [
          {'type': 'text', 'text': 'caption'},
          {
            'type': 'image_url',
            'image_url': {'url': _png},
          },
        ],
      },
    );

    expect(find.textContaining('caption'), findsOneWidget);
    expect(find.text('[Image]'), findsNothing);
    expect(find.byKey(const Key('chat-inline-image-fallback')), findsNothing);
    final images = tester
        .widgetList<Image>(find.byType(Image))
        .where(
          (image) => image.image is MemoryImage || image.image is ResizeImage,
        )
        .toList();
    expect(images, hasLength(1));
    expect(
      tester
          .widgetList<Image>(find.byType(Image))
          .any((image) => image.image is NetworkImage),
      isFalse,
    );
  });

  testWidgets('assistant data-url image part renders pixels', (tester) async {
    await _pump(
      tester,
      isUser: false,
      content: '[Image]',
      metadata: {
        'role': 'assistant',
        'content': [
          {
            'type': 'image_url',
            'image_url': {'url': _png},
          },
        ],
      },
    );

    expect(find.text('[Image]'), findsNothing);
    expect(find.byType(ChatInlineImageView), findsOneWidget);
    expect(
      tester
          .widgetList<Image>(find.byType(Image))
          .where(
            (image) => image.image is MemoryImage || image.image is ResizeImage,
          ),
      hasLength(1),
    );
  });

  testWidgets('https image part keeps a text fallback and does not fetch', (
    tester,
  ) async {
    await _pump(
      tester,
      isUser: true,
      content: 'caption\n\n[Image]',
      metadata: {
        'role': 'user',
        'content': [
          {'type': 'text', 'text': 'caption'},
          {
            'type': 'image_url',
            'image_url': {'url': 'https://example.invalid/image.png'},
          },
        ],
      },
    );

    expect(find.text('[Image]'), findsOneWidget);
    expect(find.byKey(const Key('chat-inline-image-fallback')), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(MediaArtifactCard), findsNothing);
  });

  testWidgets(
    'user gateway path reuses MediaArtifactCard, not a markdown link',
    (tester) async {
      final files = _FakeFiles({'/out/chart.png': _pngBytes});
      await _pump(
        tester,
        isUser: true,
        content: '[Image]',
        filesClient: () => files,
        metadata: {
          'role': 'user',
          'content': [
            {
              'type': 'image_url',
              'image_url': {'url': 'file:///out/chart.png'},
            },
          ],
        },
      );
      await tester.pumpAndSettle();

      expect(find.text('[Image]'), findsNothing);
      expect(find.byType(MediaArtifactCard), findsOneWidget);
      expect(
        find.byKey(const Key('media-card-/out/chart.png')),
        findsOneWidget,
      );
      expect(files.requested, ['/out/chart.png']);
      // The downloaded image renders chromeless: the pixels, no filename row.
      expect(
        find.byKey(const Key('media-card-image-/out/chart.png')),
        findsOneWidget,
      );
      expect(find.textContaining('chart.png'), findsNothing);
    },
  );

  testWidgets('user prose MEDIA: tags stay verbatim even with a files client', (
    tester,
  ) async {
    final files = _FakeFiles({
      '/out/report.pdf': [1],
    });
    await _pump(
      tester,
      isUser: true,
      content: 'Done.\nMEDIA:/out/report.pdf',
      filesClient: () => files,
      metadata: {'role': 'user', 'content': 'Done.\nMEDIA:/out/report.pdf'},
    );

    expect(find.byType(MediaArtifactCard), findsNothing);
    expect(files.requested, isEmpty);
    expect(find.textContaining('MEDIA:/out/report.pdf'), findsOneWidget);
  });

  testWidgets('undecodable data url shows the short fallback only', (
    tester,
  ) async {
    await _pump(
      tester,
      isUser: false,
      content: '[Image]',
      metadata: {
        'role': 'assistant',
        'content': [
          {
            'type': 'image_url',
            'image_url': {'url': 'data:image/png;base64,not-valid'},
          },
        ],
      },
    );

    expect(find.byKey(const Key('chat-inline-image-fallback')), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
