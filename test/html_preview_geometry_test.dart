import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

class _Files implements RemoteFilesDataSource {
  _Files(this.files);
  final Map<String, List<int>> files;

  @override
  Future<RemoteFileDownload> download(String path) async =>
      RemoteFileDownload(filename: path.split('/').last, bytes: files[path]!);

  @override
  Future<RemoteDirectory> defaultDirectory() => throw UnimplementedError();

  @override
  Future<List<RemoteFileEntry>> listDirectory(String path) =>
      throw UnimplementedError();

  @override
  Future<RemoteTextPreview> readText(String path) => throw UnimplementedError();
}

const _html = '<html><body><button>Go</button></body></html>';
const _ref = MediaTagRef(path: '/out/board.html');

/// The inline poster's reserved surface.
final Finder _poster = find.byKey(
  const Key('media-card-preview-/out/board.html'),
);

Future<List<String>> _pump(
  WidgetTester tester, {
  required Size window,
  double bubble = 332,
  EdgeInsets padding = EdgeInsets.zero,
  double textScale = 1,
  MediaTagRef ref = _ref,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = window;
  tester.view.padding = FakeViewPadding(
    top: padding.top,
    bottom: padding.bottom,
  );
  addTearDown(tester.view.reset);
  final shared = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: hermesTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: Center(
            child: SizedBox(
              width: bubble,
              child: MediaArtifactCard(
                ref: ref,
                filesClient: () => _Files({'/out/board.html': _html.codeUnits}),
                allowPreview: true,
                shareHandler: (bytes, name, mime) async => shared.add(name),
                previewBuilder: (bytes) =>
                    const SizedBox.expand(key: Key('preview-stub')),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return shared;
}

void main() {
  group('htmlPreviewHeight', () {
    test('9:8 with a 240dp floor, capped at 40% of the safe window', () {
      expect(
        htmlPreviewHeight(width: 332, safeWindowHeight: 900),
        closeTo(295.1, 0.1),
      );
      // Narrow: the floor.
      expect(htmlPreviewHeight(width: 200, safeWindowHeight: 900), 240);
      // Short or landscape: the cap wins, even below the floor.
      expect(htmlPreviewHeight(width: 332, safeWindowHeight: 400), 160);
      expect(htmlPreviewHeight(width: 200, safeWindowHeight: 500), 200);
    });
  });

  group('inline preview', () {
    for (final (name, window, bubble, expected) in [
      ('portrait', const Size(412, 900), 332.0, 332 * 8 / 9),
      ('narrow', const Size(300, 900), 220.0, 240.0),
      ('landscape', const Size(900, 400), 332.0, 160.0),
    ]) {
      testWidgets('$name window sizes the poster and keeps expand', (
        tester,
      ) async {
        await _pump(tester, window: window, bubble: bubble);
        final preview = tester.getSize(_poster);
        expect(preview.width, bubble);
        expect(preview.height, closeTo(expected, 0.5));
        expect(find.byKey(const Key('media-card-maximize')), findsOneWidget);
      });
    }

    testWidgets('safe insets shrink the cap', (tester) async {
      await _pump(
        tester,
        window: const Size(900, 500),
        padding: const EdgeInsets.only(top: 50, bottom: 50),
      );
      expect(tester.getSize(_poster).height, closeTo(160, 0.5));
    });
  });

  group('fullscreen HTML', () {
    for (final (name, window, scale, padding) in [
      ('portrait', const Size(412, 900), 1.0, const EdgeInsets.only(top: 24)),
      ('landscape', const Size(900, 412), 1.0, EdgeInsets.zero),
      (
        'large text',
        const Size(412, 900),
        2.0,
        const EdgeInsets.only(top: 24, bottom: 16),
      ),
    ]) {
      testWidgets('$name: the toolbar sits above the document, never over it', (
        tester,
      ) async {
        final shared = await _pump(
          tester,
          window: window,
          textScale: scale,
          padding: padding,
        );
        await tester.tap(find.byKey(const Key('media-card-maximize')));
        await tester.pumpAndSettle();

        final toolbar = tester.getRect(
          find.byKey(const Key('media-card-html-toolbar')),
        );
        final document = tester.getRect(
          find.byKey(const Key('media-card-fullscreen-document')),
        );
        expect(toolbar.top, lessThanOrEqualTo(padding.top));
        expect(document.top, greaterThanOrEqualTo(toolbar.bottom));
        expect(toolbar.overlaps(document), isFalse);
        expect(
          document.bottom,
          lessThanOrEqualTo(window.height - padding.bottom),
        );
        // Controls clear the status bar inset.
        final close = tester.getRect(
          find.byKey(const Key('media-card-close-preview')),
        );
        expect(close.top, greaterThanOrEqualTo(padding.top));
        expect(close.height, greaterThanOrEqualTo(48));
        expect(find.text('board.html'), findsWidgets);

        await tester.tap(
          find.byKey(const Key('media-card-fullscreen-download')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('media-card-open-external')));
        await tester.pumpAndSettle();
        expect(shared, ['board.html', 'board.html']);
        expect(tester.takeException(), isNull);

        // Back dismisses the viewer.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('media-card-html-toolbar')), findsNothing);
        expect(find.byKey(const Key('media-card-maximize')), findsOneWidget);
      });
    }
  });
}
