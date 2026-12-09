import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/widgets/approval_notice.dart';
import 'package:hermes_android/core/theme/code_block_theme.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/code_highlight.dart';
import 'package:hermes_android/core/widgets/markdown_code_block.dart';

import 'support/l10n_test_utils.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

const _python =
    'def greet(name):\n'
    '    return f"Hello, {name}!"\n'
    '\n'
    'print(greet("Ryder"))\t  \n';

Future<List<String>> _captureClipboard(WidgetTester tester) async {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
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
  return copied;
}

Future<void> _pump(
  WidgetTester tester,
  Widget block, {
  Brightness brightness = Brightness.light,
  double width = 360,
}) async {
  await tester.pumpWidget(
    testAppWithL10n(
      Theme(
        data: hermesTheme(brightness),
        child: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: block),
          ),
        ),
      ),
    ),
  );
}

SelectableText _codeText(WidgetTester tester) => tester.widget<SelectableText>(
  find.descendant(
    of: find.byKey(const Key('markdown-code-block')),
    matching: find.byType(SelectableText),
  ),
);

TextSpan _span(WidgetTester tester) => _codeText(tester).textSpan!;

HermesCodeTheme _codeTheme(WidgetTester tester) => HermesCodeTheme.of(
  tester.element(find.byKey(const Key('markdown-code-block'))),
);

