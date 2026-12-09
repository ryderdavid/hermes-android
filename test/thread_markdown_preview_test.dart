import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/thread_cards.dart';
import 'package:hermes_android/core/widgets/thread_markdown.dart';

/// Sentences of ordinary prose, [count] of them, joined by spaces.
String _prose(int count) => [
  for (var i = 0; i < count; i++) 'Sentence $i of the worker report is here.',
].join(' ');

void _expectWellFormed(String head) {
  // Every opener has its closer: an even number of each delimiter.
  expect('`'.allMatches(head).length.isEven, isTrue, reason: head);
  expect('**'.allMatches(head).length.isEven, isTrue, reason: head);
  expect(head, isNot(endsWith('[')));
}

void main() {
  group('threadMarkdownPreview', () {
    test('a source within the budget comes back unchanged', () {
      const source =
          'Done: **2** files.\n\n- `a.dart`\n- `b.dart`\n\n```\ncode\n```';
      final preview = threadMarkdownPreview(
        source,
        maxChars: 512,
        maxLines: 64,
      );
      expect(preview.truncated, isFalse);
      expect(identical(preview.source, source), isTrue);
    });

    test('only the head is read: the tail past the budget does not matter', () {
      final head = [for (var i = 0; i < 40; i++) 'Paragraph $i.'].join('\n\n');
      final a = threadMarkdownPreview(
        '$head${'x' * 110000}',
        maxChars: 300,
        maxLines: 64,
      );
      final b = threadMarkdownPreview(
        '$head${'**`[' * 300000}',
        maxChars: 300,
        maxLines: 64,
      );
      expect(a.truncated, isTrue);
      expect(a.source, b.source);
      expect(a.source.length, lessThanOrEqualTo(300));
    });

    test('a cut prefers the last block boundary in the budget', () {
      final source = [
        for (var i = 0; i < 30; i++) 'Paragraph $i has **bold** text.',
      ].join('\n\n');
      final preview = threadMarkdownPreview(
        source,
        maxChars: 400,
        maxLines: 64,
      );
      expect(preview.truncated, isTrue);
      // A whole number of paragraphs, untouched.
      expect(source.startsWith(preview.source), isTrue);
      expect(preview.source, endsWith('**bold** text.'));
      expect(preview.source.length, greaterThan(200));
      expect(preview.source.length, lessThanOrEqualTo(400));
    });

    test('the non-blank line budget bounds a list of short lines', () {
      final source = [for (var i = 0; i < 500; i++) '- item $i'].join('\n');
      final preview = threadMarkdownPreview(
        source,
        maxChars: 100000,
        maxLines: 64,
      );
      expect(preview.truncated, isTrue);
      expect(preview.source.split('\n'), hasLength(64));
      expect(preview.source, endsWith('- item 63'));
    });

    for (final (name, open, close) in [
      ('backtick', '```dart', '```'),
      ('tilde', '~~~~', '~~~~'),
    ]) {
      test('an open $name fence at the cut is closed', () {
        final source = [
          'Intro.',
          '',
          open,
          for (var i = 0; i < 200; i++) 'final v$i = $i;',
          close,
          '',
          'After.',
        ].join('\n');
        final preview = threadMarkdownPreview(
          source,
          maxChars: 600,
          maxLines: 64,
        );
        expect(preview.truncated, isTrue);
        final lines = preview.source.split('\n');
        expect(lines.last, close);
        // Whole code lines only, then the closer.
        expect(
          lines[lines.length - 2],
          matches(RegExp(r'^final v\d+ = \d+;$')),
        );
        expect(
          preview.source.length,
          lessThanOrEqualTo(600 + close.length + 1),
        );
      });
    }

    test('one giant bold paragraph is cut at a space and closed', () {
      final source = '**${_prose(3000)}**';
      final preview = threadMarkdownPreview(
        source,
        maxChars: 1000,
        maxLines: 64,
      );
      expect(preview.truncated, isTrue);
      expect(preview.source, startsWith('**Sentence 0'));
      expect(preview.source, endsWith('**'));
      expect(preview.source, isNot(endsWith(' **')));
      expect(preview.source.length, lessThanOrEqualTo(1002));
      expect(preview.source.length, greaterThan(500));
      _expectWellFormed(preview.source);
    });

    test('nested emphasis and an open code span close innermost first', () {
      final source = 'Lead **bold _em `code ${_prose(500)}` end_ done**';
      final preview = threadMarkdownPreview(
        source,
        maxChars: 600,
        maxLines: 64,
      );
      expect(preview.source, endsWith('`_**'));
      _expectWellFormed(preview.source);
    });

    test('a link left open at the cut is dropped', () {
      final words = _prose(12);
      final source =
          '$words see [the log](https://example.com/${'a' * 400}) more';
      final preview = threadMarkdownPreview(
        source,
        maxChars: words.length + 60,
        maxLines: 64,
      );
      expect(preview.truncated, isTrue);
      expect(preview.source, '$words see');
    });

    test('snake_case, list markers and rules add no closers', () {
      final source = [
        '* item with snake_case_name and 2 * 3',
        '***',
        _prose(100),
      ].join('\n');
      final preview = threadMarkdownPreview(
        source,
        maxChars: 300,
        maxLines: 64,
      );
      expect(source.startsWith(preview.source), isTrue);
    });

    group('a reference defined beyond the cut', () {
      String longTail() => List.filled(200, _prose(1)).join('\n\n');

      test('shows its plain label, only in a cut preview', () {
        final source =
            'See [the audit **log**][audit] and ![chart][img] now.\n\n'
            '${longTail()}\n\n'
            '[audit]: https://example.invalid/audit\n'
            '[img]: https://example.invalid/chart.png';
        final preview = threadMarkdownPreview(
          source,
          maxChars: 600,
          maxLines: 64,
        );
        expect(preview.truncated, isTrue);
        expect(
          preview.source,
          startsWith('See the audit **log** and chart now.'),
        );
        // A source that fits is never rewritten.
        const whole = 'See [the log][audit].\n\n[audit]: https://x.invalid';
        expect(
          threadMarkdownPreview(whole, maxChars: 600, maxLines: 64).source,
          whole,
        );
      });

      test('a reference defined in the head still resolves', () {
        final source =
            'See [the log][Audit  Log] and [docs][].\n\n'
            '[audit log]: https://example.invalid/audit\n'
            '[docs]: https://example.invalid/docs\n\n'
            '${longTail()}';
        final preview = threadMarkdownPreview(
          source,
          maxChars: 600,
          maxLines: 64,
        );
        expect(preview.truncated, isTrue);
        expect(
          preview.source,
          startsWith('See [the log][Audit  Log] and [docs][].'),
        );
      });

      test('code, escapes, inline links and shortcuts are left alone', () {
        const head =
            'Run `a[0][i]` with \\[x\\][y], [inline](https://e.invalid) '
            'and [shortcut] [x][]\n\n'
            '```\nlist[a][b]\n```\n\n'
            '    grid[r][c]\n\n'
            'Then [collapsed][].';
        expect(
          inertUnresolvedReferences(head),
          'Run `a[0][i]` with \\[x\\][y], [inline](https://e.invalid) '
          'and [shortcut] x\n\n'
          '```\nlist[a][b]\n```\n\n'
          '    grid[r][c]\n\n'
          'Then collapsed.',
        );
      });

      test('the rewrite is bounded by the head', () {
        final head = '[${'[' * 4000}${'a][b' * 2000}';
        final watch = Stopwatch()..start();
        inertUnresolvedReferences(head);
        expect(watch.elapsedMilliseconds, lessThan(2000));
      });
    });

    test('a giant line without spaces never splits a surrogate pair', () {
      final source = '\u{1F600}' * 5000;
      final preview = threadMarkdownPreview(
        source,
        maxChars: 1001,
        maxLines: 64,
      );
      expect(preview.truncated, isTrue);
      final last = preview.source.codeUnitAt(preview.source.length - 1);
      expect(last >= 0xD800 && last <= 0xDBFF, isFalse);
      expect(preview.source.length, 1000);
    });

    test('the budget scales with width and text size', () {
      final phone = threadMarkdownPreviewChars(
        width: 412,
        fontSize: 14,
        maxLines: 16,
      );
      expect(phone, inInclusiveRange(2000, 4000));
      expect(
        threadMarkdownPreviewChars(width: 412, fontSize: 28, maxLines: 16),
        lessThan(phone),
      );
      expect(
        threadMarkdownPreviewChars(width: 0, fontSize: 14, maxLines: 16),
        512,
      );
    });
  });

  group('the report card preview', () {
    Future<void> pump(WidgetTester tester, String summary, {String? id}) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 1600);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: hermesTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: ListView(
              children: [
                ThreadReportCard(
                  initiallyOpen: true,
                  report: ThreadReportAnnotation(
                    entries: [
                      ThreadReportEntry(
                        subagentId: id,
                        goal: 'Audit',
                        status: 'completed',
                        toolCount: 3,
                        durationSeconds: 9,
                        summary: summary,
                      ),
                    ],
                  ),
                  onOpenThread: (_) {},
                  onContinue: (_, _) {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
    }

    String rendered(WidgetTester tester) => [
      for (final rich in tester.widgetList<RichText>(
        find.descendant(
          of: find.byKey(const Key('thread-report-summary')),
          matching: find.byType(RichText),
        ),
      ))
        rich.text.toPlainText(),
    ].join('\n');

    String parsed(WidgetTester tester) => tester
        .widget<MarkdownBody>(
          find.descendant(
            of: find.byKey(const Key('thread-report-summary')),
            matching: find.byType(MarkdownBody),
          ),
        )
        .data;

    final giants = {
      'bold paragraph': '**${_prose(2700)}**',
      'code span paragraph': '`${_prose(2700)}`',
      'open fence': '```\n${'const x = 1;\n' * 9000}```',
      'single line fence': '```json\n${'{"k":1},' * 14000}\n```',
      'list': [for (var i = 0; i < 3500; i++) '- **Step $i:** ran `check_$i`.']
          .join('\n'),
    };
    for (final MapEntry(key: name, value: summary) in giants.entries) {
      testWidgets('a ~110 KB $name is parsed from a bounded head', (
        tester,
      ) async {
        expect(summary.length, greaterThan(100000));
        await pump(tester, summary, id: 'w1');
        expect(tester.takeException(), isNull);

        final budget = threadMarkdownPreviewChars(
          width: 412,
          fontSize: 14,
          maxLines: 16,
        );
        expect(parsed(tester).length, lessThanOrEqualTo(budget + 8));
        final text = rendered(tester);
        expect(text.length, lessThanOrEqualTo(budget));
        expect(text, isNot(contains('**')));
        expect(text, isNot(contains('`')));
        final box = tester.renderObject<RenderThreadMarkdownBound>(
          find.byKey(const Key('thread-report-summary')),
        );
        expect(box.truncated, isTrue);
        expect(box.fades, isTrue);
        // Metadata and actions are untouched.
        expect(find.text('Audit'), findsOneWidget);
        expect(find.byKey(const Key('thread-report-meta')), findsOneWidget);
        expect(find.byKey(const Key('thread-report-open')), findsOneWidget);
        expect(find.byKey(const Key('thread-report-continue')), findsOneWidget);
      });
    }

    testWidgets('a normal summary is parsed whole and not marked cut', (
      tester,
    ) async {
      const summary = 'Done: **2** files, `ok`.\n\n- one\n- two';
      await pump(tester, summary, id: 'w1');
      expect(parsed(tester), summary);
      final box = tester.renderObject<RenderThreadMarkdownBound>(
        find.byKey(const Key('thread-report-summary')),
      );
      expect((box.truncated, box.overflows, box.fades), (false, false, false));
    });

    group('Select all', () {
      String? copied;
      setUp(() => copied = null);

      Future<void> selectAllAndCopy(WidgetTester tester) async {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String?;
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        final region = tester.state<SelectableRegionState>(
          find.byType(SelectableRegion),
        );
        region.selectAll(SelectionChangedCause.toolbar);
        await tester.pump();
        // The toolbar Copy button calls this.
        // ignore: deprecated_member_use
        region.copySelection(SelectionChangedCause.toolbar);
        await tester.pump();
      }

      testWidgets('copies the whole of a cut report without a thread', (
        tester,
      ) async {
        final summary = [
          for (var i = 0; i < 400; i++) '- **Step $i:** ran `check_$i`.',
        ].join('\n');
        await pump(tester, summary);
        expect(find.byKey(const Key('thread-report-open')), findsNothing);
        expect(parsed(tester).length, lessThan(summary.length));

        await selectAllAndCopy(tester);
        expect(copied, summary);
      });

      testWidgets('copies the rendered text of a short report as before', (
        tester,
      ) async {
        await pump(tester, 'Done: **2** files, `ok`.');
        await selectAllAndCopy(tester);
        expect(copied, 'Done: 2 files, ok.');
      });
    });
  });

  group('ThreadMarkdownBound composites on its own', () {
    final long = [for (var i = 0; i < 40; i++) 'Line $i.'].join('\n');

    // No SelectionArea and no repaint boundary of its own: only the
    // bound's own compositing bit can make the ClipRect use a layer.
    Widget app(String data) => MaterialApp(
      home: Scaffold(
        body: Column(
          children: [ClipRect(child: ThreadMarkdown(data: data, maxLines: 4))],
        ),
      ),
    );

    RenderThreadMarkdownBound bound(WidgetTester tester) =>
        tester.renderObject(find.byType(ThreadMarkdownBound));
    RenderClipRect clip(WidgetTester tester) =>
        tester.renderObject(find.byType(ClipRect).first);
    int masks(WidgetTester tester) =>
        tester.layers.whereType<ShaderMaskLayer>().length;

    testWidgets('composites only while the content overflows', (tester) async {
      await tester.pumpWidget(app('Short.'));
      expect(find.byType(SelectionArea), findsNothing);
      expect(bound(tester).fades, isFalse);
      expect(bound(tester).needsCompositing, isFalse);
      expect(clip(tester).needsCompositing, isFalse);
      expect(masks(tester), 0);

      await tester.pumpWidget(app(long));
      expect(bound(tester).overflows, isTrue);
      expect(bound(tester).needsCompositing, isTrue);
      // The ancestor clip now pushes a layer that bounds the mask.
      expect(clip(tester).needsCompositing, isTrue);
      expect(masks(tester), 1);
      final mask = tester.layers.whereType<ShaderMaskLayer>().single;
      expect(mask.blendMode, BlendMode.dstIn);
      expect(mask.maskRect!.size, bound(tester).size);

      await tester.pumpWidget(app('Short again.'));
      expect(bound(tester).needsCompositing, isFalse);
      expect(clip(tester).needsCompositing, isFalse);
      expect(masks(tester), 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a truncated child that fits still fades', (tester) async {
      Widget boundApp(bool truncated) => MaterialApp(
        home: Column(
          children: [
            ClipRect(
              child: ThreadMarkdownBound(
                maxHeight: 200,
                fadeExtent: 20,
                maskColor: Colors.black,
                truncated: truncated,
                child: const SizedBox(height: 50, width: 100),
              ),
            ),
          ],
        ),
      );
      await tester.pumpWidget(boundApp(true));
      expect(bound(tester).overflows, isFalse);
      expect(bound(tester).needsCompositing, isTrue);
      expect(clip(tester).needsCompositing, isTrue);
      expect(masks(tester), 1);

      await tester.pumpWidget(boundApp(false));
      expect(bound(tester).needsCompositing, isFalse);
      expect(clip(tester).needsCompositing, isFalse);
      expect(masks(tester), 0);
    });

    testWidgets('the fade really fades the clipped bottom', (tester) async {
      const key = Key('capture');
      Widget boundApp(double childHeight) => MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: key,
            child: ThreadMarkdownBound(
              maxHeight: 100,
              fadeExtent: 40,
              maskColor: Colors.black,
              child: SizedBox(
                width: 20,
                height: childHeight,
                child: const ColoredBox(color: Color(0xFF000000)),
              ),
            ),
          ),
        ),
      );

      Future<List<int>> alphas() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(key),
        );
        final image = await tester.runAsync(() => boundary.toImage());
        final bytes = await tester.runAsync(image!.toByteData);
        final rows = [5, 70, 99];
        return [
          for (final y in rows) bytes!.getUint8((y * image.width + 10) * 4 + 3),
        ];
      }

      await tester.pumpWidget(boundApp(300));
      final faded = await alphas();
      expect(faded[0], 255);
      expect(faded[1], inExclusiveRange(40, 230));
      expect(faded[2], lessThan(20));

      await tester.pumpWidget(boundApp(60));
      expect(bound(tester).fades, isFalse);
    });
  });
}
