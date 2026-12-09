import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/chat_icons/chat_mark.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/animation_settle.dart';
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

ChatMark _appBarMark(WidgetTester tester) => tester.widget<ChatMark>(
  find.descendant(of: find.byType(AppBar), matching: find.byType(ChatMark)),
);

/// hmy-km0: the app-bar mark animates while any thread of the chat runs,
/// even when the main chat is idle.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'verbose_mode': false}));

  testWidgets('an idle chat with no running thread keeps the mark still', (
    tester,
  ) async {
    final chat = await pumpThreadChat(tester);
    expect(_appBarMark(tester).busy, isFalse);

    // A finished thread is not running.
    chat.emit(ThreadEventType.start, _thread('ok', 'Draft release notes'));
    chat.emit(
      ThreadEventType.complete,
      _thread('ok', 'Draft release notes', {'status': 'completed'}),
    );
    await settle(tester);
    expect(_appBarMark(tester).busy, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    await settle(tester);
  });

  testWidgets('a running thread animates the mark of an idle chat', (
    tester,
  ) async {
    final chat = await pumpThreadChat(tester);
    expect(_appBarMark(tester).busy, isFalse);

    chat.emit(ThreadEventType.start, _thread('run', 'Audit licences'));
    await settle(tester);
    expect(_appBarMark(tester).busy, isTrue);
    // The main chat is idle: no "responding" status is announced for it.
    expect(find.bySemanticsLabel('Responding…'), findsNothing);

    // The thread ends: the mark is still again.
    chat.emit(
      ThreadEventType.complete,
      _thread('run', 'Audit licences', {'status': 'completed'}),
    );
    await settle(tester);
    expect(_appBarMark(tester).busy, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    await settle(tester);
  });
}
