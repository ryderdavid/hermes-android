import 'dart:convert';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/widgets/message_copy_pill.dart';
import 'package:hermes_android/core/widgets/user_image_thumbnail.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart' show HermesRadius;
import 'package:hermes_android/l10n/app_localizations.dart';

class _Files implements RemoteFilesDataSource {
  _Files(this.files);
  final Map<String, List<int>> files;
  final requested = <String>[];

  @override
  Future<RemoteFileDownload> download(String path) async {
    requested.add(path);
    return RemoteFileDownload(
      filename: path.split('/').last,
      bytes: files[path]!,
    );
  }

  @override
  Future<RemoteDirectory> defaultDirectory() => throw UnimplementedError();

  @override
  Future<List<RemoteFileEntry>> listDirectory(String path) =>
      throw UnimplementedError();

  @override
  Future<RemoteTextPreview> readText(String path) => throw UnimplementedError();
}

Future<List<int>> _png(WidgetTester tester, int width, int height) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = const Color(0xFF2E7D6F),
    );
    final image = await recorder.endRecording().toImage(width, height);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

Map<String, dynamic> _message(String role, String url, {String? caption}) => {
  'role': role,
  'content': [
    if (caption != null) {'type': 'text', 'text': caption},
    {
      'type': 'image_url',
      'image_url': {'url': url},
    },
  ],
};

Future<void> _pump(
  WidgetTester tester, {
  required bool isUser,
  required Map<String, dynamic> metadata,
  RemoteFilesDataSource Function()? filesClient,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 900);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SizedBox(
          width: 320,
          child: MessageBubble(
            content: '[Image]',
            isUser: isUser,
            metadata: metadata,
            mediaFilesClient: filesClient,
          ),
        ),
      ),
    ),
  );
}

Future<void> _decode(WidgetTester tester, Finder finder) async {
  final image = tester.widget<Image>(finder);
  await tester.runAsync(
    () => precacheImage(image.image, tester.element(finder)),
  );
  await tester.pumpAndSettle();
}

/// Where the decoded image is painted relative to its square box.
RenderImage _render(WidgetTester tester, Finder finder) =>
    tester.renderObject<RenderImage>(
      find.descendant(of: finder, matching: find.byType(RawImage)),
    );