void main() {
  testWidgets('a known language is highlighted with native spans', (
    tester,
  ) async {
    await _pump(
      tester,
      const MarkdownCodeBlock(code: _python, language: 'python'),
    );

    // Parsed fence language, top left.
    expect(find.text('python'), findsOneWidget);
    final span = _span(tester);
    final code = _codeTheme(tester);
    final colors = <Color?>{};
    span.visitChildren((child) {
      colors.add(child.style?.color);
      return true;
    });
    expect(colors, contains(code.syntax['keyword']!.color));
    expect(colors, contains(code.syntax['string']!.color));
    // Display drops only the fence's closing newline; everything else is
    // the source, character for character, so selection copies it intact.
    expect(span.toPlainText(), _python.substring(0, _python.length - 1));
  });

  testWidgets('copy puts the exact source on the clipboard', (tester) async {
    final copied = await _captureClipboard(tester);
    await _pump(
      tester,
      const MarkdownCodeBlock(code: _python, language: 'python'),
    );

    await tester.tap(find.byTooltip('Copy code'));
    await tester.pump();
    expect(copied, [_python]);
    // The glyph confirms the copy in place, then returns.
    expect(find.byIcon(HermesIcons.check), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.byIcon(HermesIcons.check), findsNothing);
  });

  testWidgets('copy confirms to screen readers once, in a live region', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final copied = await _captureClipboard(tester);
    await _pump(
      tester,
      const MarkdownCodeBlock(code: _python, language: 'python'),
    );

    SemanticsData copyNode() =>
        tester.getSemantics(find.byTooltip('Copy code')).getSemanticsData();
    SemanticsData confirmNode() =>
        tester.getSemantics(find.byTooltip('Code copied')).getSemanticsData();

    // At rest: a pressable button named by its action, not a live region,
    // so nothing is announced on its own.
    var data = copyNode();
    expect(data.label, 'Copy code');
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isLiveRegion, isFalse);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(find.bySemanticsLabel('Code copied'), findsNothing);

    // TalkBack's double tap dispatches the node's tap action.
    final node = tester.getSemantics(find.byTooltip('Copy code'));
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pump();
    expect(copied, [_python]);

    // The same node now carries the localized confirmation as a polite live
    // region: Android announces a live region when its label changes.
    data = confirmNode();
    expect(data.label, 'Code copied');
    expect(data.flagsCollection.isLiveRegion, isTrue);
    expect(data.flagsCollection.isButton, isTrue);
    expect(find.bySemanticsLabel('Code copied'), findsOneWidget);
    expect(find.byKey(ApprovalNoticeHost.toastKey), findsNothing);

    // Returning to rest drops the live region in the same update as the
    // label, so "Copy code" is not announced again.
    await tester.pump(const Duration(seconds: 3));
    data = copyNode();
    expect(data.label, 'Copy code');
    expect(data.flagsCollection.isLiveRegion, isFalse);
    semantics.dispose();
  });

  testWidgets('the confirmation is localized', (tester) async {
    final semantics = tester.ensureSemantics();
    await _captureClipboard(tester);
    await tester.pumpWidget(
      testAppWithL10n(
        Theme(
          data: hermesTheme(Brightness.light),
          child: const Scaffold(
            body: MarkdownCodeBlock(code: 'x = 1\n', language: 'python'),
          ),
        ),
        locale: const Locale('de'),
      ),
    );

    await tester.tap(find.byTooltip('Code kopieren'));
    await tester.pump();
    final data = tester
        .getSemantics(find.byTooltip('Code kopiert'))
        .getSemanticsData();
    expect(data.label, 'Code kopiert');
    expect(data.flagsCollection.isLiveRegion, isTrue);
    await tester.pump(const Duration(seconds: 3));
    semantics.dispose();
  });

  testWidgets('an unknown language keeps its label and renders plain', (
    tester,
  ) async {
    final copied = await _captureClipboard(tester);
    const source = 'qapla\'  batlh\n\ttlhIngan\n';
    await _pump(
      tester,
      const MarkdownCodeBlock(code: source, language: 'klingon'),
    );

    expect(find.text('klingon'), findsOneWidget);
    final span = _span(tester);
    expect(span.toPlainText(), source.substring(0, source.length - 1));
    final styled = <Color?>{};
    span.visitChildren((child) {
      if (child is TextSpan && child.style?.color != null) {
        styled.add(child.style!.color);
      }
      return true;
    });
    expect(styled.difference({_codeTheme(tester).foreground}), isEmpty);

    await tester.tap(find.byTooltip('Copy code'));
    await tester.pump();
    expect(copied, [source]);
  });

  testWidgets('an unlabeled block shows no label, only the copy glyph', (
    tester,
  ) async {
    await _pump(tester, const MarkdownCodeBlock(code: 'just text\n'));

    expect(find.text('code'), findsNothing);
    expect(find.byTooltip('Copy code'), findsOneWidget);
    expect(find.byTooltip('Wrap lines'), findsNothing);
  });

  testWidgets('chat blocks drop the permanent wrap control', (tester) async {
    await _pump(
      tester,
      const MarkdownCodeBlock(code: _python, language: 'python'),
    );
    expect(find.byTooltip('Wrap lines'), findsNothing);
    expect(find.byTooltip('Scroll horizontally'), findsNothing);
  });

  testWidgets('a long line scrolls sideways at phone width, no overflow', (
    tester,
  ) async {
    final line = 'x = "${'a' * 400}"\n';
    await _pump(
      tester,
      MarkdownCodeBlock(code: line, language: 'python'),
      width: 320,
    );

    expect(tester.takeException(), isNull);
    final block = tester.getRect(find.byKey(const Key('markdown-code-block')));
    expect(block.width, 320);
    final scroll = find.descendant(
      of: find.byKey(const Key('markdown-code-block')),
      matching: find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
    );
    expect(scroll, findsOneWidget);
    expect(
      tester.getSize(find.byType(SelectableText)).width,
      greaterThan(block.width),
    );
  });

  testWidgets('an unlabeled long line never runs under the copy glyph', (
    tester,
  ) async {
    await _pump(tester, MarkdownCodeBlock(code: '${'b' * 300}\n'), width: 320);
    expect(tester.takeException(), isNull);
    final viewport = tester.getRect(
      find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
    );
    final copy = tester.getRect(find.byTooltip('Copy code'));
    expect(viewport.right, lessThanOrEqualTo(copy.left));
  });

  testWidgets('tool and A2UI blocks keep the explicit wrap toggle', (
    tester,
  ) async {
    await _pump(
      tester,
      const MarkdownCodeBlock(
        code: 'one very long line of tool output\n',
        language: 'text',
        wrapToggle: true,
        controlSize: 48,
      ),
    );
    Finder horizontal() => find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    expect(horizontal(), findsOneWidget);
    expect(tester.getSize(find.byTooltip('Wrap lines')).width, 48);

    await tester.tap(find.byTooltip('Wrap lines'));
    await tester.pump();
    expect(horizontal(), findsNothing);
    await tester.tap(find.byTooltip('Scroll horizontally'));
    await tester.pump();
    expect(horizontal(), findsOneWidget);
  });

  testWidgets('initialWrap starts wrapped', (tester) async {
    await _pump(
      tester,
      const MarkdownCodeBlock(
        code: 'abc\n',
        initialWrap: true,
        wrapToggle: true,
      ),
    );
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
      findsNothing,
    );
  });

  testWidgets('the slab follows light, dark and pure black themes', (
    tester,
  ) async {
    Color slab() {
      final box = tester.widget<Container>(
        find.byKey(const Key('markdown-code-block')),
      );
      return (box.decoration! as BoxDecoration).color!;
    }

    await _pump(tester, const MarkdownCodeBlock(code: 'a\n'));
    final light = slab();
    await _pump(
      tester,
      const MarkdownCodeBlock(code: 'a\n'),
      brightness: Brightness.dark,
    );
    final dark = slab();
    await tester.pumpWidget(
      testAppWithL10n(
        Theme(
          data: hermesTheme(
            Brightness.dark,
            colorScheme: hermesColorScheme(Brightness.dark, pureBlack: true),
          ),
          child: const Scaffold(body: MarkdownCodeBlock(code: 'a\n')),
        ),
      ),
    );
    final black = slab();
    expect({light, dark, black}, hasLength(3));
    expect(
      black,
      HermesCodeTheme.fromScheme(
        hermesColorScheme(Brightness.dark, pureBlack: true),
      ).background,
    );
  });

  testWidgets('rebuilds reuse the parsed tokens', (tester) async {
    await _pump(
      tester,
      const MarkdownCodeBlock(code: _python, language: 'python'),
    );
    final parses = debugCodeHighlightParseCount;
    // A theme change restyles without parsing again.
    await _pump(
      tester,
      const MarkdownCodeBlock(code: _python, language: 'python'),
      brightness: Brightness.dark,
    );
    expect(debugCodeHighlightParseCount, parses);
    // New source parses once.
    await _pump(
      tester,
      const MarkdownCodeBlock(code: 'x = 2\n', language: 'python'),
    );
    expect(debugCodeHighlightParseCount, parses + 1);
  });

  test('splitMarkdownCodeBlocks keeps exact fence content and language', () {
    final blocks = splitMarkdownCodeBlocks(
      'before\n```python\n  a\t\n\nb\n```\nafter ```\nplain\n```',
    );
    expect(blocks, hasLength(4));
    final first = blocks[1] as MarkdownCodeBlock;
    expect(first.language, 'python');
    expect(first.code, '  a\t\n\nb\n');
    final second = blocks[3] as MarkdownCodeBlock;
    expect(second.language, isNull);
    expect(second.code, 'plain\n');
  });
}
