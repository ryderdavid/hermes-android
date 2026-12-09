import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/approval_code_view.dart';

import 'support/approval_code_corpus.dart';
import 'support/l10n_test_utils.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

const _pythonCommand =
    "\n  python3 - <<'PY'\n${pythonMockOriginal}PY\necho done  \n\n";
const _rCommand = "Rscript - <<'EOF'\n${rMockOriginal}EOF\n";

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

/// Pumps the view inside a vertical transcript-like list on a phone-wide
/// card, as the approval card will host it.
Future<void> _pump(
  WidgetTester tester,
  String source, {
  String? languageHint,
  Brightness brightness = Brightness.light,
  double width = 360,
}) async {
  await tester.pumpWidget(
    testAppWithL10n(
      Theme(
        data: hermesTheme(brightness),
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: ListView(
                key: const Key('transcript'),
                padding: const EdgeInsets.all(16),
                children: [
                  ApprovalCodeView(source: source, languageHint: languageHint),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _originalText(WidgetTester tester) => tester
    .widget<SelectableText>(find.byKey(const Key('approval-code-original')))
    .textSpan!
    .toPlainText();

String _formattedText(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const Key('approval-code-formatted')))
    .textSpan!
    .toPlainText();

/// The outermost scrollable inside [key] (the widget's own one, before any
/// nested text-field scrollables).
ScrollableState _scrollable(WidgetTester tester, Key key) =>
    tester.state<ScrollableState>(
      find
          .descendant(of: find.byKey(key), matching: find.byType(Scrollable))
          .first,
    );

/// A card width whose code area holds exactly 40 test-font columns, the
/// width the approved mocks were drawn for (13 px glyphs; 16 px list
/// padding and 12 px code inset on each side).
const double _fortyColumnWidth = 40 * 13 + 2 * 16 + 2 * 12;

void main() {
  testWidgets('Python heredoc: formatted by default, wrapper verbatim', (
    tester,
  ) async {
    await _pump(tester, _pythonCommand);

    expect(find.text('Python formatted'), findsOneWidget);
    expect(find.text('Original'), findsOneWidget);
    expect(find.text('Python'), findsOneWidget);
    expect(find.text('Copy original'), findsOneWidget);

    final formatted = _formattedText(tester);
    expect(formatted, isNot(_pythonCommand));
    expect(formatted, startsWith("\n  python3 - <<'PY'\nimport csv\n"));
    expect(formatted, endsWith('PY\necho done  \n\n'));
    // Breaks only inside brackets, as in the approved mock.
    expect(formatted, contains('counts[\n'));
    expect(formatted, contains('writer.writerow([\n'));
    // The card offers no soft-wrap control.
    expect(find.byIcon(HermesIcons.wrapText), findsNothing);

    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('approval-code-formatted')), findsNothing);
    expect(_originalText(tester), _pythonCommand);
  });

  testWidgets('Copy original copies the received string byte for byte', (
    tester,
  ) async {
    final copied = await _captureClipboard(tester);
    await _pump(tester, _pythonCommand);
    expect(find.byKey(const Key('approval-code-formatted')), findsOneWidget);

    await tester.tap(find.byKey(const Key('approval-code-copy')));
    await tester.pump();
    expect(copied, [_pythonCommand]);
    expect(find.text('Copied'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Copy original'), findsOneWidget);

    // Same from the Original view.
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('approval-code-copy')));
    await tester.pump();
    expect(copied, [_pythonCommand, _pythonCommand]);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('R script through Rscript breaks aggregate inside its parens', (
    tester,
  ) async {
    await _pump(tester, _rCommand);
    expect(find.text('R formatted'), findsOneWidget);
    expect(find.text('R'), findsOneWidget);
    final formatted = _formattedText(tester);
    expect(formatted, startsWith("Rscript - <<'EOF'\n"));
    expect(formatted, contains('aggregate(\n'));
    expect(formatted, contains('mpg ~ cyl,\n'));
    expect(formatted, endsWith('EOF\n'));

    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    expect(_originalText(tester), _rCommand);
  });

  testWidgets(
    'long shell line: Original only, scrolls inside the block, not the card',
    (tester) async {
      final command =
          'find /var/log -type f -name "*.log" -mtime +30 '
          '-exec gzip -9 {} \\; ${'-print ' * 20}| tee /tmp/compressed.txt';
      expect(command.length, greaterThan(200));
      await _pump(tester, command);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('approval-code-mode')), findsNothing);
      expect(find.byKey(const Key('approval-code-formatted')), findsNothing);
      expect(find.text('Shell'), findsOneWidget);
      expect(_originalText(tester), command);

      final block = _scrollable(tester, const Key('approval-code-scroll'));
      expect(block.position.axis, Axis.horizontal);
      expect(block.position.maxScrollExtent, greaterThan(0));

      // The block stays inside the card; the transcript only scrolls
      // vertically and nothing else scrolls sideways.
      final blockBox = tester.getRect(
        find.byKey(const Key('approval-code-block')),
      );
      final transcript = tester.getRect(find.byKey(const Key('transcript')));
      expect(blockBox.left, greaterThanOrEqualTo(transcript.left));
      expect(blockBox.right, lessThanOrEqualTo(transcript.right));
      final sideways = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .where(
            (s) =>
                s.position.axis == Axis.horizontal &&
                s.position.maxScrollExtent > 0,
          )
          .toList();
      expect(sideways, [block]);
      expect(
        _scrollable(tester, const Key('transcript')).position.axis,
        Axis.vertical,
      );

      // Readable size: the regular code size, not shrunk to fit.
      final style = tester
          .widget<SelectableText>(
            find.byKey(const Key('approval-code-original')),
          )
          .textSpan!
          .style!;
      expect(style.fontSize, 13);
    },
  );

  testWidgets('an over-limit command shows complete plain text', (
    tester,
  ) async {
    final copied = await _captureClipboard(tester);
    final body = List.generate(1200, (i) => 'value_$i = call($i, $i)\n').join();
    final command = "python3 - <<'PY'\n${body}PY\n";
    expect(command.length, greaterThan(16000));
    await _pump(tester, command);

    expect(find.byKey(const Key('approval-code-mode')), findsNothing);
    final span = tester
        .widget<SelectableText>(find.byKey(const Key('approval-code-original')))
        .textSpan!;
    expect(span.toPlainText(), command);
    // Plain: one run of text, no highlight styles.
    expect(span.children, hasLength(1));
    expect((span.children!.single as TextSpan).style, isNull);

    await tester.tap(find.byKey(const Key('approval-code-copy')));
    await tester.pump();
    expect(copied, [command]);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('unverifiable or ambiguous scripts offer Original only', (
    tester,
  ) async {
    for (final command in [
      // Tabs inside the script.
      "python3 - <<'PY'\ndef f():\n\treturn call(alpha, beta, gamma, delta)\nPY\n",
      // Unquoted heredoc: the shell expands it.
      'python3 - <<PY\nprint(call(alpha, beta, gamma, delta, epsilon, z))\nPY\n',
      // Expansion inside -c.
      'python3 -c "print(call(\$alpha, beta, gamma, delta, epsilon, zeta))"',
    ]) {
      await _pump(tester, command);
      expect(
        find.byKey(const Key('approval-code-mode')),
        findsNothing,
        reason: command,
      );
      expect(_originalText(tester), command);
    }
  });

  testWidgets('a language hint formats a whole-command script', (tester) async {
    await _pump(
      tester,
      rMockOriginal,
      languageHint: 'r',
      width: _fortyColumnWidth,
    );
    expect(find.text('R formatted'), findsOneWidget);
    expect(_formattedText(tester), rMockFormatted);
  });

  testWidgets('at 40 columns the Python view matches the approved mock', (
    tester,
  ) async {
    await _pump(tester, _pythonCommand, width: _fortyColumnWidth);
    expect(
      _formattedText(tester),
      "\n  python3 - <<'PY'\n${pythonMockFormatted}PY\necho done  \n\n",
    );
  });

  testWidgets('dark theme and a narrow width render without overflow', (
    tester,
  ) async {
    await _pump(
      tester,
      _pythonCommand,
      brightness: Brightness.dark,
      width: 320,
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('approval-code-formatted')), findsOneWidget);
  });
}