void main() {
  group('a photo the user attached', () {
    for (final (name, w, h) in [
      ('portrait', 90, 160),
      ('landscape', 160, 90),
      ('square', 120, 120),
    ]) {
      testWidgets('$name is a compact, top-start anchored rounded square', (
        tester,
      ) async {
        final bytes = await _png(tester, w, h);
        await _pump(
          tester,
          isUser: true,
          metadata: _message(
            'user',
            'data:image/png;base64,${base64Encode(bytes)}',
            caption: 'from the walk',
          ),
        );
        const key = Key('chat-inline-image');
        await _decode(tester, find.byKey(key));

        final thumb = find.byType(UserImageThumbnail);
        expect(thumb, findsOneWidget);
        expect(tester.getSize(find.byKey(key)), const Size.square(128));
        final clip = tester.widget<ClipRRect>(
          find.descendant(of: thumb, matching: find.byType(ClipRRect)),
        );
        expect(clip.borderRadius, HermesRadius.card);
        final render = _render(tester, find.byKey(key));
        // Cover never distorts; top-start keeps a portrait's top and a
        // landscape's leading edge, and a square shows whole.
        expect(render.fit, BoxFit.cover);
        expect(render.alignment, AlignmentDirectional.topStart);
        expect(render.image!.width, w);
        expect(render.image!.height, h);
        expect(find.text('from the walk'), findsOneWidget);
      });
    }

    testWidgets('tap opens the uncropped original; long press keeps the '
        'message actions', (tester) async {
      final bytes = await _png(tester, 90, 160);
      await _pump(
        tester,
        isUser: true,
        metadata: _message(
          'user',
          'data:image/png;base64,${base64Encode(bytes)}',
          caption: 'look',
        ),
      );
      const key = Key('chat-inline-image');
      await _decode(tester, find.byKey(key));

      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      final viewer = find.byKey(const Key('media-image-viewer-image'));
      expect(viewer, findsOneWidget);
      final full = tester.widget<Image>(viewer);
      expect(full.fit, isNull, reason: 'the viewer shows the whole image');
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(ClipPath),
        ),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('media-card-close-preview')));
      await tester.pumpAndSettle();
      expect(viewer, findsNothing);

      // A long press opens the Copy pill of your own bubble (hmy-35tl).
      await tester.longPress(find.byKey(key));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byKey(MessageCopyPill.pillKey), findsOneWidget);
    });

    testWidgets('the thumbnail is one labelled button with tap and long '
        'press', (tester) async {
      final bytes = await _png(tester, 120, 120);
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        isUser: true,
        metadata: _message(
          'user',
          'data:image/png;base64,${base64Encode(bytes)}',
        ),
      );
      await _decode(tester, find.byKey(const Key('chat-inline-image')));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Open image')),
        matchesSemantics(
          label: 'Open image',
          isButton: true,
          isImage: true,
          hasTapAction: true,
          hasLongPressAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a reopened gateway photo is the same rounded square and opens '
        'the uncropped viewer', (tester) async {
      final bytes = await _png(tester, 160, 90);
      final files = _Files({'/uploads/walk.png': bytes});
      await _pump(
        tester,
        isUser: true,
        filesClient: () => files,
        metadata: _message('user', 'file:///uploads/walk.png'),
      );
      await tester.pumpAndSettle();
      final pixels = find.descendant(
        of: find.byKey(const Key('media-card-image-/uploads/walk.png')),
        matching: find.byType(Image),
      );
      await _decode(tester, pixels);
      expect(find.byType(UserImageThumbnail), findsOneWidget);
      expect(tester.getSize(pixels), const Size.square(128));
      expect(find.byKey(const Key('media-card-maximize')), findsNothing);

      await tester.tap(pixels);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-image-viewer-image')), findsOneWidget);
      // A gateway file keeps its Download/Share actions in the viewer.
      expect(
        find.byKey(const Key('media-card-fullscreen-download')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('media-card-close-preview')));
      await tester.pumpAndSettle();

      await tester.longPress(pixels);
      await tester.pumpAndSettle();
      expect(find.text('Download file'), findsOneWidget);
    });
  });

  group('assistant media is unchanged', () {
    testWidgets('an assistant data image stays full width, uncropped', (
      tester,
    ) async {
      final bytes = await _png(tester, 160, 90);
      await _pump(
        tester,
        isUser: false,
        metadata: _message(
          'assistant',
          'data:image/png;base64,${base64Encode(bytes)}',
        ),
      );
      const key = Key('chat-inline-image');
      await _decode(tester, find.byKey(key));
      expect(find.byType(UserImageThumbnail), findsNothing);
      expect(find.byType(ClipPath), findsNothing);
      expect(_render(tester, find.byKey(key)).fit, BoxFit.contain);
    });

    testWidgets('an assistant gateway image keeps the chromeless card', (
      tester,
    ) async {
      final bytes = await _png(tester, 160, 90);
      final files = _Files({'/out/chart.png': bytes});
      await _pump(
        tester,
        isUser: false,
        filesClient: () => files,
        metadata: _message('assistant', 'file:///out/chart.png'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(UserImageThumbnail), findsNothing);
      expect(find.byKey(const Key('media-card-maximize')), findsOneWidget);
    });
  });

  test('thumbnail size adapts and respects its container', () {
    expect(userImageThumbnailSide(windowWidth: 280, maxWidth: 200), 104);
    expect(
      userImageThumbnailSide(windowWidth: 320, maxWidth: 200),
      closeTo(115.2, 0.01),
    );
    expect(userImageThumbnailSide(windowWidth: 412, maxWidth: 96), 96);
  });
}
