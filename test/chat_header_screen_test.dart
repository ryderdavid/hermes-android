import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/chat_connection_status.dart';
import 'package:hermes_android/core/utils/chat_header.dart';
import 'package:hermes_android/core/widgets/chat_model_sheet.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/thread_chat_harness.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'verbose_mode': false}));

  testWidgets('first connect shows project and never Reconnecting', (
    tester,
  ) async {
    await pumpThreadChat(
      tester,
      projectName: 'Hermes',
      connectionStatus: ChatConnectionStatus.connecting,
    );

    final title = tester.widget<ChatTitleBlock>(find.byType(ChatTitleBlock));
    expect(title.connection, HeaderConnection.normal);
    expect(find.byKey(const Key('chat-title-project')), findsOneWidget);
    expect(find.text('Hermes'), findsOneWidget);
    expect(find.byKey(const Key('chat-title-status')), findsNothing);
    expect(find.text('Reconnecting'), findsNothing);
  });

  testWidgets('app bar and transcript have no retired chrome or model entry', (
    tester,
  ) async {
    await pumpThreadChat(tester);

    expect(find.byType(ChatTitleBlock), findsOneWidget);
    // No model entry in the app bar title: the composer pill is the only
    // one, and no roster strip sits under the bar.
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(TextButton),
      ),
      findsNothing,
    );
    expect(find.text('fixture-model • profile default'), findsNothing);
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.bottom, isNull);
    expect(
      tester.getRect(find.byType(ListView).first).top,
      moreOrLessEquals(tester.getRect(find.byType(AppBar)).bottom, epsilon: 1),
    );

    await tester.tap(find.byKey(const Key('chat-title-block')));
    await threadFrames(tester);
    expect(find.byType(ChatModelSheet), findsNothing);
  });
}
