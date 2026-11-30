import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/thread_chat_harness.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows compaction throughout the wait, then clears on reply', (
    tester,
  ) async {
    final chat = await pumpThreadChat(tester);
    final indicator = find.text('Summarizing conversation…').hitTestable();
    await chat.send(tester, 'Continue');
    expect(indicator, findsNothing);

    chat.remote.emit('status.update', {'kind': 'compacting'});
    await tester.pump();
    expect(indicator, findsOneWidget);
    chat.remote.emit('status.update', {'kind': 'heartbeat', 'text': 'Working'});
    await tester.pump(const Duration(seconds: 30));
    expect(indicator, findsOneWidget);

    chat.remote.emit('status.update', {'kind': 'compacted'});
    await tester.pump();
    expect(indicator, findsNothing);
    chat.remote.emit('status.update', {'kind': 'compacting'});
    await tester.pump();
    chat.remote.finish();
    await tester.pump();
    expect(indicator, findsNothing);
  });

  testWidgets('shows observed compaction only for the open chat', (
    tester,
  ) async {
    final chat = await pumpThreadChat(tester);
    final indicator = find.text('Summarizing conversation…').hitTestable();
    chat.emitFor('different-chat', 'status.update', {'kind': 'compacting'});
    await tester.pump();
    expect(indicator, findsNothing);
    chat.emit('status.update', {'kind': 'compressing'});
    await tester.pump();
    expect(indicator, findsOneWidget);
    chat.emit('status.update', {'kind': 'status', 'text': 'ready'});
    await tester.pump();
    expect(indicator, findsNothing);
  });
}
