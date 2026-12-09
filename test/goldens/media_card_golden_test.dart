import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/html_poster.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';

import '../support/fake_html_posters.dart';
import 'golden_harness.dart';

/// `MEDIA:` artifact cards (chat-header-redesign D7): chromeless image and
/// HTML poster surfaces (transcript-placement-and-streaming P1), and the
/// bordered card for a streaming image and a PDF.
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

const _size = Size(412, 440);
const _html = '<html><body>board</body></html>';

/// A 320×200 chart-like PNG drawn in the variant's own scheme colours.
Future<Uint8List> _chartPng(ColorScheme scheme) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const rect = Rect.fromLTWH(0, 0, 320, 200);
  canvas.drawRect(rect, Paint()..color = scheme.surfaceContainerHighest);
  final bar = Paint()..color = scheme.primary;
  for (var i = 0; i < 6; i++) {
    final height = 40.0 + 22 * ((i * 7) % 5);
    canvas.drawRect(
      Rect.fromLTWH(24 + i * 48.0, 180 - height, 32, height),
      bar,
    );
  }
  final image = await recorder.endRecording().toImage(320, 200);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

/// A board-like poster in the variant's own scheme colours, standing in
/// for what the offscreen capture draws.
Future<Uint8List> _posterPng(ColorScheme scheme) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const rect = Rect.fromLTWH(0, 0, 320, 284);
  canvas.drawRect(rect, Paint()..color = scheme.secondaryContainer);
  final card = Paint()..color = scheme.surfaceContainerLowest;
  for (var i = 0; i < 3; i++) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(16 + i * 100.0, 24, 88, 236),
        const Radius.circular(12),
      ),
      card,
    );
  }
  final image = await recorder.endRecording().toImage(320, 284);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.ref,
    required this.files,
    this.final_ = true,
    this.posters,
  });

  final MediaTagRef ref;
  final _Files files;
  final bool final_;
  final HtmlPosterService? posters;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
              width: 320, // a chat bubble's width
              child: MediaArtifactCard(
                ref: ref,
                filesClient: () => files,
                allowPreview: final_,
                posterService: posters ?? fakePosterService(),
                // A platform WebView cannot render in tests.
                previewBuilder: (_) => ColoredBox(
                  color: scheme.secondaryContainer,
                  child: Center(
                    child: Text(
                      'Board preview',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _decodeImages(WidgetTester tester) async {
  for (final element in find.byType(Image).evaluate()) {
    final image = element.widget as Image;
    await tester.runAsync(() => precacheImage(image.image, element));
  }
  await tester.pumpAndSettle();
}

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('media card chromeless image ${variant.name}', (tester) async {
      final png = (await tester.runAsync(
        () => _chartPng(variant.theme.colorScheme),
      ))!;
      await pumpGolden(
        tester,
        _Bubble(
          ref: const MediaTagRef(path: '/out/chart.png'),
          files: _Files({'/out/chart.png': png}),
        ),
        variant: variant,
        size: _size,
      );
      await _decodeImages(tester);
      await matchGolden(
        tester,
        'artifacts/media_card_image_${variant.name}.png',
      );
    });

    testWidgets('media card chromeless html ${variant.name}', (tester) async {
      final png = (await tester.runAsync(
        () => _posterPng(variant.theme.colorScheme),
      ))!;
      await pumpGolden(
        tester,
        _Bubble(
          ref: const MediaTagRef(path: '/out/board.html'),
          files: _Files({'/out/board.html': _html.codeUnits}),
          posters: fakePosterService(capturer: FakePosterCapturer(png: png)),
        ),
        variant: variant,
        size: _size,
      );
      await _decodeImages(tester);
      await matchGolden(
        tester,
        'artifacts/media_card_html_${variant.name}.png',
      );
    });

    testWidgets('media card streaming image ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _Bubble(
          ref: const MediaTagRef(path: '/out/chart.png'),
          files: _Files({}),
          final_: false,
        ),
        variant: variant,
        size: _size,
      );
      await matchGolden(
        tester,
        'artifacts/media_card_streaming_image_${variant.name}.png',
      );
    });

    testWidgets('media card pdf ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _Bubble(
          ref: const MediaTagRef(path: '/out/report.pdf'),
          files: _Files({}),
        ),
        variant: variant,
        size: _size,
      );
      await matchGolden(tester, 'artifacts/media_card_pdf_${variant.name}.png');
    });
  }
}
