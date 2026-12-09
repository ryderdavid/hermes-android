// Reduced motion (the system Remove animations setting): the canvas
// chrome's sheets and dialogs and the media card's viewer and actions sheet
// open and close with no route animation (hmy-b9hc.2.10).
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_chrome.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_document.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';

import 'support/l10n_test_utils.dart';

class _Files implements RemoteFilesDataSource {
  @override
  Future<RemoteFileDownload> download(String path) =>
      throw UnimplementedError();

  @override
  Future<RemoteDirectory> defaultDirectory() => throw UnimplementedError();

  @override
  Future<List<RemoteFileEntry>> listDirectory(String path) =>
      throw UnimplementedError();

  @override
  Future<RemoteTextPreview> readText(String path) => throw UnimplementedError();
}

/// A 1 x 1 transparent PNG.
final Uint8List _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

typedef _Opener = void Function(BuildContext context);

/// Each sheet or dialog, how to open it, and what shows once it is open.
final Map<String, (_Opener, Finder)> _routes = {
  'canvas facts sheet': (
    (context) => showCanvasFactsSheet(
      context,
      card: const CanvasElement({
        'id': 'c1',
        'kind': 'card',
        'label': 'Fix login',
        'ref': {'kind': 'bead', 'id': 'hmy-1'},
      }),
      fact: const CanvasFact(title: 'Fix login', status: 'running'),
    ),
    find.byKey(const Key('canvas-facts-sheet')),
  ),
  'canvas artifact sheet': (
    (context) => showCanvasArtifactSheet(
      context,
      path: '/out/report.pdf',
      filesClient: _Files.new,
    ),
    find.byKey(const Key('canvas-artifact-sheet')),
  ),
  'canvas open-ref dialog': (
    (context) => confirmCanvasOpenRef(
      context,
      kind: 'bead',
      title: 'Fix login',
      id: 'hmy-1',
    ),
    find.byKey(const Key('canvas-open-ref-dialog')),
  ),
  'canvas title dialog': (
    (context) => askCanvasTitle(context),
    find.byType(AlertDialog),
  ),
  'media image viewer': (
    (context) => showRasterImageViewer(context, bytes: _png),
    find.byKey(const Key('media-image-viewer-image')),
  ),
  'media actions sheet': (
    (context) => showMediaActionsSheet(context, filename: 'report.pdf'),
    find.byKey(const Key('media-card-menu-title')),
  ),
};

void _systemSetting(WidgetTester tester, {required bool on}) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: on);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Opens the route straight from a page context, with no button, so the
/// only thing that can animate is the route itself.
Future<void> _open(WidgetTester tester, _Opener open) async {
  late BuildContext page;
  await tester.pumpWidget(
    testAppWithL10n(
      Scaffold(
        body: Builder(
          builder: (context) {
            page = context;
            return const SizedBox.expand();
          },
        ),
      ),
    ),
  );
  open(page);
  await tester.pump();
}

/// Closes the top route the way the owner would: the system back.
Future<void> _close(WidgetTester tester, Finder shown) async {
  Navigator.of(tester.element(shown)).pop();
  await tester.pump();
}

void main() {
  for (final MapEntry(key: name, value: (open, shown)) in _routes.entries) {
    testWidgets('$name animates without the setting', (tester) async {
      _systemSetting(tester, on: false);
      await _open(tester, open);
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpAndSettle();
      expect(shown, findsOneWidget);
      await _close(tester, shown);
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpAndSettle();
      expect(shown, findsNothing);
    });

    testWidgets('$name opens and closes at once under reduced motion', (
      tester,
    ) async {
      _systemSetting(tester, on: true);
      await _open(tester, open);
      // Fully open on the first frame, with no route animation running.
      expect(shown, findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
      await _close(tester, shown);
      expect(shown, findsNothing);
      expect(tester.binding.transientCallbackCount, 0);
    });
  }
}
