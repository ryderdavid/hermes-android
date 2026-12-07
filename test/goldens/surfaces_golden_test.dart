import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import '../support/fake_surfaces.dart';
import 'golden_harness.dart';

/// The surface card chrome in each of its states, over a plain scaffold. The
/// drawn states use a stand-in renderer; the real A2UI cards have their own
/// goldens.
Widget _page(List<Widget> cards) => Scaffold(
  appBar: AppBar(title: const Text('Surface cards')),
  body: ListView(
    padding: const EdgeInsets.symmetric(vertical: 8),
    children: cards,
  ),
);

SurfaceRendererRegistry _registry() =>
    SurfaceRendererRegistry([FakeSurfaceRenderer()]);

Widget _card(
  String id, {
  String title = 'Option comparison',
  SurfaceEnvelope? envelope,
  SurfaceStatus? status,
  bool loading = false,
  SurfaceLoadFailure? failure,
  String? notice,
  bool noticeIsError = false,
  SurfaceRendererRegistry? registry,
  SurfaceSizeHint? sizeHint,
}) => SurfaceCard(
  surfaceId: id,
  title: title,
  fallbackText:
      'Three options. A: 40 GBP a month, 2 TB. B: 28 GBP a month, 1 TB. '
      'C: 55 GBP a month, 4 TB. B is cheapest. (as of 14:02)',
  status: status ?? envelope?.status ?? SurfaceStatus.ready,
  registry: registry ?? _registry(),
  envelope: envelope,
  loading: loading,
  failure: failure,
  onAction: (_, _) {},
  notice: notice,
  noticeIsError: noticeIsError,
  sizeHint: sizeHint,
);

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('surface card drawn states ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _page([
          _card(
            's_ready',
            envelope: fakeEnvelope(
              payload: const {'body': 'B is cheapest: 28 GBP a month, 1 TB.'},
            ),
          ),
          _card(
            's_streaming',
            title: 'Deploy progress',
            envelope: fakeEnvelope(
              status: SurfaceStatus.streaming,
              payload: const {'body': 'Building the image…'},
            ),
          ),
          _card(
            's_notice',
            envelope: fakeEnvelope(
              payload: const {'body': 'B is cheapest: 28 GBP a month, 1 TB.'},
            ),
            notice: "That didn't go through. Try again.",
            noticeIsError: true,
          ),
        ]),
        variant: variant,
        settle: false,
      );
      await matchGolden(
        tester,
        'surfaces/surface_card_drawn_${variant.name}.png',
      );
    });

    testWidgets('surface card fallback states ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _page([
          _card('s_unsupported', envelope: fakeEnvelope(renderer: 'canvas')),
          _card(
            's_failed',
            envelope: fakeEnvelope(),
            registry: SurfaceRendererRegistry([
              FakeSurfaceRenderer(mode: FakeRenderMode.reportFailure),
            ]),
          ),
          _card(
            's_removed',
            envelope: fakeEnvelope(status: SurfaceStatus.removed),
          ),
          _card(
            's_error',
            // No payload held: a form that closed with its payload held is
            // drawn as the closed form, not as this fallback.
            envelope: fakeEnvelope(status: SurfaceStatus.error, payload: null),
          ),
        ]),
        variant: variant,
      );
      await matchGolden(
        tester,
        'surfaces/surface_card_fallback_${variant.name}.png',
      );
    });

    testWidgets('surface card loading states ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _page([
          _card('s_loading', loading: true),
          _card('s_unavailable', failure: SurfaceLoadFailure.unavailable),
        ]),
        variant: variant,
      );
      await matchGolden(
        tester,
        'surfaces/surface_card_loading_${variant.name}.png',
      );
    });

    // transcript-placement-and-streaming 4.1: the room a size hint reserves,
    // as skeletons shaped like the parts, while the payload is read.
    testWidgets('surface card skeleton states ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _page([
          _card(
            's_skeleton_rows',
            title: 'Deploy progress',
            loading: true,
            sizeHint: SurfaceSizeHint.parse({
              'v': 1,
              'blocks': [
                {'kind': 'text', 'lines': 2},
                {'kind': 'rows', 'count': 3},
                {'kind': 'control', 'count': 1},
              ],
            }),
          ),
          _card(
            's_skeleton_chart',
            title: 'Monthly cost',
            loading: true,
            sizeHint: SurfaceSizeHint.parse({
              'v': 1,
              'blocks': [
                {'kind': 'text', 'lines': 1},
                {'kind': 'chart', 'aspect': 1.6},
              ],
            }),
          ),
        ]),
        variant: variant,
      );
      await matchGolden(
        tester,
        'surfaces/surface_card_skeleton_${variant.name}.png',
      );
    });
  }
}
