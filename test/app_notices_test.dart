import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/app_notices.dart';
import 'package:hermes_android/core/services/approval_notice.dart';
import 'package:hermes_android/core/services/pending_approval_inbox.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/approval_notice.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Every toast is the pill under the header (hmy-r4d6).
void main() {
  test('no SnackBar is left in lib/', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (final (i, line) in lines.indexed) {
        if (line.contains('showSnackBar(') ||
            RegExp(r'\bSnackBar\(').hasMatch(line) ||
            line.contains('SnackBarAction(') ||
            line.contains('snackBarTheme')) {
          offenders.add('${entity.path}:${i + 1}: ${line.trim()}');
        }
      }
    }
    expect(offenders, isEmpty, reason: 'Use appNotices instead.');
  });

  group('AppNoticeController', () {
    test('a newer toast replaces the older; dismissing a replaced toast '
        'does nothing', () {
      final notices = AppNoticeController();
      final first = notices.info('one');
      final second = notices.error('two');
      expect(notices.toast, same(second));
      notices.dismiss(first);
      expect(notices.toast, same(second));
      notices.dismiss(second);
      expect(notices.toast, isNull);
    });

    test('errors and actioned toasts carry a dismiss; errors stay', () {
      final notices = AppNoticeController();
      final action = AppToastAction(label: 'Undo', onPressed: () {});
      expect(notices.error('x').hasDismiss, isTrue);
      expect(notices.error('x').autoDismisses, isFalse);
      expect(notices.success('x').hasDismiss, isFalse);
      expect(notices.success('x').autoDismisses, isTrue);
      expect(notices.info('x', action: action).hasDismiss, isTrue);
    });
  });

  group('pill', () {
    late AppNoticeController notices;
    late PendingApprovalInbox inbox;
    late ApprovalNoticeController approvals;
    final navigator = GlobalKey<NavigatorState>();

    setUp(() {
      notices = AppNoticeController();
      inbox = PendingApprovalInbox();
      approvals = ApprovalNoticeController(
        inbox: inbox,
        notificationTaps: ValueNotifier(const []),
        inputs: ValueNotifier(const []),
        chats: VisibleChatTracker(),
      );
    });
    tearDown(() => approvals.dispose());

    Widget chatPage() => Scaffold(
      appBar: AppBar(title: const Text('Recipe ideas')),
      body: HeaderNoticeArea(
        child: Column(
          children: [
            const Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: Text('Egg fried rice', key: Key('bubble')),
              ),
            ),
            const SizedBox(key: Key('composer'), height: 72),
          ],
        ),
      ),
    );

    Future<void> pumpApp(
      WidgetTester tester, {
      Widget? home,
      bool reduceMotion = false,
    }) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: hermesTheme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: ApprovalNoticeHost(
              controller: approvals,
              notices: notices,
              onReview: (_) {},
              child: child!,
            ),
          ),
          home: home ?? chatPage(),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> slotted(WidgetTester tester) async {
      // HeaderNoticeSlot uses the app-wide controller; this test drives its
      // own, so the page's slot is given it.
      await pumpApp(
        tester,
        home: Scaffold(
          appBar: AppBar(title: const Text('Recipe ideas')),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeaderNoticeSlot(notices: notices),
              const Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Text('Egg fried rice', key: Key('bubble')),
                ),
              ),
              const SizedBox(key: Key('composer'), height: 72),
            ],
          ),
        ),
      );
    }

    testWidgets('success: check icon, primaryContainer, gone after 4 s', (
      tester,
    ) async {
      await slotted(tester);
      notices.success('Message copied');
      await tester.pumpAndSettle();
      final pill = find.byKey(ApprovalNoticeHost.toastKey);
      expect(pill, findsOneWidget);
      expect(find.byIcon(HermesIcons.check), findsOneWidget);
      expect(find.byKey(ApprovalNoticeHost.toastDismissKey), findsNothing);
      final scheme = Theme.of(tester.element(pill)).colorScheme;
      expect(tester.widget<Material>(pill).color, scheme.primaryContainer);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(pill, findsNothing);
      expect(notices.toast, isNull);
    });

    testWidgets('info: no icon, surfaceContainerHighest', (tester) async {
      await slotted(tester);
      notices.info("Read aloud isn't available on this device");
      await tester.pumpAndSettle();
      final pill = find.byKey(ApprovalNoticeHost.toastKey);
      expect(
        find.descendant(of: pill, matching: find.byType(Icon)),
        findsNothing,
      );
      final scheme = Theme.of(tester.element(pill)).colorScheme;
      expect(
        tester.widget<Material>(pill).color,
        scheme.surfaceContainerHighest,
      );
    });

    testWidgets('error: alert icon, errorContainer, stays until dismissed', (
      tester,
    ) async {
      await slotted(tester);
      notices.error("Couldn't load models for this profile");
      await tester.pumpAndSettle();
      final pill = find.byKey(ApprovalNoticeHost.toastKey);
      expect(find.byIcon(HermesIcons.error), findsOneWidget);
      final scheme = Theme.of(tester.element(pill)).colorScheme;
      expect(tester.widget<Material>(pill).color, scheme.errorContainer);
      expect(tester.getSize(pill).height, greaterThanOrEqualTo(56));
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(pill, findsOneWidget);
      await tester.tap(find.byKey(ApprovalNoticeHost.toastDismissKey));
      await tester.pumpAndSettle();
      expect(pill, findsNothing);
    });

    testWidgets('an action runs once and closes the toast', (tester) async {
      await slotted(tester);
      var undone = 0;
      notices.success(
        'Job paused',
        action: AppToastAction(label: 'Undo', onPressed: () => undone++),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.toastDismissKey), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.byKey(ApprovalNoticeHost.toastKey), findsNothing);
    });

    testWidgets('one at a time: a newer toast replaces the older', (
      tester,
    ) async {
      await slotted(tester);
      notices.error('first');
      await tester.pumpAndSettle();
      notices.info('second');
      await tester.pumpAndSettle();
      expect(find.text('first'), findsNothing);
      expect(find.text('second'), findsOneWidget);
      expect(find.byKey(ApprovalNoticeHost.toastKey), findsOneWidget);
    });

    testWidgets('swipe up dismisses', (tester) async {
      await slotted(tester);
      notices.error('Swipe me');
      await tester.pumpAndSettle();
      await tester.fling(
        find.byKey(ApprovalNoticeHost.toastKey),
        const Offset(0, -60),
        800,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.toastKey), findsNothing);
      expect(notices.toast, isNull);
    });

    testWidgets('an approval notice outranks a toast', (tester) async {
      await slotted(tester);
      notices.error('Send failed');
      await tester.pumpAndSettle();
      inbox.upsert(
        connectionId: 'c',
        sessionId: 'deploy',
        request: GatewayApprovalRequest.fromEventData({
          'server_request_id': '1.1:n',
          'request_id': 'g-1',
          'command': 'git push',
          'description': 'git push',
          'choices': ['once', 'deny'],
        }),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsOneWidget);
      expect(find.byKey(ApprovalNoticeHost.toastKey), findsNothing);
      await tester.tap(find.byKey(ApprovalNoticeHost.dismissKey));
      await tester.pumpAndSettle();
      // The error was not lost under it.
      expect(find.text('Send failed'), findsOneWidget);
    });

    testWidgets('under the header, the content slides down; never over the '
        'composer', (tester) async {
      await slotted(tester);
      final bubbleBefore = tester.getRect(find.byKey(const Key('bubble')));
      notices.success('Message copied');
      await tester.pumpAndSettle();
      final pill = tester.getRect(find.byKey(ApprovalNoticeHost.toastKey));
      final header = tester.getRect(find.byType(AppBar));
      expect(pill.top, header.bottom + 12);
      expect(pill.left, 16);
      expect(pill.right, 412 - 16);
      final bubble = tester.getRect(find.byKey(const Key('bubble')));
      expect(bubble.top, pill.bottom + 4);
      expect(bubble.top - bubbleBefore.top, pill.height + 16);
      expect(
        pill.bottom,
        lessThan(tester.getRect(find.byKey(const Key('composer'))).top),
      );
      expect(
        tester.getRect(find.byKey(const Key('composer'))).bottom,
        892,
        reason: 'the composer stays on screen',
      );
    });

    testWidgets('the slide is animated, and instant with reduced motion', (
      tester,
    ) async {
      await slotted(tester);
      final before = tester.getRect(find.byKey(const Key('bubble'))).top;
      notices.info('Moving');
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final mid = tester.getRect(find.byKey(const Key('bubble'))).top;
      await tester.pumpAndSettle();
      final after = tester.getRect(find.byKey(const Key('bubble'))).top;
      expect(mid, greaterThan(before));
      expect(mid, lessThan(after));
    });

    testWidgets('reduced motion: no slide animation', (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      await pumpApp(
        tester,
        reduceMotion: true,
        home: Scaffold(
          appBar: AppBar(title: const Text('x')),
          body: Column(
            children: [
              HeaderNoticeSlot(notices: notices),
              const Text('below', key: Key('below')),
            ],
          ),
        ),
      );
      final before = tester.getRect(find.byKey(const Key('below'))).top;
      notices.info('Moving');
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final after = tester.getRect(find.byKey(const Key('below'))).top;
      expect(after, greaterThan(before + 40));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const Key('below'))).top, after);
    });

    testWidgets('no header slot: under the status bar, the page slides down', (
      tester,
    ) async {
      await pumpApp(
        tester,
        home: const Scaffold(
          body: SafeArea(child: Text('page', key: Key('page'))),
        ),
      );
      expect(tester.getRect(find.byKey(const Key('page'))).top, 24);
      notices.info('Saved');
      await tester.pumpAndSettle();
      final pill = tester.getRect(find.byKey(ApprovalNoticeHost.toastKey));
      expect(pill.top, 24 + 12);
      expect(
        tester.getRect(find.byKey(const Key('page'))).top,
        pill.bottom + 4,
      );
    });

    testWidgets('a sheet in front: the root shows it, not the page slot', (
      tester,
    ) async {
      await slotted(tester);
      showModalBottomSheet<void>(
        context: navigator.currentContext!,
        builder: (_) => const SizedBox(height: 200, child: Text('sheet')),
      );
      await tester.pumpAndSettle();
      notices.error('From the sheet');
      await tester.pumpAndSettle();
      final pill = tester.getRect(find.byKey(ApprovalNoticeHost.toastKey));
      expect(pill.top, 24 + 12);
    });
  });
}
