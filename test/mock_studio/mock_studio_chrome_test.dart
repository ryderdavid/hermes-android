import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/buttons.dart';

import 'fake_studio_page.dart';
import 'studio_harness.dart';

void main() {
  testWidgets('switchers change the view, never the revision', (tester) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    await tester.tap(find.byKey(const Key('mock-state-empty')));
    await tester.pump();
    expect(h.page.of('view').last['state'], 'empty');
    await tester.tap(find.byKey(const Key('mock-width-expanded')));
    await tester.pump();
    expect(h.page.of('view').last['width_class'], 'expanded');
    expect(h.page.of('render'), hasLength(1));
    expect(find.text('r2 · 0 B'), findsNothing);
  });

  testWidgets('the revision chip shows the revision and the patch size', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(
      tester,
      envelope: mockEnvelope(
        revision: 4,
        payload: {
          ...threadsPayload(),
          'ops': [
            {'op': 'replace_text', 'mid': 'row_2', 'value': 'Rotate keys'},
          ],
        },
      ),
    );
    expect(find.textContaining(RegExp(r'^r4 · \d+ B$')), findsOneWidget);
  });

  testWidgets('every control is at least 48dp', (tester) async {
    final h = StudioHarness();
    await h.pump(tester);
    for (final finder in [
      find.byType(ConnectedButtonView),
      find.byKey(const Key('mock-comment-toggle')),
      find.byKey(const Key('mock-revision-chip')),
    ]) {
      for (final element in finder.evaluate()) {
        final size = (element.renderObject! as RenderBox).size;
        expect(size.height, greaterThanOrEqualTo(48), reason: '$finder');
      }
    }
  });

  testWidgets('TalkBack reads the Comment toggle and its state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final h = StudioHarness();
    await h.pump(tester);
    final toggle = find.byKey(const Key('mock-comment-toggle'));
    expect(
      tester.getSemantics(toggle),
      matchesSemantics(
        label: 'Comment',
        isButton: true,
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
      ),
    );
    await h.commentMode(tester);
    expect(
      tester.getSemantics(toggle),
      matchesSemantics(
        label: 'Comment',
        isButton: true,
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
      ),
    );
    // The switchers say what they are and which segment is selected.
    expect(
      tester.getSemantics(find.byKey(const Key('mock-state-populated'))),
      matchesSemantics(
        label: 'Populated',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('the findings sheet lists a refused attempt', (tester) async {
    final h = StudioHarness();
    await h.pump(tester);
    expect(find.byKey(const Key('mock-findings')), findsNothing);
    h.binding.applyEvent('ui.mock.refused', {
      'name': 'coordinator-threads',
      'surface_id': 's_m0c4d1e5f6a7',
      'failures': [
        {
          'rule': 'SLOP-01',
          'text': 'No emoji as icons',
          'mids': ['fab'],
        },
        {'rule': 'REQ-3', 'text': 'Error state needs a time', 'mids': []},
      ],
    });
    await tester.pump();
    await tester.tap(find.byKey(const Key('mock-findings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mock-finding-SLOP-01')), findsOneWidget);
    expect(find.byKey(const Key('mock-finding-REQ-3')), findsOneWidget);
    expect(find.textContaining('fab'), findsOneWidget);
    // A new revision answers it.
    h.binding.noteSnapshot({
      'surface': {
        'surface_id': 's_m0c4d1e5f6a7',
        'renderer': 'mock',
        'payload': threadsPayload(),
      },
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mock-finding-SLOP-01')), findsNothing);
  });

  testWidgets('chrome fits 360dp at 200% text', (tester) async {
    final h = StudioHarness();
    h.envelope = mockEnvelope(
      payload: {
        ...threadsPayload(),
        'targets': ['android-m3e', 'ios-26', 'macos-26', 'web-saas'],
      },
    );
    await h.pump(tester, size: const Size(360, 800), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('mock-platform-group')), findsOneWidget);
  });
}
