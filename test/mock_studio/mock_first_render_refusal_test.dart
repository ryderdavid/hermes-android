// hmy-b9hc.4.6: a first render the lint rules refused has no mock and no
// Studio. It is drawn at its mock_render call with the failing rules and the
// waive action (design MS3b, "A refused first render").
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_surfaces.dart';
import '../support/l10n_test_utils.dart';
import 'fake_mock_gateway.dart';
import 'fake_studio_page.dart';

const _call = 'call_r1';
final _refusalKey = ChatMockBinding.refusedRenderKey(_call);

/// The `tool.complete` of a refused mock_render: the tool error the gateway
/// returns (`tools/mock_tools.py`), with the call's arguments.
Map<String, dynamic> _refused({
  List<String> rules = const ['SLOP-01', 'REQ-3'],
}) => {
  'tool_id': _call,
  'name': 'mock_render',
  'args': const {'name': 'coordinator-threads', 'title': 'Coordinator threads'},
  'result': {
    'error': 'Refused by ${rules.length} lint rules; nothing was stored.',
    'reason': 'lint_failed',
    'failures': [
      for (final rule in rules)
        {
          'rule': rule,
          'text': 'Rule $rule',
          'mids': ['fab'],
        },
    ],
  },
};

ChatSurfacesBinding _binding(FakeMockGateway mocks) {
  final binding = ChatSurfacesBinding(
    gateway: FakeSurfacesGateway(),
    localState: SurfaceLocalStateStore(
      scope: 'mock-refusal',
      preferences: SharedPreferences.getInstance(),
    ),
  );
  binding.mock.gateway = mocks;
  addTearDown(binding.dispose);
  return binding;
}

