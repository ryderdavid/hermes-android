import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';

import 'fake_studio_page.dart';
import 'studio_harness.dart';

void main() {
  void refuse(StudioHarness h) => h.binding.applyEvent('ui.mock.refused', {
    'name': 'coordinator-threads',
    'surface_id': 's_m0c4d1e5f6a7',
    'failures': [
      {
        'rule': 'SLOP-01',
        'text': 'No emoji as icons',
        'mids': ['fab'],
      },
    ],
  });

  Future<void> openWaive(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('mock-findings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mock-waive-SLOP-01')));
    await tester.pumpAndSettle();
  }

  testWidgets('an empty reason cannot waive', (tester) async {
    final h = StudioHarness();
    await h.pump(tester);
    refuse(h);
    await tester.pump();
    await openWaive(tester);
    expect(find.byKey(const Key('mock-waive-dialog')), findsOneWidget);
    FilledButton confirm() =>
        tester.widget(find.byKey(const Key('mock-waive-confirm')));
    expect(confirm().onPressed, isNull);
    await tester.enterText(find.byKey(const Key('mock-waive-reason')), '   ');
    await tester.pump();
    expect(confirm().onPressed, isNull);
    // At most 200 characters.
    final field = tester.widget<TextField>(
      find.byKey(const Key('mock-waive-reason')),
    );
    expect(field.maxLength, mockMaxWaiverReasonChars);
    expect(h.gateway.calls.where((c) => c.$1 == MockRpc.waive), isEmpty);
  });

  testWidgets('a reason sends ui.mock.waive and clears the findings', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(tester);
    refuse(h);
    await tester.pump();
    await openWaive(tester);
    await tester.enterText(
      find.byKey(const Key('mock-waive-reason')),
      'the emoji is the brand',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('mock-waive-confirm')));
    await tester.pumpAndSettle();
    final waive = h.gateway.calls.singleWhere((c) => c.$1 == MockRpc.waive);
    expect(waive.$2, {
      'surface_id': 's_m0c4d1e5f6a7',
      'rule': 'SLOP-01',
      'reason': 'the emoji is the brand',
    });
    expect(find.byKey(const Key('mock-finding-SLOP-01')), findsNothing);
    expect(find.byKey(const Key('mock-findings')), findsNothing);
  });

  testWidgets('waived rules are listed with their reason and can be removed', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(
      tester,
      envelope: mockEnvelope(
        payload: {
          ...threadsPayload(),
          'waivers': [
            {
              'rule': 'SLOP-01',
              'reason': 'the emoji is the brand',
              'at': '2026-12-07T21:20:00Z',
            },
          ],
        },
      ),
    );
    await tester.tap(find.byKey(const Key('mock-revision-chip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mock-waiver-SLOP-01')), findsOneWidget);
    expect(find.text('the emoji is the brand'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mock-unwaive-SLOP-01')));
    await tester.pump();
    expect(h.gateway.calls.singleWhere((c) => c.$1 == MockRpc.unwaive).$2, {
      'surface_id': 's_m0c4d1e5f6a7',
      'rule': 'SLOP-01',
    });
  });

  testWidgets('a waive that still fails updates the findings', (tester) async {
    final h = StudioHarness();
    h.gateway.waiveLeaves = const [MockFinding('REQ-3', 'needs a time', [])];
    await h.pump(tester);
    refuse(h);
    await tester.pump();
    await openWaive(tester);
    await tester.enterText(find.byKey(const Key('mock-waive-reason')), 'brand');
    await tester.pump();
    await tester.tap(find.byKey(const Key('mock-waive-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mock-finding-SLOP-01')), findsNothing);
    expect(find.byKey(const Key('mock-finding-REQ-3')), findsOneWidget);
  });
}
