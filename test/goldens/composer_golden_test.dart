import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hermes_android/core/utils/reply_quote.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';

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
        // These are the expanded composer, which must stay unchanged
        // (chat-review-and-compose D7): focus the field, as a user does.
        // Attachments and a reply quote keep it expanded on their own.
        if (find
            .byKey(ComposerTextField.foldedPreviewKey)
            .evaluate()
            .isNotEmpty) {
          await expandComposer(tester);
          await tester.pump(const Duration(milliseconds: 300));
        }
        await matchGolden(tester, 'composer/${entry.key}_${variant.name}.png');
      });
    }
  }

  // The folded idle composer (D7): one row of attach, the field at one line,
  // then Stop while a turn runs, dictation and Send/Steer; no model pill.
  final folded = <String, ComposerHost Function()>{
    'folded_idle': ComposerHost.new,
    'folded_draft': () => ComposerHost(
      text: 'Summarise the build log and list every failing step\nThen stop',
    ),
    'folded_streaming': () => ComposerHost()..streaming = true,
  };
  for (final variant in goldenMatrix) {
    for (final entry in folded.entries) {
      testWidgets('composer ${entry.key} ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          ComposerScaffold(
            host: entry.value()
              ..modelLabel = 'fable-5.2'
              ..effortLabel = 'Medium',
          ),
          variant: variant,
          size: const Size(412, 420),
          settle: entry.key != 'folded_streaming',
        );
        expect(find.byKey(ComposerTextField.foldedPreviewKey), findsOneWidget);
        await matchGolden(tester, 'composer/${entry.key}_${variant.name}.png');
      });
    }
  }
}
