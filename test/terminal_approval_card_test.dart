// The inline approval card's 2x2 decision grid, one-tap choices, decided
// state, restored state and its ApprovalCodeView code area (hmy-ksqj.1,
// tasks 1.4, 1.6; hmy-ksqj.2; hmy-yxf8).
import 'package:material_ui/material_ui.dart';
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
import 'package:hermes_android/core/theme/hermes_icons.dart';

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

Finder _choice(GatewayApprovalChoice choice) =>
    find.byKey(TerminalApprovalCard.choiceKey(choice));

/// The pill as drawn (inside the padded 48dp tap target).
Rect _drawn(WidgetTester tester, GatewayApprovalChoice choice) =>
    tester.getRect(
      find
          .descendant(of: _choice(choice), matching: find.byType(Material))
          .first,
    );

ShapeDecoration _surface(WidgetTester tester) =>
    tester
            .widget<DecoratedBox>(find.byKey(TerminalApprovalCard.surfaceKey))
            .decoration
        as ShapeDecoration;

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
  testWidgets('offers exactly the gateway choices: Deny and Approve once '
      'paired, a lone broader grant full width below', (tester) async {
    final harness = _Harness(_request(choices: ['deny', 'session', 'once']));
    await harness.pump(tester);

    expect(find.text('Approve once'), findsOneWidget);
    expect(find.text('For this session'), findsOneWidget);
    expect(find.text('Deny'), findsOneWidget);
    expect(find.text('Always allow'), findsNothing);
    final deny = tester.getRect(_choice(GatewayApprovalChoice.deny));
    final once = tester.getRect(_choice(GatewayApprovalChoice.once));
    final session = tester.getRect(_choice(GatewayApprovalChoice.session));
    expect(deny.top, once.top);
    expect(deny.right < once.left, isTrue);
    expect(session.top > deny.bottom, isTrue);
    expect(session.width, closeTo(once.right - deny.left, 0.01));
  });

  testWidgets('lays the four choices out as an equal-width 2x2 grid: Deny '
      'outlined and Approve once filled (48dp), the broader grants tonal '
      '(44dp), all fully rounded', (tester) async {
    final harness = _Harness(_request());
    await harness.pump(tester);

    final deny = tester.getRect(_choice(GatewayApprovalChoice.deny));
    final once = tester.getRect(_choice(GatewayApprovalChoice.once));
    final session = tester.getRect(_choice(GatewayApprovalChoice.session));
    final always = tester.getRect(_choice(GatewayApprovalChoice.always));
    // Row one: Deny then Approve once; row two: session then always.
    expect(deny.top, once.top);
    expect(session.top, always.top);
    expect(session.top > deny.bottom, isTrue);
    expect(deny.left, session.left);
    expect(once.right, always.right);
    for (final rect in [once, session, always]) {
      expect(rect.width, closeTo(deny.width, 0.01));
    }
    expect(_drawn(tester, GatewayApprovalChoice.deny).height, 48);
    expect(_drawn(tester, GatewayApprovalChoice.once).height, 48);
    expect(_drawn(tester, GatewayApprovalChoice.session).height, 44);
    expect(_drawn(tester, GatewayApprovalChoice.always).height, 44);

    final scheme = Theme.of(tester.element(_choice(GatewayApprovalChoice.once)))
        .colorScheme;
    expect(
      tester.widget(_choice(GatewayApprovalChoice.deny)),
      isA<OutlinedButton>(),
    );
    expect(
      tester.widget(_choice(GatewayApprovalChoice.once)),
      isA<FilledButton>(),
    );
    // Fully rounded as drawn: the theme's Expressive variant gives the
    // shape, so read it from the rendered surface.
    expect(
      tester
          .widget<Material>(
            find
                .descendant(
                  of: _choice(GatewayApprovalChoice.once),
                  matching: find.byType(Material),
                )
                .first,
          )
          .shape,
      isA<StadiumBorder>(),
    );
    for (final choice in [
      GatewayApprovalChoice.session,
      GatewayApprovalChoice.always,
    ]) {
      final tonal = tester.widget<FilledButton>(_choice(choice)).style!;
      expect(
        tonal.backgroundColor!.resolve(const {}),
        scheme.surfaceContainerHighest,
      );
      expect(tonal.foregroundColor!.resolve(const {}), scheme.onSurface);
    }
  });

  for (final choice in GatewayApprovalChoice.values) {
    testWidgets('one tap commits ${choice.wireValue}', (tester) async {
      final harness = _Harness(_request());
      await harness.pump(tester);

      await tester.tap(_choice(choice));
      await tester.pump();
      expect(harness.chosen, [choice]);
      expect(find.text('Confirm always allow'), findsNothing);
    });
  }

  testWidgets('choices are disabled while sending and a failure re-enables '
      'them with the error inside the card', (tester) async {
    final harness = _Harness(_request());
    harness
      ..phase = ApprovalCardPhase.sending
      ..sending = GatewayApprovalChoice.once;
    await harness.pump(tester);
    final deny = _choice(GatewayApprovalChoice.deny);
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

  for (final (outcome, label, icon) in [
    (ApprovalOutcome.once, 'Approved once', HermesIcons.check),
    (ApprovalOutcome.session, 'Approved for this session', HermesIcons.check),
    (ApprovalOutcome.always, 'Always allowed', HermesIcons.check),
    (ApprovalOutcome.deny, 'Denied', HermesIcons.close),
  ]) {
    testWidgets('"$label": the card stays in place, outlined with no fill, '
        'an outcome chip and "by you" replace the buttons', (tester) async {
      final semantics = tester.ensureSemantics();
      final harness = _Harness(_request());
      await harness.pump(tester);
      final card = tester.getRect(find.byKey(const Key('card')));
      final slot = tester.getRect(find.byKey(TerminalApprovalCard.slotKey));
      final scheme = Theme.of(tester.element(find.byKey(const Key('card'))))
          .colorScheme;
      expect(_surface(tester).color, scheme.surfaceContainerHigh);

      harness
        ..phase = ApprovalCardPhase.settled
        ..record = harness.record.withOutcome(
          outcome,
          DateTime(2026, 11, 30, 10, 42),
        );
      await harness.pump(tester);

      // Same place in the transcript; the outcome sits where the buttons were.
      expect(tester.getTopLeft(find.byKey(const Key('card'))), card.topLeft);
      expect(
        tester.getTopLeft(find.byKey(TerminalApprovalCard.slotKey)),
        slot.topLeft,
      );
      final decided = _surface(tester);
      expect(decided.color, isNull);
      expect(
        (decided.shape as RoundedRectangleBorder).side.color,
        scheme.outlineVariant,
      );
      expect(find.text(label), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(TerminalApprovalCard.outcomeKey),
          matching: find.byIcon(icon),
        ),
        findsOneWidget,
      );
      final chip = tester.widget<Container>(
        find.byKey(TerminalApprovalCard.outcomeKey),
      );
      expect(
        (chip.decoration! as BoxDecoration).color,
        outcome == ApprovalOutcome.deny
            ? scheme.errorContainer
            : scheme.primaryContainer,
      );
      expect(find.text('by you · 10:42 AM'), findsOneWidget);
      for (final choice in GatewayApprovalChoice.values) {
        expect(_choice(choice), findsNothing);
      }
      expect(find.text('Dismiss'), findsNothing);
      // Permission only, never execution.
      for (final word in ['ran', 'succeeded', 'failed']) {
        expect(find.textContaining(word), findsNothing);
      }
      expect(
        _liveLabels(tester, find.byKey(const Key('card'))),
        isNot(contains('Approve once')),
      );
      // What the user just read stays viewable, and can be folded away.
      expect(find.byType(ApprovalCodeView), findsOneWidget);
      await tester.tap(find.byKey(TerminalApprovalCard.showCommandKey));
      await tester.pump();
      expect(find.byType(ApprovalCodeView), findsNothing);
      expect(find.text('Show command'), findsOneWidget);
      expect(harness.chosen, isEmpty);
      semantics.dispose();
    });
  }

  for (final (outcome, label) in [
    (ApprovalOutcome.expired, 'Expired — not approved'),
    (ApprovalOutcome.withdrawn, 'Withdrawn — not approved'),
    (
      ApprovalOutcome.resolvedElsewhere,
      'Answered elsewhere — choice not known here',
    ),
    (ApprovalOutcome.unknown, 'Ended — outcome unknown here'),
  ]) {
    testWidgets('"$label" is a neutral chip, never "by you"', (tester) async {
      final harness = _Harness(_request());
      harness
        ..phase = ApprovalCardPhase.settled
        ..record = harness.record.withOutcome(outcome, _now);
      await harness.pump(tester);

      expect(find.text(label), findsOneWidget);
      expect(find.byKey(TerminalApprovalCard.decidedByKey), findsNothing);
      expect(find.byIcon(HermesIcons.check), findsNothing);
      expect(_choice(GatewayApprovalChoice.once), findsNothing);
    });
  }

  testWidgets('a card already decided when drawn is compact, with Show '
      'command bringing the exact command back', (tester) async {
    final harness = _Harness(_request());
    harness
      ..phase = ApprovalCardPhase.settled
      ..record = harness.record.withOutcome(
        ApprovalOutcome.session,
        DateTime(2026, 11, 30, 10, 42),
      );
    await harness.pump(tester);

    expect(find.text('Command approval'), findsOneWidget);
    expect(find.text('Approved for this session'), findsOneWidget);
    expect(find.text('by you · 10:42 AM'), findsOneWidget);
    expect(find.byType(ApprovalCodeView), findsNothing);
    expect(find.text('Counts files by extension.'), findsNothing);

    await tester.tap(find.byKey(TerminalApprovalCard.showCommandKey));
    await tester.pump();
    expect(
      tester.widget<ApprovalCodeView>(find.byType(ApprovalCodeView)).source,
      _script,
    );
    expect(find.text('Hide command'), findsOneWidget);
  });

  testWidgets('an inactive card says nothing was sent and offers nothing', (
    tester,
  ) async {
    final harness = _Harness(_request());
    harness.phase = ApprovalCardPhase.inactive;
    await harness.pump(tester);

    expect(find.text('Not active here — no answer sent'), findsOneWidget);
    expect(_choice(GatewayApprovalChoice.once), findsNothing);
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
    await tester.tap(find.byKey(TerminalApprovalCard.showCommandKey));
    await tester.pump();

    expect(find.text('Counts files by extension.'), findsOneWidget);
    expect(find.text('Command · 4 lines'), findsOneWidget);
    expect(find.text('Approved for this session'), findsOneWidget);
    expect(find.byType(ApprovalCodeView), findsNothing);
    expect(find.textContaining('import csv'), findsNothing);
    expect(
      _liveLabels(tester, find.byKey(const Key('card'))),
      isNot(contains('Approve once')),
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

  testWidgets('meets label guidelines, and every choice takes a 48dp tap '
      'target', (tester) async {
    final handle = tester.ensureSemantics();
    final harness = _Harness(_request());
    await harness.pump(tester);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    // The 44dp second row keeps a 48dp touch target (Material padded tap
    // target): a tap 2dp outside the drawn pill still lands.
    final session = _drawn(tester, GatewayApprovalChoice.session);
    expect(session.height, 44);
    await tester.tapAt(Offset(session.center.dx, session.bottom + 1.5));
    await tester.pump();
    expect(harness.chosen, [GatewayApprovalChoice.session]);
    for (final choice in [
      GatewayApprovalChoice.deny,
      GatewayApprovalChoice.once,
    ]) {
      expect(tester.getSize(_choice(choice)).height, greaterThanOrEqualTo(48));
    }
    handle.dispose();
  });
}
