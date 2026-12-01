// The inline approval card's decision slot, outcomes, restored state and
// its ApprovalCodeView code area (hmy-ksqj.1, tasks 1.4, 1.6; hmy-ksqj.2).
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/approval_card_record.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/approval_card_controller.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/approval_code_view.dart';
import 'package:hermes_android/core/widgets/terminal_approval_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

final _now = DateTime.utc(2026, 11, 30, 12);

/// Labels in the live semantics tree under [finder]. `find.bySemanticsLabel`
/// can still match controls hidden by `Visibility(maintainSize)`, so walk the
/// tree that accessibility services actually receive.
Set<String> _liveLabels(WidgetTester tester, Finder finder) {
  final labels = <String>{};
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.getSemantics(finder));
  return labels;
}

const _script =
    "  python3 - <<'EOF'\nimport csv\nprint('a very long line that goes "
    "well beyond the width of any phone screen and must scroll sideways')\n"
    'EOF\n';

GatewayApprovalRequest _request({
  List<String> choices = const ['once', 'session', 'always', 'deny'],
  Map<String, dynamic> extra = const {},
}) => GatewayApprovalRequest.fromEventData({
  'server_request_id': '1.1:a',
  'command': _script,
  'description': 'Counts files by extension.',
  'choices': choices,
  ...extra,
});

ApprovalCardRecord _record(GatewayApprovalRequest request) =>
    ApprovalCardRecord.open(request, requestKey: '1.1:a', createdAt: _now);

Widget _host(Widget child, {double width = 360}) => MaterialApp(
  theme: hermesTheme(Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SingleChildScrollView(
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(width: width, child: child),
      ),
    ),
  ),
);

class _Harness {
  _Harness(this.request) : record = _record(request);

  final GatewayApprovalRequest request;
  ApprovalCardRecord record;
  ApprovalCardPhase phase = ApprovalCardPhase.live;
  GatewayApprovalChoice? sending;
  String? error;
  bool restored = false;
  final List<GatewayApprovalChoice> chosen = [];

  Widget build() => TerminalApprovalCard(
    key: const Key('card'),
    record: record,
    command: restored ? null : request.command,
    phase: phase,
    sending: sending,
    error: error,
    onChoose: chosen.add,
  );

  Future<void> pump(WidgetTester tester, {double width = 360}) async {
    await tester.pumpWidget(_host(build(), width: width));
    await tester.pump();
  }
}

