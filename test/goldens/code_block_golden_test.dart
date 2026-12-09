import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';

import 'golden_harness.dart';

/// Fenced code in an assistant reply, drawn by the real chat bubble: a
/// labeled, highlighted block, an unlabeled plain block, and a long line
/// that must scroll sideways instead of wrapping at phone width.
const _reply =
    "Here's a Python code block:\n"
    '\n'
    '```python\n'
    'def greet(name):\n'
    '    return f"Hello, {name}!"\n'
    '\n'
    'print(greet("Ryder"))  # say hi\n'
    '```\n'
    '\n'
    'And the shell output, with no language:\n'
    '\n'
    '```\n'
    'Hello, Ryder! This line is deliberately long so it runs past the phone '
    'width and scrolls.\n'
    '```\n';

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('code blocks in a reply (${variant.name})', (tester) async {
      await pumpGolden(
        tester,
        Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: const [MessageBubble(content: _reply, isUser: false)],
            ),
          ),
        ),
        variant: variant,
        size: const Size(412, 560),
      );
      await matchGolden(tester, 'code_blocks/code_blocks_${variant.name}.png');
    });
  }
}
