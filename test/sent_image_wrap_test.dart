import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/utils/chat_inline_images.dart';
import 'package:hermes_android/core/widgets/chat_inline_image.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';
import 'package:hermes_android/core/widgets/message_copy_pill.dart';
import 'package:hermes_android/core/widgets/message_selection_area.dart';
import 'package:hermes_android/core/widgets/sent_image_wrap.dart';
import 'package:hermes_android/core/widgets/user_image_thumbnail.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

/// Sent-image runs (design D9, tasks 4.1–4.2): contiguous images in a sent
/// user message wrap left to right at the bubble's width, in attachment
/// order, 8 dp between tiles and rows and 12 dp below a caption.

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

/// Distinct PNGs (one width each), encoded off the fake-async zone, so a
/// tile's bytes identify which attachment it draws.
Future<List<Uint8List>> _photos(WidgetTester tester, int count) async {
  final result = await tester.runAsync(() async {
    final out = <Uint8List>[];
    for (var i = 0; i < count; i++) {
      final width = 120 + i * 10;
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(
        Rect.fromLTWH(0, 0, width.toDouble(), 90),
        Paint()..color = Color(0xFF203040 + i * 0x101010),
      );
      final image = await recorder.endRecording().toImage(width, 90);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      out.add(data!.buffer.asUint8List());
    }
    return out;
  });
  return result!;
}

String _url(Uint8List bytes) => 'data:image/png;base64,${base64Encode(bytes)}';

Map<String, dynamic> _image(String url) => {
  'type': 'image_url',
  'image_url': {'url': url},
};

