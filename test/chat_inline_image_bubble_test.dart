import 'dart:convert';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/widgets/chat_inline_image.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';
import 'package:hermes_android/core/widgets/message_copy_pill.dart';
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

/// A real PNG large enough to press, encoded off the fake-async zone.
Future<String> _pngDataUrl(WidgetTester tester) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      const Rect.fromLTWH(0, 0, 160, 96),
      Paint()..color = const Color(0xFF2E7D6F),
    );
    final image = await recorder.endRecording().toImage(160, 96);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return 'data:image/png;base64,${base64Encode(bytes!)}';
}

/// Decodes [finder]'s image for real; an undecoded image has no size, so a
/// press on it would miss.
Future<void> _decode(WidgetTester tester, Finder finder) async {
  final image = tester.widget<Image>(finder);
  await tester.runAsync(
    () => precacheImage(image.image, tester.element(finder)),
  );
  await tester.pumpAndSettle();
  expect(tester.getSize(finder).height, greaterThan(0));
}

void main() {
  group('a captioned image bubble keeps both gestures', () {
    testWidgets('long press on the drawn image opens the Copy pill', (
      tester,
    ) async {
      final png = await _pngDataUrl(tester);
      await _pump(
        tester,
        isUser: true,
        content: 'look at this\n\n[Image]',
        metadata: {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': 'look at this'},
            {
              'type': 'image_url',
              'image_url': {'url': png},
            },
          ],
        },
      );
      const image = Key('chat-inline-image');
      await _decode(tester, find.byKey(image));

      // Your own photo: a long press opens the Copy pill, like the rest of
      // the bubble (hmy-35tl).
      await tester.longPress(find.byKey(image));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byKey(MessageCopyPill.pillKey), findsOneWidget);

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byKey(MessageCopyPill.pillKey), findsNothing);

      // So does the caption; a double tap still selects it in place.
      await tester.longPressAt(
        tester.getRect(find.text('look at this')).topLeft + const Offset(6, 8),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(MessageCopyPill.pillKey), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('a gateway image keeps its own Download/Share sheet', (
      tester,
    ) async {
      final files = _FakeFiles({'/out/chart.png': _pngBytes});
      await _pump(
        tester,
        isUser: true,
        content: 'chart\n\n[Image]',
        filesClient: () => files,
        metadata: {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': 'chart'},
            {
              'type': 'image_url',
              'image_url': {'url': 'file:///out/chart.png'},
            },
          ],
        },
      );
      await tester.pumpAndSettle();
      final pixels = find.descendant(
        of: find.byKey(const Key('media-card-image-/out/chart.png')),
        matching: find.byType(Image),
      );
      await _decode(tester, pixels);
      expect(find.byKey(const Key('chat-inline-image-press')), findsNothing);

      await tester.longPress(pixels);
      await tester.pumpAndSettle();
      expect(find.text('Download file'), findsOneWidget);
      expect(find.byTooltip('Copy message'), findsNothing);
    });
  });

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
