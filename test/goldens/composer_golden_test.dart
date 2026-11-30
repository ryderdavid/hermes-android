import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hermes_android/core/utils/reply_quote.dart';

import '../support/composer_harness.dart';
import 'golden_harness.dart';

void main() {
  final states = <String, ComposerHost Function()>{
    'idle': ComposerHost.new,
    'typing': () => ComposerHost(text: 'Summarise the build log'),
    'multiline': () => ComposerHost(
      text: List.generate(
        4,
        (i) => 'Step ${i + 1}: check the deploy',
      ).join('\n'),
    ),
    'streaming': () => ComposerHost(text: '')..streaming = true,
    'attachments': () => ComposerHost(
      text: 'What changed between these?',
      attachments: [ComposerHost.photo(0), ComposerHost.photo(1)],
    ),
    // Mock v4: the quote above the draft, a straight bar inset inside it.
    'reply_quote': () => ComposerHost(
      text: 'Can you show me an example of that?',
      replyQuote: const ReplyQuote(
        text:
            'The fade stops above the navigation buttons, so the last line '
            'is still readable when you reach the bottom.',
      ),
    ),
  };

  for (final variant in goldenMatrix) {
    for (final entry in states.entries) {
      testWidgets('composer ${entry.key} ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          // ChatScreen always passes the chat's model and effort.
          ComposerScaffold(
            host: entry.value()
              ..modelLabel = 'fable-5.2'
              ..effortLabel = 'Medium',
          ),
          variant: variant,
          size: const Size(412, 420),
          settle: entry.key != 'streaming',
        );
        await matchGolden(tester, 'composer/${entry.key}_${variant.name}.png');
      });
    }
  }
}
