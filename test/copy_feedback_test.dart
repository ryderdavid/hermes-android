import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/app_notices.dart';
import 'package:hermes_android/core/utils/copy_feedback.dart';

import 'support/app_notice_host.dart';

/// The in-app "Message copied" notice is behind one switch (hmy-35tl).
void main() {
  late List<String?> clipboard;

  setUp(() {
    clipboard = [];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard.add(
          (call.arguments as Map<Object?, Object?>)['text'] as String?,
        );
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
  });

  Widget app(Widget body) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: withAppNoticeHost,
    home: Scaffold(body: body),
  );

  Future<BuildContext> pumpHost(WidgetTester tester) async {
    await tester.pumpWidget(app(const SizedBox.expand(key: Key('host'))));
    return tester.element(find.byKey(const Key('host')));
  }

  test('the notice switch is off', () {
    expect(kShowCopyConfirmationSnackBar, isFalse);
  });

  testWidgets('switch off: copies verbatim, shows no notice', (tester) async {
    final context = await pumpHost(tester);
    await copyMessageText(context, 'Ship **v2**');
    await tester.pumpAndSettle();
    expect(clipboard, ['Ship **v2**']);
    expect(appNotices.toast, isNull);
    expect(find.text('Message copied'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('switch on: the Message copied notice still shows', (
    tester,
  ) async {
    final context = await pumpHost(tester);
    await copyMessageText(context, 'Ship **v2**', showNotice: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(clipboard, ['Ship **v2**']);
    expect(find.text('Message copied'), findsOneWidget);
    appNotices.dismiss();
    await tester.pumpAndSettle();
  });

  testWidgets('a reply footer Copy shows no notice', (tester) async {
    await tester.pumpWidget(
      app(
        const MessageBubble(
          content: 'A **reply** here',
          isUser: false,
          showReplyFooter: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Copy message').first);
    await tester.pumpAndSettle();
    expect(clipboard, ['A **reply** here']);
    expect(find.text('Message copied'), findsNothing);
  });
}
