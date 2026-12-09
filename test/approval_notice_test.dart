// The app-wide "Approval waiting" notice (hmy-jd3k): shown only when the
// waiting card's chat is not the screen in front, a pill under the page
// header that never covers the composer, Review opens the chat at its card,
// dismiss closes it, and opening the chat by other means clears it.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/approval_notice.dart';
import 'package:hermes_android/core/services/pending_approval_inbox.dart';
import 'package:hermes_android/core/services/turn_notification_service.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/approval_notice.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

GatewayApprovalRequest _request(String id, {String? description}) =>
    GatewayApprovalRequest.fromEventData({
      'server_request_id': '1.1:$id',
      'request_id': id,
      'command': 'git push origin release',
      'description': description ?? 'git push',
      'choices': ['once', 'session', 'always', 'deny'],
    });

VisibleChat _chat(String id, {String? title, double? header}) => VisibleChat(
  connectionId: 'conn-1',
  sessionIds: {id},
  title: title,
  headerExtent: header,
);

void main() {
  group('ApprovalNoticeController', () {
    late PendingApprovalInbox inbox;
    late ValueNotifier<List<PendingNotificationApproval>> taps;
    late VisibleChatTracker chats;
    late ApprovalNoticeController notice;

    setUp(() {
      inbox = PendingApprovalInbox();
      taps = ValueNotifier(const []);
      chats = VisibleChatTracker();
      notice = ApprovalNoticeController(
        inbox: inbox,
        notificationTaps: taps,
        chats: chats,
      );
    });

    tearDown(() => notice.dispose());

    test('shown for a request waiting in a chat that is not in front', () {
      final owner = Object();
      chats.report(
        owner,
        _chat('weekend', title: 'Weekend plans'),
        visible: true,
      );
      chats.report(
        Object(),
        _chat('deploy', title: 'Deploy staging'),
        visible: false,
      );
      inbox.upsert(
        connectionId: 'conn-1',
        sessionId: 'deploy',
        request: _request('g-1'),
      );

      final state = notice.state!;
      expect(state.item.sessionId, 'deploy');
      expect(state.item.requestId, 'g-1');
      expect(state.chatTitle, 'Deploy staging');
      expect(state.item.detail, 'git push');
      expect(state.waitingElsewhere, 1);
    });

    test('not shown while the chat holding the card is in front, nor after '
        'leaving it (the card was seen)', () {
      final owner = Object();
      chats.report(owner, _chat('deploy'), visible: true);
      inbox.upsert(
        connectionId: 'conn-1',
        sessionId: 'deploy',
        request: _request('g-1'),
      );
      expect(notice.state, isNull);

      chats.report(owner, _chat('deploy'), visible: false);
      expect(notice.state, isNull);
      chats.remove(owner);
      expect(notice.state, isNull);
    });

    test('opening the chat by other means clears the notice', () {
      inbox.upsert(
        connectionId: 'conn-1',
        sessionId: 'deploy',
        request: _request('g-1'),
      );
      expect(notice.state, isNotNull);

      chats.report(Object(), _chat('deploy'), visible: true);
      expect(notice.state, isNull);
    });

    test('dismiss closes it until a new request arrives; an ended request '
        'leaves on its own', () {
      inbox.upsert(
        connectionId: 'conn-1',
        sessionId: 'deploy',
        request: _request('g-1'),
      );
      notice.dismiss();
      expect(notice.state, isNull);

      inbox.upsert(
        connectionId: 'conn-1',
        sessionId: 'deploy',
        request: _request('g-2'),
      );
      expect(notice.state?.item.requestId, 'g-2');

      inbox.remove('conn-1', 'g-2');
      expect(notice.state, isNull);
    });

    test('counts every request waiting elsewhere and points at the newest', () {
      for (final (chat, id) in [('a', 'g-1'), ('b', 'g-2')]) {
        inbox.upsert(
          connectionId: 'conn-1',
          sessionId: chat,
          request: _request(id),
        );
      }
      expect(notice.state?.waitingElsewhere, 2);
      expect(notice.state?.item.sessionId, 'b');
    });

    test('a notification tap left for a chat raises the notice too, once', () {
      taps.value = const [
        PendingNotificationApproval(
          connectionId: 'conn-1',
          sessionId: 'deploy',
          requestId: 'request-41',
          choice: 'once',
        ),
      ];
      expect(notice.state?.item.requestId, 'request-41');

      inbox.upsert(
        connectionId: 'conn-1',
        sessionId: 'deploy',
        request: _request('g-1'),
      );
      expect(notice.state?.waitingElsewhere, 1);
    });
  });

  group('ApprovalNoticeHost', () {
    late PendingApprovalInbox inbox;
    late VisibleChatTracker chats;
    late ApprovalNoticeController notice;
    late List<ApprovalNoticeState> reviewed;
    final navigator = GlobalKey<NavigatorState>();

    setUp(() {
      inbox = PendingApprovalInbox();
      chats = VisibleChatTracker();
      notice = ApprovalNoticeController(
        inbox: inbox,
        notificationTaps: ValueNotifier(const []),
        chats: chats,
      );
      reviewed = [];
    });

    tearDown(() => notice.dispose());

    Widget chatPage(String id, String title) => VisibleChatReporter(
      tracker: chats,
      chat: _chat(id, title: title, header: 64),
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const HeaderNoticeArea(
          child: SizedBox.expand(key: Key('chat-body')),
        ),
        bottomNavigationBar: const SizedBox(key: Key('composer'), height: 72),
      ),
    );

    Future<void> pumpApp(WidgetTester tester, {Widget? home}) async {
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
          builder: (context, child) => ApprovalNoticeHost(
            controller: notice,
            onReview: reviewed.add,
            child: child!,
          ),
          home:
              home ??
              Scaffold(
                appBar: AppBar(title: const Text('Home')),
                body: const SizedBox.expand(),
              ),
        ),
      );
      await tester.pumpAndSettle();
    }

    void wait(String chat, String id, {String? description}) => inbox.upsert(
      connectionId: 'conn-1',
      sessionId: chat,
      request: _request(id, description: description),
    );

    testWidgets('elsewhere: a pill under the header, 16dp margins, 56dp tall, '
        'primaryContainer, with Review and dismiss', (tester) async {
      chats.report(
        Object(),
        _chat('deploy', title: 'Deploy staging'),
        visible: false,
      );
      await pumpApp(tester);
      wait('deploy', 'g-1');
      await tester.pumpAndSettle();

      final pill = find.byKey(ApprovalNoticeHost.noticeKey);
      expect(pill, findsOneWidget);
      expect(find.text('Approval waiting'), findsOneWidget);
      expect(find.text('in Deploy staging · git push'), findsOneWidget);
      expect(find.byIcon(HermesIcons.shield), findsOneWidget);
      expect(find.byKey(ApprovalNoticeHost.reviewKey), findsOneWidget);
      expect(find.byKey(ApprovalNoticeHost.dismissKey), findsOneWidget);
      final rect = tester.getRect(pill);
      // The home screen has no header slot: the pill sits under the status
      // bar and the page, header and all, slides down below it.
      expect(rect.top, 24 + 12);
      expect(tester.getRect(find.byType(AppBar)).top, rect.bottom + 4);
      expect(rect.left, 16);
      expect(rect.right, 412 - 16);
      expect(rect.height, 56);
      final material = tester.widget<Material>(pill);
      final scheme = Theme.of(tester.element(pill)).colorScheme;
      expect(material.color, scheme.primaryContainer);
      expect(material.shape, isA<StadiumBorder>());
      expect(tester.takeException(), isNull);
    });

    testWidgets('in the chat that holds the card: no notice; another chat\'s '
        'request shows under this chat\'s header, never over the composer', (
      tester,
    ) async {
      await pumpApp(tester, home: chatPage('deploy', 'Deploy staging'));
      wait('deploy', 'g-1');
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsNothing);

      chats.report(
        Object(),
        _chat('weekend', title: 'Weekend plans'),
        visible: false,
      );
      wait('weekend', 'g-2', description: 'Add a calendar event');
      await tester.pumpAndSettle();
      final pill = find.byKey(ApprovalNoticeHost.noticeKey);
      expect(pill, findsOneWidget);
      expect(
        find.text('in Weekend plans · Add a calendar event'),
        findsOneWidget,
      );
      // In the chat's own slot: 12dp under its header; the content below
      // slides down by the pill's height, so nothing is covered.
      final header = tester.getRect(find.byType(AppBar));
      expect(tester.getRect(pill).top, header.bottom + 12);
      expect(
        tester.getRect(find.byKey(const Key('chat-body'))).top,
        tester.getRect(pill).bottom + 4,
      );
      expect(
        tester.getRect(pill).bottom,
        lessThan(tester.getRect(find.byKey(const Key('composer'))).top),
      );
    });

    testWidgets('opening the chat by other means removes the notice', (
      tester,
    ) async {
      await pumpApp(tester);
      wait('deploy', 'g-1');
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsOneWidget);

      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => chatPage('deploy', 'Deploy staging'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsNothing);

      // Back out: the card was seen, so the notice does not come back.
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsNothing);
    });

    testWidgets('a page pushed over the chat hides it; a sheet does not', (
      tester,
    ) async {
      await pumpApp(tester, home: chatPage('deploy', 'Deploy staging'));
      expect(chats.isVisible('conn-1', 'deploy'), isTrue);

      showModalBottomSheet<void>(
        context: navigator.currentContext!,
        builder: (_) => const SizedBox(height: 200),
      );
      await tester.pumpAndSettle();
      expect(chats.isVisible('conn-1', 'deploy'), isTrue);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();

      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()),
      );
      await tester.pumpAndSettle();
      expect(chats.isVisible('conn-1', 'deploy'), isFalse);
      wait('deploy', 'g-1');
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsOneWidget);
    });

    testWidgets('dismiss closes the notice', (tester) async {
      await pumpApp(tester);
      wait('deploy', 'g-1');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ApprovalNoticeHost.dismissKey));
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsNothing);
      expect(reviewed, isEmpty);
    });

    testWidgets('Review opens what the notice points at and closes it', (
      tester,
    ) async {
      await pumpApp(tester);
      wait('deploy', 'g-1');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ApprovalNoticeHost.reviewKey));
      await tester.pumpAndSettle();
      expect(reviewed, hasLength(1));
      expect(reviewed.single.item.connectionId, 'conn-1');
      expect(reviewed.single.item.sessionId, 'deploy');
      expect(reviewed.single.item.requestId, 'g-1');
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsNothing);
    });

    testWidgets('meets tap-target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      wait('deploy', 'g-1');
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group('questions and secret prompts (hmy-v3iy)', () {
    late ValueNotifier<List<PendingInputRequest>> inputs;
    late VisibleChatTracker chats;
    late ApprovalNoticeController notice;

    setUp(() {
      inputs = ValueNotifier(const []);
      chats = VisibleChatTracker();
      notice = ApprovalNoticeController(
        inbox: PendingApprovalInbox(),
        notificationTaps: ValueNotifier(const []),
        inputs: inputs,
        chats: chats,
      );
    });

    tearDown(() => notice.dispose());

    PendingInputRequest input(
      String chat,
      String key,
      PendingInputKind kind, {
      String? detail,
      VoidCallback? open,
    }) => PendingInputRequest(
      connectionId: 'conn-1',
      sessionId: chat,
      requestKey: key,
      kind: kind,
      detail: detail,
      open: open,
    );

    test('a waiting question raises the notice only away from its chat', () {
      final owner = Object();
      chats.report(owner, _chat('flights', title: 'Flights'), visible: false);
      inputs.value = [
        input(
          'flights',
          'ask:r1::q1',
          PendingInputKind.question,
          detail: 'Which flight?',
        ),
      ];
      final state = notice.state!;
      expect(state.item.kind, ApprovalNoticeKind.question);
      expect(state.item.requestId, 'ask:r1::q1');
      expect(state.item.detail, 'Which flight?');
      expect(state.chatTitle, 'Flights');
      expect(state.onlyApprovals, isFalse);

      // In front: seen, and it does not come back on leaving.
      chats.report(owner, _chat('flights', title: 'Flights'), visible: true);
      expect(notice.state, isNull);
      chats.report(owner, _chat('flights', title: 'Flights'), visible: false);
      expect(notice.state, isNull);
    });

    test('a secret prompt is its own kind and leaves once answered', () {
      chats.report(Object(), _chat('mail'), visible: false);
      inputs.value = [
        input(
          'mail',
          'secret:s1',
          PendingInputKind.secret,
          detail: 'FASTMAIL_TOKEN',
        ),
      ];
      expect(notice.state!.item.kind, ApprovalNoticeKind.secret);
      expect(notice.state!.item.detail, 'FASTMAIL_TOKEN');
      inputs.value = const [];
      expect(notice.state, isNull);
    });

    test('publishPendingInputRequests merges every chat and withdraws one', () {
      final a = Object();
      final b = Object();
      publishPendingInputRequests(a, [
        input('one', 'ask:1', PendingInputKind.question),
      ]);
      publishPendingInputRequests(b, [
        input('two', 'secret:2', PendingInputKind.secret),
      ]);
      expect(
        pendingInputRequests.value.map((item) => item.requestKey),
        unorderedEquals(['ask:1', 'secret:2']),
      );
      publishPendingInputRequests(a, const []);
      expect(pendingInputRequests.value.map((item) => item.requestKey), [
        'secret:2',
      ]);
      publishPendingInputRequests(b, const []);
      expect(pendingInputRequests.value, isEmpty);
    });

    Future<void> pumpPill(WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: hermesTheme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => ApprovalNoticeHost(
            controller: notice,
            onReview: (state) => state.item.open?.call(),
            child: child!,
          ),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the pill says "Hermes is asking" in the chat, and Review '
        'brings that chat back', (tester) async {
      var opened = 0;
      chats.report(
        Object(),
        _chat('flights', title: 'Flights'),
        visible: false,
      );
      await pumpPill(tester);
      inputs.value = [
        input(
          'flights',
          'ask:r1::q1',
          PendingInputKind.question,
          detail: 'Which flight?',
          open: () => opened++,
        ),
      ];
      await tester.pumpAndSettle();
      expect(find.text('Hermes is asking'), findsOneWidget);
      expect(find.text('in Flights · Which flight?'), findsOneWidget);
      expect(find.byIcon(HermesIcons.help), findsOneWidget);
      await tester.tap(find.byKey(ApprovalNoticeHost.reviewKey));
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsNothing);
    });

    testWidgets('the pill says "Hermes needs a secret" and never a value', (
      tester,
    ) async {
      chats.report(Object(), _chat('mail', title: 'Mail'), visible: false);
      await pumpPill(tester);
      inputs.value = [
        input(
          'mail',
          'secret:s1',
          PendingInputKind.secret,
          detail: 'FASTMAIL_TOKEN',
        ),
      ];
      await tester.pumpAndSettle();
      expect(find.text('Hermes needs a secret'), findsOneWidget);
      expect(find.text('in Mail · FASTMAIL_TOKEN'), findsOneWidget);
      expect(find.byIcon(HermesIcons.key), findsOneWidget);
    });

    testWidgets('no pill while the asking chat is in front', (tester) async {
      chats.report(Object(), _chat('flights'), visible: true);
      await pumpPill(tester);
      inputs.value = [
        input('flights', 'ask:r1::q1', PendingInputKind.question),
      ];
      await tester.pumpAndSettle();
      expect(find.byKey(ApprovalNoticeHost.noticeKey), findsNothing);
    });
  });
}
