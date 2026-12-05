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

  test('a projected later step sentence shows once: in its live card, not '
      'again as a message above it', () {
    const step = {
      'id': '3',
      'text': 'Reading how messages handle long-press',
      'calls': 2,
    };
    final transcript = ThreadTranscript.fromProjected(
      ThreadTranscriptSnapshot.parse({
        'available': true,
        'messages': [
          {'role': 'user', 'text': 'Add a copy menu'},
          // The opening sentence stays a message, as in the chat.
          {'role': 'assistant', 'text': 'Loading the skills first.'},
          {
            'role': 'tool',
            'name': 'skill_view',
            'tool_call_id': 'c0',
            'purpose': 'Read the skill',
            'purpose_done': 'Read the skill',
            'step': {
              'id': '1',
              'text': 'Loading the skills first.',
              'calls': 1,
            },
          },
          {'role': 'assistant', 'text': step['text']},
          {
            'role': 'tool',
            'name': 'read_file',
            'tool_call_id': 'c1',
            'purpose': 'Read message_bubble.dart',
            'purpose_done': 'Read message_bubble.dart',
            'step': step,
          },
        ],
        'live': {
          'step': step,
          'tools': [
            {
              'tool_id': 'c2',
              'name': 'search_files',
              'purpose': 'Searching',
              'step': step,
            },
          ],
        },
      }),
    );
    final items = transcript.displayItems(running: true);
    expect(items.whereType<ChatLiveStepItem>().single.text, step['text']);
    expect(
      items.whereType<Map<String, dynamic>>().where(
        (m) =>
            m['_display_content'] == step['text'] ||
            m['content'] == step['text'],
      ),
      isEmpty,
    );
  });
}