Future<void> _pump(WidgetTester tester, ChatSurfacesBinding binding) async {
  await tester.pumpWidget(
    testAppWithL10n(
      Scaffold(
        body: ListenableBuilder(
          listenable: binding,
          builder: (context, _) => ListView(
            children: [
              for (final id in binding.surfaceToolCalls.values)
                ?binding.buildItem(context, ChatSurfaceItem(surfaceId: id)),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _waive(WidgetTester tester, String rule, String reason) async {
  await tester.tap(find.byKey(const Key('mock-refusal-findings')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('mock-waive-$rule')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('mock-waive-reason')), reason);
  await tester.pump();
  await tester.tap(find.byKey(const Key('mock-waive-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  test('the refusal takes its call\'s place in the transcript', () {
    final binding = _binding(FakeMockGateway());
    binding.noteToolEvent('tool.complete', _refused());
    expect(binding.surfaceToolCalls, {_call: _refusalKey});
    expect(binding.liveSurfaces, isEmpty);

    final call = GatewayToolActivity(
      name: 'mock_render',
      toolId: _call,
      phase: GatewayToolActivityPhase.completed,
    );
    final items = buildChatDisplayItems(
      messages: [
        {'id': 1, 'role': 'user', 'content': 'Mock the threads screen'},
        {'id': 2, 'role': 'assistant', 'content': ''},
      ],
      toolActivities: [call],
      surfaces: true,
      surfaceToolCalls: binding.surfaceToolCalls,
    );
    expect(items.whereType<ChatSurfaceItem>().single.surfaceId, _refusalKey);
    expect(items.whereType<ChatActivityStep>(), isEmpty);

    // The stored row of the call keeps it there after the turn.
    final stored = buildChatDisplayItems(
      messages: [
        {'id': 1, 'role': 'user', 'content': 'Mock the threads screen'},
        {
          'id': 2,
          'role': 'tool',
          'tool_call_id': _call,
          'tool_name': 'mock_render',
          'content': '{"error": "Refused", "reason": "lint_failed"}',
        },
      ],
      toolActivities: [call],
      surfaces: true,
      surfaceToolCalls: binding.surfaceToolCalls,
    );
    expect(stored.whereType<ChatSurfaceItem>().single.surfaceId, _refusalKey);
  });

  test('other refusals of mock_render are ordinary tool rows', () {
    final binding = _binding(FakeMockGateway());
    binding
      ..noteToolEvent('tool.complete', {
        'tool_id': 'call_x',
        'name': 'mock_render',
        'args': const {'name': 'coordinator-threads'},
        'result': {'error': 'S1', 'reason': 'structural'},
      })
      ..noteToolEvent('tool.complete', {
        ..._refused(),
        'args': const <String, dynamic>{},
      });
    expect(binding.surfaceToolCalls, isEmpty);
  });

  testWidgets('the card lists the failing rules and waiving stores the mock '
      'in the refusal\'s place', (tester) async {
    final mocks = FakeMockGateway();
    final binding = _binding(mocks);
    binding.noteToolEvent('tool.complete', _refused());
    await _pump(tester, binding);

    expect(find.byKey(const Key('mock-refusal-$_call')), findsOneWidget);
    expect(find.text('Coordinator threads'), findsOneWidget);
    expect(find.textContaining('SLOP-01, REQ-3'), findsOneWidget);

    // The gateway still fails REQ-3: the card and the sheet say so.
    mocks.waiveLeaves = const [MockFinding('REQ-3', 'Rule REQ-3', [])];
    await _waive(tester, 'SLOP-01', 'the emoji is the brand');
    expect(mocks.calls.single.$1, MockRpc.waive);
    expect(mocks.calls.single.$2, {
      'name': 'coordinator-threads',
      'rule': 'SLOP-01',
      'reason': 'the emoji is the brand',
    });
    expect(find.byKey(const Key('mock-finding-SLOP-01')), findsNothing);
    expect(find.byKey(const Key('mock-finding-REQ-3')), findsOneWidget);
    expect(find.byKey(const Key('mock-waiver-SLOP-01')), findsOneWidget);
    // No mock holds the waiver yet: it cannot be removed here.
    expect(find.byKey(const Key('mock-unwaive-SLOP-01')), findsNothing);

    // Now it passes: the attempt is stored and drawn at the refused call.
    mocks.waiveLeaves = const [];
    await tester.tap(find.byKey(const Key('mock-waive-REQ-3')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('mock-waive-reason')),
      'shown in a later state',
    );
    await tester.pump();
    // The gateway publishes the stored revision before it answers.
    mocks.whileWaiving = () => binding.applyEvent(SurfaceEventType.snapshot, {
      'surface': mockEnvelopeJson(revision: 1),
    });
    await tester.tap(find.byKey(const Key('mock-waive-confirm')));
    await tester.pumpAndSettle();
    expect(mocks.calls.last.$2['rule'], 'REQ-3');
    expect(binding.surfaceToolCalls, {_call: 's_m0c4d1e5f6a7'});
    expect(binding.mock.refusedRender(_refusalKey), isNull);
    expect(find.byKey(const Key('mock-inspector')), findsNothing);
    expect(find.byKey(const Key('mock-refusal-$_call')), findsNothing);
  });

  testWidgets('a later render of the same name settles the refusal', (
    tester,
  ) async {
    final binding = _binding(FakeMockGateway());
    binding.noteToolEvent('tool.complete', _refused());
    await _pump(tester, binding);
    expect(find.byKey(const Key('mock-refusal-$_call')), findsOneWidget);

    // The model fixed the rules itself: the gateway no longer holds the
    // refused attempt, and the refused call is a tool row again.
    binding.applyEvent(SurfaceEventType.snapshot, {
      'surface': mockEnvelopeJson(revision: 1),
    });
    await tester.pumpAndSettle();
    expect(binding.mock.refusedRender(_refusalKey), isNull);
    expect(binding.surfaceToolCalls, isEmpty);
    expect(find.byKey(const Key('mock-refusal-$_call')), findsNothing);
  });
}