Map<String, dynamic> _text(String text) => {'type': 'text', 'text': text};

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required List<Map<String, dynamic>> content,
  bool isUser = true,
  RemoteFilesDataSource Function()? filesClient,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1600);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ListView(
          children: [
            MessageBubble(
              content: '[Image]',
              isUser: isUser,
              metadata: {
                'role': isUser ? 'user' : 'assistant',
                'content': content,
              },
              mediaFilesClient: filesClient,
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder get _tiles => find.byType(UserImageThumbnail);

/// Tile rects in attachment (widget) order.
List<Rect> _tileRects(WidgetTester tester, [Finder? within]) {
  final finder = within == null
      ? _tiles
      : find.descendant(of: within, matching: _tiles);
  return [
    for (final element in finder.evaluate())
      // The drawn square, not the LayoutBuilder's full-width slot.
      tester.getRect(
        find
            .descendant(
              of: find.byWidget(element.widget),
              matching: find.byType(SizedBox),
            )
            .first,
      ),
  ];
}

/// Bytes each tile draws, in attachment order.
List<Uint8List> _tileBytes(WidgetTester tester) => [
  for (final thumb in tester.widgetList<UserImageThumbnail>(_tiles))
    ((thumb.image as ResizeImage).imageProvider as MemoryImage).bytes,
];

/// Checks the wrap geometry of one run: reading order equals attachment
/// order, 8 dp gaps, a new row only when the next tile would not fit, and
/// nothing beyond the run's width.
void _expectWrapped(WidgetTester tester, Finder wrap, int count) {
  final rects = _tileRects(tester, wrap);
  expect(rects, hasLength(count));
  final box = tester.renderObject<RenderBox>(
    find.descendant(of: wrap, matching: find.byType(Wrap)),
  );
  final left = box.localToGlobal(Offset.zero).dx;
  final limit = left + box.constraints.maxWidth;
  final side = rects.first.width;
  for (var i = 0; i < count; i++) {
    final rect = rects[i];
    expect(rect.width, moreOrLessEquals(side), reason: 'tiles keep one size');
    expect(rect.height, moreOrLessEquals(side), reason: 'tiles stay square');
    expect(rect.right, lessThanOrEqualTo(limit + 0.01), reason: 'no overflow');
    if (i == 0) {
      expect(rect.left, moreOrLessEquals(left));
      continue;
    }
    final prev = rects[i - 1];
    if ((rect.top - prev.top).abs() < 0.01) {
      expect(rect.left - prev.right, moreOrLessEquals(kSentImageTileGap));
    } else {
      // A new row starts at the leading edge, 8 dp under the previous row,
      // and only because this tile would not fit after the previous one.
      expect(rect.left, moreOrLessEquals(left));
      expect(rect.top - prev.bottom, moreOrLessEquals(kSentImageTileGap));
      expect(prev.right + kSentImageTileGap + side, greaterThan(limit));
    }
  }
}

int _rows(List<Rect> rects) => rects.map((r) => r.top.round()).toSet().length;

void main() {
  group('groupSentImageRuns', () {
    final a = ChatImagePiece(
      const ChatInlineImage(url: 'a', kind: ChatInlineImageKind.dataRaster),
    );
    final b = ChatImagePiece(
      const ChatInlineImage(url: 'b', kind: ChatInlineImageKind.gatewayPath),
    );
    final c = ChatImagePiece(
      const ChatInlineImage(url: 'c', kind: ChatInlineImageKind.unresolved),
    );
    bool blank(ChatTextPiece piece) => piece.text.trim().isEmpty;

    test('contiguous images form one run in attachment order', () {
      final segments = groupSentImageRuns([
        ChatTextPiece('caption'),
        a,
        b,
        c,
      ], isBlank: blank);
      expect(segments, hasLength(2));
      final run = segments[1] as SentImageRunSegment;
      expect(run.images.map((i) => i.url), ['a', 'b', 'c']);
      expect(run.afterText, isTrue);
    });

    test('text splits runs and stays between them', () {
      final segments = groupSentImageRuns([
        a,
        ChatTextPiece('between'),
        b,
        c,
      ], isBlank: blank);
      expect(segments.map((s) => s.runtimeType), [
        SentImageRunSegment,
        SentTextSegment,
        SentImageRunSegment,
      ]);
      expect((segments[0] as SentImageRunSegment).afterText, isFalse);
      expect((segments[2] as SentImageRunSegment).afterText, isTrue);
      expect((segments[2] as SentImageRunSegment).images.map((i) => i.url), [
        'b',
        'c',
      ]);
    });

    test('blank text neither splits a run nor counts as a caption', () {
      final segments = groupSentImageRuns([
        ChatTextPiece('  '),
        a,
        ChatTextPiece('\n'),
        b,
      ], isBlank: blank);
      expect(segments, hasLength(1));
      final run = segments.single as SentImageRunSegment;
      expect(run.images.map((i) => i.url), ['a', 'b']);
      expect(run.afterText, isFalse);
    });
  });

  test('approved spacing: 8 dp tiles and rows, 12 dp caption clearance', () {
    expect(kSentImageTileGap, 8);
    expect(kSentImageCaptionGap, 12);
    expect(kSentImageCaptionGap, greaterThan(kSentImageTileGap));
  });

  group('wrap geometry', () {
    for (final width in [320.0, 600.0, 840.0]) {
      for (final count in [1, 2, 6]) {
        testWidgets('$count image(s) at ${width.toInt()} dp', (tester) async {
          final photos = await _photos(tester, count);
          await _pump(
            tester,
            width: width,
            content: [
              _text('From the walk'),
              for (final p in photos) _image(_url(p)),
            ],
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(SentImageWrap), findsOneWidget);
          _expectWrapped(tester, find.byType(SentImageWrap), count);
          expect(_tileBytes(tester), photos, reason: 'attachment order');

          // Tile size is unchanged by the run.
          final side = userImageThumbnailSide(
            windowWidth: width,
            maxWidth: double.infinity,
          );
          expect(_tileRects(tester).first.width, moreOrLessEquals(side));

          // Caption clearance (12 dp) is larger than the tile gap (8 dp).
          final caption = tester.getRect(
            find.ancestor(
              of: find.text('From the walk'),
              matching: find.byType(MessageSelectionArea),
            ),
          );
          expect(
            _tileRects(tester).first.top - caption.bottom,
            moreOrLessEquals(kSentImageCaptionGap),
          );
        });
      }
    }

    testWidgets('two images share a row when they fit, wrap when not', (
      tester,
    ) async {
      final photos = await _photos(tester, 2);
      final content = [_text('pair'), for (final p in photos) _image(_url(p))];
      await _pump(tester, width: 600, content: content);
      expect(_rows(_tileRects(tester)), 1);
      // 320 dp: the bubble holds one 115 dp tile per row.
      await _pump(tester, width: 320, content: content);
      expect(_rows(_tileRects(tester)), 2);
    });

    testWidgets('reopening at a new width re-wraps in the same order', (
      tester,
    ) async {
      final photos = await _photos(tester, 3);
      final content = [for (final p in photos) _image(_url(p))];
      await _pump(tester, width: 320, content: content);
      expect(_rows(_tileRects(tester)), 3);
      expect(_tileBytes(tester), photos);

      await _pump(tester, width: 840, content: content);
      expect(_rows(_tileRects(tester)), 1);
      expect(_tileBytes(tester), photos);
      _expectWrapped(tester, find.byType(SentImageWrap), 3);
    });

    testWidgets('a lone image keeps its 4 dp edges', (tester) async {
      final photos = await _photos(tester, 1);
      await _pump(tester, width: 412, content: [_image(_url(photos.single))]);
      final run = tester.getRect(find.byType(SentImageWrap));
      final tile = _tileRects(tester).single;
      expect(tile.top - run.top, moreOrLessEquals(kSentImageRunEdge));
      expect(run.bottom - tile.bottom, moreOrLessEquals(kSentImageRunEdge));
    });
  });

  group('mixed media', () {
    testWidgets('text between images splits the runs in place', (tester) async {
      final photos = await _photos(tester, 5);
      await _pump(
        tester,
        width: 600,
        content: [
          _text('first'),
          _image(_url(photos[0])),
          _image(_url(photos[1])),
          _text('second'),
          _image(_url(photos[2])),
          _image(_url(photos[3])),
          _image(_url(photos[4])),
        ],
      );
      expect(tester.takeException(), isNull);
      final runs = find.byType(SentImageWrap);
      expect(runs, findsNWidgets(2));
      _expectWrapped(tester, runs.at(0), 2);
      _expectWrapped(tester, runs.at(1), 3);
      expect(_tileBytes(tester), photos);

      final first = tester.getRect(find.text('first'));
      final second = tester.getRect(find.text('second'));
      final run0 = _tileRects(tester, runs.at(0));
      final run1 = _tileRects(tester, runs.at(1));
      expect(first.bottom, lessThan(run0.first.top));
      expect(run0.last.bottom, lessThan(second.top));
      expect(second.bottom, lessThan(run1.first.top));
    });

    testWidgets('raster and gateway-path images share one run', (tester) async {
      final photos = await _photos(tester, 2);
      final files = _Files({'/out/chart.png': photos[1]});
      await _pump(
        tester,
        width: 600,
        filesClient: () => files,
        content: [
          _text('both'),
          _image(_url(photos[0])),
          _image('file:///out/chart.png'),
        ],
      );
      await tester.pumpAndSettle();
      final run = find.byType(SentImageWrap);
      expect(run, findsOneWidget);
      expect(
        find.descendant(of: run, matching: find.byType(MediaArtifactCard)),
        findsOneWidget,
      );
      _expectWrapped(tester, run, 2);
      expect(_rows(_tileRects(tester)), 1);
    });

    testWidgets('assistant images do not wrap into a run', (tester) async {
      final photos = await _photos(tester, 2);
      await _pump(
        tester,
        width: 600,
        isUser: false,
        content: [for (final p in photos) _image(_url(p))],
      );
      expect(find.byType(SentImageWrap), findsNothing);
      expect(find.byType(UserImageThumbnail), findsNothing);
      expect(find.byType(ChatInlineImageView), findsNWidgets(2));
    });
  });

  group('thumbnail behaviour', () {
    testWidgets('tapping the second of three opens that image uncropped', (
      tester,
    ) async {
      final photos = await _photos(tester, 3);
      await _pump(
        tester,
        width: 600,
        content: [_text('three'), for (final p in photos) _image(_url(p))],
      );
      await tester.tap(find.byKey(const Key('chat-inline-image-press')).at(1));
      await tester.pumpAndSettle();
      final viewer = tester.widget<Image>(
        find.byKey(const Key('media-image-viewer-image')),
      );
      expect((viewer.image as MemoryImage).bytes, photos[1]);
      expect(viewer.fit, isNot(BoxFit.cover), reason: 'uncropped');
    });

    testWidgets('long press on a tile opens the Copy pill', (tester) async {
      final photos = await _photos(tester, 2);
      await _pump(
        tester,
        width: 600,
        content: [_text('two'), for (final p in photos) _image(_url(p))],
      );
      await tester.longPress(
        find.byKey(const Key('chat-inline-image-press')).at(1),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byKey(MessageCopyPill.pillKey), findsOneWidget);
    });

    testWidgets('each image is its own labelled button', (tester) async {
      final handle = tester.ensureSemantics();
      final photos = await _photos(tester, 3);
      await _pump(
        tester,
        width: 600,
        content: [_text('three'), for (final p in photos) _image(_url(p))],
      );
      final buttons = find.semantics.byPredicate(
        (node) =>
            node.label == 'Open image' &&
            node.flagsCollection.isButton &&
            node.getSemanticsData().hasAction(SemanticsAction.tap),
      );
      expect(buttons, findsNWidgets(3));
      handle.dispose();
    });
  });
}
