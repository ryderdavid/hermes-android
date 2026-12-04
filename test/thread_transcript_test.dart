import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/utils/thread_transcript.dart';

/// The reasoning steps a transcript's display items draw.
List<ChatActivityStep> _reasoningSteps(ThreadTranscript transcript) => [
  for (final item in transcript.displayItems(running: true))
    if (item is ChatActivityStep && item.isReasoning) item,
];

void main() {
  group('a worker\'s opening sentence shows once, as the message', () {
    test('a live tail drops the reasoning that the next line says', () {
      final transcript = ThreadTranscript.fromTail(
        ThreadTailLine.parseAll(
          '12:45:46 user | kickoff: Add a copy popup\n'
          '12:45:49 think | I\'m going to load the relevant skills first.\n'
          '12:45:49 assistant | I\'ll load the relevant skills, then set up '
          'the worktree.\n'
          '12:45:50 tool | -> skill_view(name=hermes-android)\n',
        ),
      );
      expect(_reasoningSteps(transcript), isEmpty);
      expect(
        transcript.messages.where((m) => m['role'] == 'assistant'),
        hasLength(1),
      );
    });

    test('reasoning that leads to a tool call, not a sentence, stays', () {
      final transcript = ThreadTranscript.fromTail(
        ThreadTailLine.parseAll(
          '12:45:46 user | kickoff: Add a copy popup\n'
          '12:45:49 think | Checking which branch is current.\n'
          '12:45:50 tool | -> terminal(command=git status)\n',
        ),
      );
      expect(_reasoningSteps(transcript), hasLength(1));
    });

    test('a stored row with a sentence keeps the sentence, not the '
        'reasoning', () {
      final transcript = ThreadTranscript.fromHistory([
        {'id': 1, 'role': 'user', 'content': 'Add a copy popup'},
        {
          'id': 2,
          'role': 'assistant',
          'content':
              'I\'ll load the relevant skills, then set up the '
              'worktree.',
          'reasoning': 'I\'m going to load the relevant skills first.',
        },
        {
          'id': 3,
          'role': 'assistant',
          'content': '',
          'reasoning': 'Thinking about the menu placement.',
        },
      ]);
      final steps = _reasoningSteps(transcript);
      expect(steps, hasLength(1));
      expect(steps.single.reasoning, contains('menu placement'));
    });
  });
}