void main() {
  testWidgets('offers exactly the gateway choices, narrowest first', (
    tester,
  ) async {
    final harness = _Harness(_request(choices: ['deny', 'session', 'once']));
    await harness.pump(tester);

    expect(find.text('Allow once'), findsOneWidget);
    expect(find.text('Allow for this session'), findsOneWidget);
    expect(find.text('Deny'), findsOneWidget);
    expect(find.text('Always allow'), findsNothing);
    final xs = [
      for (final choice in [
        GatewayApprovalChoice.once,
        GatewayApprovalChoice.session,
        GatewayApprovalChoice.deny,
      ])
        tester.getTopLeft(find.byKey(TerminalApprovalCard.choiceKey(choice))),
    ];
    expect(xs[0].dx < xs[1].dx || xs[0].dy < xs[1].dy, isTrue);
    expect(xs[1].dx < xs[2].dx || xs[1].dy < xs[2].dy, isTrue);
  });

  testWidgets('Always allow takes a confirming second tap in place', (
    tester,
  ) async {
    final harness = _Harness(_request());
    await harness.pump(tester);
    final always = find.byKey(
      TerminalApprovalCard.choiceKey(GatewayApprovalChoice.always),
    );
    final before = tester.getRect(always);

    await tester.tap(always);
    await tester.pump();
    expect(harness.chosen, isEmpty);
    expect(find.bySemanticsLabel('Confirm always allow'), findsOneWidget);
    // The second tap lands where the first one did.
    expect(tester.getRect(always), before);

    await tester.tap(always);
    await tester.pump();
    expect(harness.chosen, [GatewayApprovalChoice.always]);
  });

  testWidgets('choices are disabled while sending and a failure re-enables '
      'them with the error inside the card', (tester) async {
    final harness = _Harness(_request());
    harness
      ..phase = ApprovalCardPhase.sending
      ..sending = GatewayApprovalChoice.once;
    await harness.pump(tester);
    final deny = find.byKey(
      TerminalApprovalCard.choiceKey(GatewayApprovalChoice.deny),
    );
    await tester.ensureVisible(deny);
    await tester.pump();

    await tester.tap(deny, warnIfMissed: false);
    expect(harness.chosen, isEmpty);

    harness
      ..phase = ApprovalCardPhase.live
      ..sending = null
      ..error = 'Could not send the approval: socket closed';
    await harness.pump(tester);
    expect(find.byKey(TerminalApprovalCard.errorKey), findsOneWidget);
    expect(find.byKey(TerminalApprovalCard.outcomeKey), findsNothing);

    await tester.ensureVisible(deny);
    await tester.pump();
    await tester.tap(deny);
    expect(harness.chosen, [GatewayApprovalChoice.deny]);
  });

  for (final (outcome, label) in [
    (ApprovalOutcome.once, 'Approved once'),
    (ApprovalOutcome.session, 'Approved for this session'),
    (ApprovalOutcome.always, 'Always allowed'),
    (ApprovalOutcome.deny, 'Denied'),
    (ApprovalOutcome.expired, 'Expired — not approved'),
    (ApprovalOutcome.withdrawn, 'Withdrawn — not approved'),
    (
      ApprovalOutcome.resolvedElsewhere,
      'Answered elsewhere — choice not known here',
    ),
    (ApprovalOutcome.unknown, 'Ended — outcome unknown here'),
  ]) {
    testWidgets('"$label" replaces the buttons without moving the card', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final harness = _Harness(_request());
      await harness.pump(tester);
      final card = tester.getRect(find.byKey(const Key('card')));
      final slot = tester.getRect(find.byKey(TerminalApprovalCard.slotKey));

      harness
        ..phase = ApprovalCardPhase.settled
        ..record = harness.record.withOutcome(outcome, _now);
      await harness.pump(tester);

      expect(tester.getRect(find.byKey(const Key('card'))), card);
      expect(tester.getRect(find.byKey(TerminalApprovalCard.slotKey)), slot);
      expect(find.text(label), findsOneWidget);
      expect(find.text('Dismiss'), findsNothing);
      // Permission only, never execution.
      for (final word in ['ran', 'succeeded', 'failed']) {
        expect(find.textContaining(word), findsNothing);
      }
      // Tapping where the buttons were does nothing.
      await tester.tapAt(
        tester.getCenter(
          find.byKey(
            TerminalApprovalCard.choiceKey(GatewayApprovalChoice.once),
          ),
        ),
      );
      expect(harness.chosen, isEmpty);
      // The hidden buttons are gone from the semantics tree.
      expect(
        _liveLabels(tester, find.byKey(const Key('card'))),
        isNot(contains('Allow once')),
      );
      semantics.dispose();
    });
  }

  testWidgets('an inactive card says nothing was sent and offers nothing', (
    tester,
  ) async {
    final harness = _Harness(_request());
    harness.phase = ApprovalCardPhase.inactive;
    await harness.pump(tester);

    expect(find.text('Not active here — no answer sent'), findsOneWidget);
    await tester.tap(
      find.byKey(TerminalApprovalCard.choiceKey(GatewayApprovalChoice.once)),
      warnIfMissed: false,
    );
    expect(harness.chosen, isEmpty);
  });

  testWidgets('a restored card shows its summary without code or controls', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final harness = _Harness(_request());
    harness
      ..restored = true
      ..phase = ApprovalCardPhase.settled
      ..record = harness.record.withOutcome(ApprovalOutcome.session, _now);
    await harness.pump(tester);

    expect(find.text('Counts files by extension.'), findsOneWidget);
    expect(find.text('Command · 4 lines'), findsOneWidget);
    expect(find.text('Approved for this session'), findsOneWidget);
    expect(find.byType(ApprovalCodeView), findsNothing);
    expect(find.textContaining('import csv'), findsNothing);
    expect(
      _liveLabels(tester, find.byKey(const Key('card'))),
      isNot(contains('Allow once')),
    );
    semantics.dispose();
  });

  testWidgets('names the thread that raised the request', (tester) async {
    final harness = _Harness(
      _request(extra: {'subagent_id': 'sa-0', 'goal': 'Check CI matrix'}),
    );
    await harness.pump(tester);

    expect(find.byKey(TerminalApprovalCard.threadKey), findsOneWidget);
    expect(find.text('From thread: Check CI matrix'), findsOneWidget);
    expect(find.text('Terminal'), findsOneWidget);
  });

  testWidgets('labels another tool by its tool_name', (tester) async {
    final harness = _Harness(_request(extra: {'tool_name': 'browser_click'}));
    await harness.pump(tester);
    expect(find.text('browser_click'), findsOneWidget);
    expect(find.byKey(TerminalApprovalCard.threadKey), findsNothing);
  });

  testWidgets('copies the received command byte for byte and scrolls only '
      'inside the code block', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final harness = _Harness(_request());
    await harness.pump(tester, width: 320);

    // The card hosts ApprovalCodeView with the command as received.
    expect(
      tester.widget<ApprovalCodeView>(find.byType(ApprovalCodeView)).source,
      _script,
    );
    // A quoted Python heredoc: the verified formatted view is offered, and
    // Original shows the received text untrimmed and unwrapped.
    expect(find.byKey(const Key('approval-code-mode')), findsOneWidget);
    await tester.tap(find.byKey(const Key('approval-code-mode-original')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SelectableText>(
            find.byKey(const Key('approval-code-original')),
          )
          .textSpan!
          .toPlainText(),
      _script,
    );

    await tester.tap(find.byKey(const Key('approval-code-copy')));
    await tester.pump();
    expect(copied, [_script]);
    await tester.pump(const Duration(seconds: 3));

    // Only the code block scrolls sideways; the card fits its width.
    final sideways = tester
        .stateList<ScrollableState>(
          find.descendant(
            of: find.byKey(const Key('card')),
            matching: find.byType(Scrollable),
          ),
        )
        .where(
          (s) =>
              s.position.axis == Axis.horizontal &&
              s.position.maxScrollExtent > 0,
        )
        .toList();
    final block = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const Key('approval-code-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(sideways, [block]);
    expect(tester.getSize(find.byKey(const Key('card'))).width, 320);
    expect(tester.takeException(), isNull);
  });

  testWidgets('meets tap-target and label guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    final harness = _Harness(_request());
    await harness.pump(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
