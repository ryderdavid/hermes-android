// surface-guardrails-and-baseline task 2.3: a turn whose surface call the
// gateway refused for a local model (a tool row marked `text_only`, contract
// section 6) shows one line of secondary text under its reply.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/widgets/text_only_turn_mark.dart';

import 'goldens/golden_harness.dart' show goldenMatrix;
import 'support/l10n_test_utils.dart';

List<Map<String, dynamic>> _turn({
  Object? metadata = const {'text_only': true},
}) => [
  {'id': 1, 'role': 'user', 'content': 'Compare the three options'},
  {
    'id': 2,
    'role': 'assistant',
    'content': '',
    'tool_calls': [
      {
        'id': 'call_1',
        'type': 'function',
        'function': {'name': 'ui_render', 'arguments': '{}'},
      },
    ],
  },
  {
    'id': 3,
    'role': 'tool',
    'tool_call_id': 'call_1',
    'tool_name': 'ui_render',
    'content': '{"ok": false, "reason": "local_model"}',
    'display_metadata': ?metadata,
  },
  {'id': 4, 'role': 'assistant', 'content': 'B is the cheapest.'},
];

GatewayToolActivity get _renderCall => GatewayToolActivity(
  name: 'ui_render',
  phase: GatewayToolActivityPhase.completed,
);

List<String> _shape(List<dynamic> items) => [
  for (final item in items)
    if (item is Map<String, dynamic>)
      '${item['role']}:${item['_display_content']}'
    else if (item is ChatTextOnlyMarkItem)
      'mark'
    else
      item.runtimeType.toString(),
];

void main() {
  test('the mark is read from a map or from JSON text', () {
    expect(
      SurfaceTextOnly.isMarkedRow({
        'display_metadata': {'text_only': true, 'reaction': 'x'},
      }),
      isTrue,
    );
    expect(
      SurfaceTextOnly.isMarkedRow({'display_metadata': '{"text_only": true}'}),
      isTrue,
    );
    expect(SurfaceTextOnly.isMarkedRow({'display_metadata': '{bad'}), isFalse);
    expect(
      SurfaceTextOnly.isMarkedRow({
        'display_metadata': {'text_only': 'yes'},
      }),
      isFalse,
    );
    expect(SurfaceTextOnly.isMarkedRow({'role': 'tool'}), isFalse);
  });

  test('a folded text-only turn shows the mark right under its reply', () {
    final items = buildChatDisplayItems(
      messages: _turn(),
      toolActivities: [_renderCall],
      surfaces: true,
    );
    expect(_shape(items), [
      'user:Compare the three options',
      'ChatTurnFold',
      'assistant:B is the cheapest.',
      'mark',
    ]);
    expect(
      items.whereType<ChatTextOnlyMarkItem>().single.id,
      'text-only:message:1',
    );
  });

  test('an unfolded text-only turn still has one mark under its reply', () {
    final items = buildChatDisplayItems(
      messages: _turn(),
      toolActivities: [_renderCall],
      surfaces: true,
      foldChoice: (_) => true,
    );
    final shape = _shape(items);
    expect(shape.where((s) => s == 'mark'), hasLength(1));
    expect(shape.last, 'mark');
    expect(shape[shape.length - 2], 'assistant:B is the cheapest.');
  });

  test('a turn without steps puts the mark after its reply', () {
    final items = buildChatDisplayItems(messages: _turn(), surfaces: true);
    expect(_shape(items), [
      'user:Compare the three options',
      'assistant:B is the cheapest.',
      'mark',
    ]);
  });

  test('metadata stored as JSON text marks the turn too', () {
    final items = buildChatDisplayItems(
      messages: _turn(metadata: '{"text_only": true}'),
      surfaces: true,
    );
    expect(items.whereType<ChatTextOnlyMarkItem>(), hasLength(1));
  });

  test('a turn with no text_only row has no mark', () {
    final items = buildChatDisplayItems(
      messages: _turn(metadata: null),
      toolActivities: [_renderCall],
      surfaces: true,
    );
    expect(items.whereType<ChatTextOnlyMarkItem>(), isEmpty);
  });

  test('a running turn shows no mark until it ends', () {
    final items = buildChatDisplayItems(
      messages: _turn(),
      surfaces: true,
      turnActive: true,
    );
    expect(items.whereType<ChatTextOnlyMarkItem>(), isEmpty);
  });

  test('with surfaces off the transcript is unchanged', () {
    final items = buildChatDisplayItems(messages: _turn());
    expect(items.whereType<ChatTextOnlyMarkItem>(), isEmpty);
  });

  test('only the marked turn gets the line', () {
    final items = buildChatDisplayItems(
      messages: [
        ..._turn(),
        {'id': 5, 'role': 'user', 'content': 'And the fourth?'},
        {'id': 6, 'role': 'assistant', 'content': 'There is none.'},
      ],
      surfaces: true,
    );
    final shape = _shape(items);
    expect(shape.where((s) => s == 'mark'), hasLength(1));
    expect(
      shape.indexOf('mark'),
      shape.indexOf('assistant:B is the cheapest.') + 1,
    );
  });

  testWidgets('the mark is one text line of bodySmall in onSurfaceVariant', (
    tester,
  ) async {
    await tester.pumpWidget(
      testAppWithL10n(const Scaffold(body: TextOnlyTurnMark())),
    );
    final text = tester.widget<Text>(find.byKey(TextOnlyTurnMark.textKey));
    expect(text.data, 'Answered by a local model, text only');
    final context = tester.element(find.byKey(TextOnlyTurnMark.textKey));
    final theme = Theme.of(context);
    expect(text.style?.fontSize, theme.textTheme.bodySmall?.fontSize);
    expect(text.style?.color, theme.colorScheme.onSurfaceVariant);
    // One line of text: nothing else is drawn with it.
    expect(
      find.descendant(
        of: find.byType(TextOnlyTurnMark),
        matching: find.byType(Text),
      ),
      findsOneWidget,
    );
  });

  test('the mark meets the 4.5:1 text floor on the chat surface', () {
    // Material Expressive accessibility floors (task 2.4), light and dark,
    // blue seed and Hermes gold, with and without pure black.
    for (final variant in goldenMatrix) {
      final scheme = variant.theme.colorScheme;
      expect(
        contrastRatio(scheme.onSurfaceVariant, scheme.surface),
        greaterThanOrEqualTo(4.5),
        reason: variant.name,
      );
    }
  });
}
