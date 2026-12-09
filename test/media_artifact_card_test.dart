import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/html_artifact_preview.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

class FakeMediaFiles implements RemoteFilesDataSource {
  final Map<String, List<int>> files;
  final List<String> requested = [];
  FakeMediaFiles(this.files);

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

/// Records what the share flow was handed.
class ShareRecorder {
  final List<(String filename, String? mime, int length)> shared = [];

  Future<void> call(List<int> bytes, String filename, String? mime) async {
    shared.add((filename, mime, bytes.length));
  }
}

Future<void> pumpCard(
  WidgetTester tester, {
  required MediaTagRef ref,
  required FakeMediaFiles files,
  bool allowPreview = true,
  ShareRecorder? share,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: hermesTheme(Brightness.light),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320, // chat-bubble width, not the full test surface
            child: MediaArtifactCard(
              ref: ref,
              filesClient: () => files,
              allowPreview: allowPreview,
              shareHandler: share?.call,
              // A platform WebView cannot run in widget tests; stand in a stub.
              previewBuilder: (bytes) => Container(
                key: const Key('preview-stub'),
                color: Colors.transparent, // test-only stub, not shipped UI
                child: Text('${bytes.length}'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// True when [finder] has a bordered `BoxDecoration` ancestor (the file
/// card frame).
bool hasBorderedFrame(WidgetTester tester, Finder finder) => tester
    .widgetList<Container>(
      find.ancestor(of: finder, matching: find.byType(Container)),
    )
    .any(
      (box) =>
          box.decoration is BoxDecoration &&
          (box.decoration! as BoxDecoration).border != null,
    );

Finder get _maximize => find.byKey(const Key('media-card-maximize'));

void main() {
  const htmlRef = MediaTagRef(path: '/out/mockup.html');
  final smallHtml = '<html><head></head><body>hi</body></html>'.codeUnits;

  testWidgets('html ref on a final message shows a poster, no live view', (
    tester,
  ) async {
    final files = FakeMediaFiles({'/out/mockup.html': smallHtml});
    await pumpCard(tester, ref: htmlRef, files: files, allowPreview: true);
    expect(
      find.byKey(const Key('media-card-poster-/out/mockup.html')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('preview-stub')), findsNothing);
    expect(
      find.byKey(const Key('media-card-/out/mockup.html')),
      findsOneWidget,
    );
    expect(files.requested, ['/out/mockup.html']);
  });

  testWidgets(
    'streaming message (allowPreview=false) does not preview or download',
    (tester) async {
      final files = FakeMediaFiles({'/out/mockup.html': smallHtml});
      await pumpCard(tester, ref: htmlRef, files: files, allowPreview: false);
      expect(find.byKey(const Key('preview-stub')), findsNothing);
      expect(files.requested, isEmpty);
    },
  );

  testWidgets('oversize html downloads but does not mount a preview', (
    tester,
  ) async {
    final files = FakeMediaFiles({
      '/out/big.html': List<int>.filled(kMaxPreviewBytes + 1, 0x61),
    });
    await pumpCard(
      tester,
      ref: const MediaTagRef(path: '/out/big.html'),
      files: files,
      allowPreview: true,
    );
    expect(files.requested, ['/out/big.html']);
    expect(find.byKey(const Key('preview-stub')), findsNothing);
  });

  testWidgets('non-html refs never mount a preview', (tester) async {
    final files = FakeMediaFiles({
      '/out/chart.png': [1, 2, 3],
      '/out/doc.pdf': [1, 2, 3],
    });
    await pumpCard(
      tester,
      ref: const MediaTagRef(path: '/out/chart.png'),
      files: files,
      allowPreview: true,
    );
    expect(find.byKey(const Key('preview-stub')), findsNothing);
  });

  testWidgets(
    're-pointing the card at a new path re-downloads and shows its poster',
    (tester) async {
      final files = FakeMediaFiles({
        '/out/a.html': smallHtml,
        '/out/b.html': smallHtml,
      });
      await pumpCard(
        tester,
        ref: const MediaTagRef(path: '/out/a.html'),
        files: files,
        allowPreview: true,
      );
      expect(
        find.byKey(const Key('media-card-poster-/out/a.html')),
        findsOneWidget,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320, // chat-bubble width, not the full test surface
                child: MediaArtifactCard(
                  ref: const MediaTagRef(path: '/out/b.html'),
                  filesClient: () => files,
                  allowPreview: true,
                  previewBuilder: (bytes) => Container(
                    key: const Key('preview-stub'),
                    color: Colors.transparent, // test-only stub, not shipped UI
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(files.requested, ['/out/a.html', '/out/b.html']);
      expect(
        find.byKey(const Key('media-card-poster-/out/a.html')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('media-card-poster-/out/b.html')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'maximize button opens a fullscreen preview dialog and close dismisses it',
    (tester) async {
      final files = FakeMediaFiles({'/out/mockup.html': smallHtml});
      await pumpCard(tester, ref: htmlRef, files: files, allowPreview: true);
      expect(find.byKey(const Key('media-card-maximize')), findsOneWidget);

      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      // Fullscreen dialog carries the close button; the live view runs
      // only there, never in the bubble (W1).
      expect(find.byKey(const Key('media-card-close-preview')), findsOneWidget);
      expect(find.byKey(const Key('preview-stub')), findsOneWidget);

      await tester.tap(find.byKey(const Key('media-card-close-preview')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-close-preview')), findsNothing);
      expect(find.byKey(const Key('preview-stub')), findsNothing);
    },
  );

  group('chromeless html preview', () {
    testWidgets('no filename, download row or frame; one expand button', (
      tester,
    ) async {
      final files = FakeMediaFiles({'/out/mockup.html': smallHtml});
      await pumpCard(tester, ref: htmlRef, files: files);

      final preview = find.byKey(
        const Key('media-card-preview-/out/mockup.html'),
      );
      expect(preview, findsOneWidget);
      expect(find.text('mockup.html'), findsNothing);
      expect(
        find.byKey(const Key('media-card-download-/out/mockup.html')),
        findsNothing,
      );
      expect(hasBorderedFrame(tester, preview), isFalse);
      expect(_maximize, findsOneWidget);
      final clip = tester.widget<ClipRRect>(
        find.ancestor(of: preview, matching: find.byType(ClipRRect)).first,
      );
      expect(clip.borderRadius, BorderRadius.circular(HermesRadius.xl));
      expect(find.text('Live preview'), findsNothing);
    });

    testWidgets('expand opens fullscreen with the filename, download, share '
        'and close; close and back dismiss it', (tester) async {
      final share = ShareRecorder();
      final files = FakeMediaFiles({'/out/mockup.html': smallHtml});
      await pumpCard(tester, ref: htmlRef, files: files, share: share);

      await tester.tap(_maximize);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('preview-stub')), findsOneWidget);
      expect(find.text('mockup.html'), findsOneWidget);
      expect(
        find.byKey(const Key('media-card-fullscreen-download')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('media-card-open-external')), findsOneWidget);
      expect(find.byTooltip('Share'), findsOneWidget);
      await tester.tap(find.byKey(const Key('media-card-open-external')));
      await tester.pumpAndSettle();
      expect(share.shared.single.$2, 'text/html');

      await tester.tap(find.byKey(const Key('media-card-close-preview')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-close-preview')), findsNothing);

      await tester.tap(_maximize);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-close-preview')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-close-preview')), findsNothing);
    });

    testWidgets('long-press shows the filename with Download and Share; Share '
        'hands text/html to the share flow', (tester) async {
      final share = ShareRecorder();
      final files = FakeMediaFiles({'/out/mockup.html': smallHtml});
      await pumpCard(tester, ref: htmlRef, files: files, share: share);

      await tester.longPress(
        find.byKey(const Key('media-card-preview-/out/mockup.html')),
      );
      await tester.pumpAndSettle();
      expect(find.text('mockup.html'), findsOneWidget);
      expect(find.byKey(const Key('media-card-menu-download')), findsOneWidget);
      expect(find.byKey(const Key('media-card-menu-share')), findsOneWidget);

      await tester.tap(find.byKey(const Key('media-card-menu-share')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-menu-share')), findsNothing);
      expect(share.shared, [('mockup.html', 'text/html', smallHtml.length)]);
    });

    testWidgets('download and share are semantics actions', (tester) async {
      final semantics = tester.ensureSemantics();
      final files = FakeMediaFiles({'/out/mockup.html': smallHtml});
      await pumpCard(tester, ref: htmlRef, files: files);

      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp('^mockup.html')),
      );
      final labels = node
          .getSemanticsData()
          .customSemanticsActionIds!
          .map((id) => CustomSemanticsAction.getAction(id)!.label)
          .toSet();
      expect(labels, {'Download file', 'Share'});
      semantics.dispose();
    });

    for (final (path, label) in [
      ('/out/report.pdf', 'PDF'),
      ('/out/diagram.svg', 'SVG'),
    ]) {
      testWidgets('$label cards keep the download button and border', (
        tester,
      ) async {
        final files = FakeMediaFiles({
          path: [1, 2, 3],
        });
        await pumpCard(
          tester,
          ref: MediaTagRef(path: path),
          files: files,
        );

        final download = find.byKey(Key('media-card-download-$path'));
        expect(download, findsOneWidget);
        expect(hasBorderedFrame(tester, download), isTrue);
        expect(_maximize, findsNothing);
      });
    }
  });

  group('image refs', () {
    // 1x1 transparent PNG.
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );

    testWidgets(
      'image ref on a final message auto-downloads and renders inline (no tap)',
      (tester) async {
        final files = FakeMediaFiles({'/out/chart.png': pngBytes});
        await pumpCard(
          tester,
          ref: const MediaTagRef(path: '/out/chart.png'),
          files: files,
          allowPreview: true,
        );
        expect(files.requested, ['/out/chart.png']);
        final inlineImages = tester
            .widgetList<Image>(find.byType(Image))
            // cacheWidth wraps the bytes in a ResizeImage; either wrapper
            // means the inline Image.memory branch rendered without a tap.
            .where(
              (image) =>
                  image.image is MemoryImage || image.image is ResizeImage,
            )
            .toList();
        expect(inlineImages, hasLength(1));
        expect(find.byKey(const Key('preview-stub')), findsNothing);
      },
    );

    Future<ShareRecorder> pumpImage(WidgetTester tester) async {
      final share = ShareRecorder();
      await pumpCard(
        tester,
        ref: const MediaTagRef(path: '/out/chart.png'),
        files: FakeMediaFiles({'/out/chart.png': pngBytes}),
        share: share,
      );
      // Decode the PNG for real so the image has its size before taps.
      final inline = find.descendant(
        of: find.byKey(const Key('media-card-image-/out/chart.png')),
        matching: find.byType(Image),
      );
      await tester.runAsync(
        () => precacheImage(
          tester.widget<Image>(inline).image,
          tester.element(inline),
        ),
      );
      await tester.pumpAndSettle();
      return share;
    }

    const imageKey = Key('media-card-image-/out/chart.png');

    testWidgets('a downloaded image is chromeless: rounded clip, one expand '
        'button, no filename, download row or frame', (tester) async {
      await pumpImage(tester);

      final image = find.byKey(imageKey);
      expect(image, findsOneWidget);
      final clip = tester.widget<ClipRRect>(
        find.ancestor(of: image, matching: find.byType(ClipRRect)).first,
      );
      expect(clip.borderRadius, BorderRadius.circular(HermesRadius.xl));
      expect(_maximize, findsOneWidget);
      expect(find.text('chart.png'), findsNothing);
      expect(
        find.byKey(const Key('media-card-download-/out/chart.png')),
        findsNothing,
      );
      expect(hasBorderedFrame(tester, image), isFalse);
      // Decoded near thumbnail size.
      final inline = tester.widget<Image>(
        find.descendant(of: image, matching: find.byType(Image)),
      );
      expect(inline.image, isA<ResizeImage>());
      expect((inline.image as ResizeImage).width, 1080);
    });

    for (final (how, target) in [
      ('the expand button', _maximize),
      ('the image', find.byKey(imageKey)),
    ]) {
      testWidgets('$how opens the fullscreen viewer; close and back dismiss '
          'it', (tester) async {
        await pumpImage(tester);

        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsOneWidget);
        expect(find.text('chart.png'), findsOneWidget);
        expect(
          find.byKey(const Key('media-card-fullscreen-download')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('media-card-open-external')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<IconButton>(
                find.byKey(const Key('media-card-close-preview')),
              )
              .tooltip,
          'Close preview',
        );
        await tester.tap(find.byKey(const Key('media-card-close-preview')));
        await tester.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsNothing);

        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsNothing);
      });
    }

    testWidgets('long-press shows chart.png with Download and Share; Share '
        'hands image/png to the share flow', (tester) async {
      final share = await pumpImage(tester);

      await tester.longPress(find.byKey(imageKey));
      await tester.pumpAndSettle();
      expect(find.text('chart.png'), findsOneWidget);
      expect(find.byKey(const Key('media-card-menu-download')), findsOneWidget);
      await tester.tap(find.byKey(const Key('media-card-menu-share')));
      await tester.pumpAndSettle();

      expect(share.shared.single.$1, 'chart.png');
      expect(share.shared.single.$2, 'image/png');
    });

    testWidgets('a failed download shows the bordered card with the error', (
      tester,
    ) async {
      await pumpCard(
        tester,
        ref: const MediaTagRef(path: '/out/missing.png'),
        files: FakeMediaFiles({}),
      );

      final download = find.byKey(
        const Key('media-card-download-/out/missing.png'),
      );
      expect(download, findsOneWidget);
      expect(hasBorderedFrame(tester, download), isTrue);
      expect(find.textContaining('no such file'), findsOneWidget);
      expect(
        find.byKey(const Key('media-card-image-/out/missing.png')),
        findsNothing,
      );
    });

    testWidgets(
      'streaming message (allowPreview=false) does not auto-download an image',
      (tester) async {
        final files = FakeMediaFiles({'/out/chart.png': pngBytes});
        await pumpCard(
          tester,
          ref: const MediaTagRef(path: '/out/chart.png'),
          files: files,
          allowPreview: false,
        );
        expect(files.requested, isEmpty);
        expect(find.byType(Image), findsNothing);
        final download = find.byKey(
          const Key('media-card-download-/out/chart.png'),
        );
        expect(download, findsOneWidget);
        expect(hasBorderedFrame(tester, download), isTrue);
      },
    );
  });
}
