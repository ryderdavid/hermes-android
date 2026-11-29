import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/thread_screen.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/widgets/threads_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_threads_gateway.dart';
import 'support/thread_chat_harness.dart';

Map<String, dynamic> _thread(
  String id,
  String goal, [
  Map<String, dynamic>? more,
]) => {
  'subagent_id': id,
  'goal': goal,
  'task_index': 0,
  'task_count': 1,
  ...?more,
};

/// A chat with four threads: running, needs you, failed and done.
Future<ThreadChat> _fourThreads(
  WidgetTester tester, {
  int? slotLimit = 3,
}) async {
  final gateway = FakeThreadsGateway()
    ..status = DelegationStatusSnapshot(
      activeCount: 2,
      paused: false,
      maxConcurrent: slotLimit,
    );
  final chat = await pumpThreadChat(
    tester,
    gateway: gateway,
    connectionLabel: 'Home',
  );
  chat.emit(ThreadEventType.start, _thread('run', 'Audit licences'));
  chat.emit(
    ThreadEventType.tool,
    _thread('run', 'Audit licences', {'tool_name': 'terminal'}),
  );
  chat.emit(ThreadEventType.start, _thread('ask', 'Check CI matrix'));
  chat.emit(ThreadEventType.question, {
    'subagent_id': 'ask',
    'question_id': 'q1',
    'status': 'pending',
    'goal': 'Check CI matrix',
    'text': 'Re-run the flaky job?',
  });
  chat.emit(ThreadEventType.start, _thread('bad', 'Bump Gradle'));
  chat.emit(
    ThreadEventType.complete,
    _thread('bad', 'Bump Gradle', {'status': 'error', 'tool_count': 3}),
  );
  chat.emit(ThreadEventType.start, _thread('ok', 'Draft release notes'));
  chat.emit(
    ThreadEventType.complete,
    _thread('ok', 'Draft release notes', {
      'status': 'completed',
      'tool_count': 12,
    }),
  );
  await threadFrames(tester);
  return chat;
}

Future<void> _openPicker(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('chat-title-block')));
  await threadFrames(tester);
}

String _meta(WidgetTester tester, String id) =>
    (tester
                .widget<ListTile>(
                  find.byKey(ValueKey<String>('thread-picker-row-$id')),
                )
                .subtitle!
            as Text)
        .data!;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'verbose_mode': false}));

  testWidgets('the title block opens the picker: needs-you first, each row '
      'with its state and tools', (tester) async {
    await _fourThreads(tester);

    await _openPicker(tester);

    expect(find.byKey(const Key('thread-picker')), findsOneWidget);
    final ids = tester
        .widgetList<ListTile>(threadPickerRows())
        .map((tile) => (tile.key! as ValueKey<String>).value)
        .toList();
    expect(ids, hasLength(4));
    expect(ids.first, 'thread-picker-row-ask');
    expect(_meta(tester, 'ask'), startsWith('Needs you'));
    expect(_meta(tester, 'run'), startsWith('Running · 1 tool'));
    expect(_meta(tester, 'bad'), startsWith('Failed · 3 tools'));
    expect(_meta(tester, 'ok'), startsWith('Done · 12 tools'));
    // Goals and chevrons.
    expect(
      find.descendant(
        of: find.byKey(const Key('thread-picker')),
        matching: find.text('Check CI matrix'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('thread-picker')),
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsNWidgets(4),
    );
    // It sits right below the app bar.
    expect(
      tester.getTopLeft(find.byKey(const Key('thread-picker'))).dy,
      moreOrLessEquals(tester.getBottomLeft(find.byType(AppBar)).dy),
    );
  });

  testWidgets('the footer reads the slots and the connection', (tester) async {
    await _fourThreads(tester);
    await _openPicker(tester);

    expect(
      tester.widget<Text>(find.byKey(const Key('thread-picker-footer'))).data,
      '2 of 3 slots · Home',
    );
  });

  testWidgets('the footer omits slots when they are unknown', (tester) async {
    await _fourThreads(tester, slotLimit: null);
    await _openPicker(tester);

    expect(
      tester.widget<Text>(find.byKey(const Key('thread-picker-footer'))).data,
      'Home',
    );
  });

  testWidgets('a row closes the picker and opens that thread', (tester) async {
    await _fourThreads(tester);
    await _openPicker(tester);

    await tester.tap(
      find.byKey(const ValueKey<String>('thread-picker-row-ask')),
    );
    await threadFrames(tester);

    expect(find.byKey(const Key('thread-picker')), findsNothing);
    expect(find.byType(ThreadScreen), findsOneWidget);
    expect(
      tester.widget<ThreadScreen>(find.byType(ThreadScreen)).threadId,
      'ask',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Manage closes the picker and opens the threads sheet', (
    tester,
  ) async {
    await _fourThreads(tester);
    await _openPicker(tester);

    await tester.tap(find.byKey(const Key('thread-picker-manage')));
    await threadFrames(tester);

    expect(find.byKey(const Key('thread-picker')), findsNothing);
    expect(find.byType(ThreadsSheet), findsOneWidget);
    expect(find.text('Pause new threads'), findsOneWidget);
    expect(find.text('Stop all'), findsOneWidget);
  });

  testWidgets('the scrim and back each dismiss it', (tester) async {
    await _fourThreads(tester);

    await _openPicker(tester);
    expect(find.byKey(const Key('thread-picker')), findsOneWidget);
    await tester.tapAt(const Offset(400, 590));
    await threadFrames(tester);
    expect(find.byKey(const Key('thread-picker')), findsNothing);
    expect(find.byType(ThreadScreen), findsNothing);

    await _openPicker(tester);
    expect(find.byKey(const Key('thread-picker')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await threadFrames(tester);
    expect(find.byKey(const Key('thread-picker')), findsNothing);
    expect(find.byType(ThreadScreen), findsNothing);
  });

  testWidgets('a chat with no threads opens nothing', (tester) async {
    await pumpThreadChat(tester);

    await tester.tap(find.byKey(const Key('chat-title-block')));
    await threadFrames(tester);

    expect(find.byKey(const Key('thread-picker')), findsNothing);
    expect(find.byType(ThreadsSheet), findsNothing);
  });
}
