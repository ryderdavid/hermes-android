import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';

/// The gateway's `vega_lite_render/<name>` fixture.
Map<String, dynamic> vegaLiteFixture(String name) =>
    jsonDecode(
          File(
            'test/fixtures/ui_surfaces/gateway/vega_lite_render/$name.json',
          ).readAsStringSync(),
        )
        as Map<String, dynamic>;

/// The heatmap envelope the gateway sends (`valid_view`).
Map<String, dynamic> vegaLiteEnvelopeJson() =>
    vegaLiteFixture('valid_view')['envelope'] as Map<String, dynamic>;

SurfaceEnvelope vegaLiteEnvelope() =>
    SurfaceEnvelope.parse(vegaLiteEnvelopeJson())!;

/// Stands in for the platform view and plays the Vega-Lite page's side of
/// the bridge.
class FakeVegaPage implements TrustedHostBackend {
  final raw = StreamController<String>.broadcast();
  final sent = <Map<String, dynamic>>[];
  String? channelId;
  String? assetPath;
  List<String>? allowedTypes;
  bool disposed = false;

  @override
  Widget buildView(BuildContext context) =>
      const SizedBox.expand(key: Key('fake-vega-page'));

  @override
  Future<bool> load({
    required String assetPath,
    required String channelId,
    required List<String> allowedTypes,
    required Map<String, String> query,
  }) async {
    this.assetPath = assetPath;
    this.channelId = channelId;
    this.allowedTypes = allowedTypes;
    return true;
  }

  @override
  Future<bool> send(String json) async {
    sent.add(jsonDecode(json) as Map<String, dynamic>);
    return true;
  }

  void say(String type, [Map<String, dynamic> fields = const {}]) => raw.add(
    jsonEncode({'v': 1, 'channel': channelId, 'type': type, ...fields}),
  );

  void ready() =>
      say('ready', {'engine': 'vega_lite', 'engine_version': '5.23.0'});

  List<Map<String, dynamic>> get renders =>
      sent.where((m) => m['type'] == 'render').toList();

  @override
  Stream<String> get rawMessages => raw.stream;
  @override
  Stream<void> get nativeDrops => const Stream.empty();
  @override
  Stream<void> get gone => const Stream.empty();

  @override
  Future<void> dispose() async => disposed = true;
}

/// A gateway that holds one surface and takes no action.
class FakeVegaGateway implements SurfacesGateway {
  FakeVegaGateway(this.envelope);

  final Map<String, dynamic> envelope;

  @override
  bool get supported => true;

  @override
  Listenable? get supportChanges => null;

  @override
  Future<SurfaceEnvelope> getSurface(String surfaceId) async =>
      SurfaceEnvelope.parse(envelope)!;

  @override
  Future<SurfaceActionResult> sendAction({
    required String surfaceId,
    required int revision,
    required String action,
    required String requestId,
    required Map<String, dynamic> context,
  }) => throw UnimplementedError('a Vega-Lite view sends no action');
}

/// The weekly numbers the page's poster spec draws (web/vega_lite/e2e/
/// specs.ts SIMPLE), with a label for as_of so a golden does not depend on
/// the clock. The page's posters of it are test/fixtures/vega_lite/posters/.
Map<String, dynamic> simpleVegaLitePayload() => {
  'provenance': 'measured',
  'unit': 'ms',
  'as_of': 'bench, 2026-12-07',
  'spec': {
    'data': {
      'values': [
        for (final (week, ms) in [(1, 120), (2, 112), (3, 104), (4, 98)])
          {'week': week, 'ms': ms, 'suite': 'render'},
        for (final (week, ms) in [(1, 80), (2, 76), (3, 71), (4, 69)])
          {'week': week, 'ms': ms, 'suite': 'sync'},
      ],
    },
    'mark': 'line',
    'encoding': {
      'x': {'field': 'week', 'type': 'quantitative'},
      'y': {'field': 'ms', 'type': 'quantitative'},
      'color': {'field': 'suite', 'type': 'nominal'},
    },
  },
};

SurfaceEnvelope simpleVegaLiteEnvelope() => SurfaceEnvelope(
  surfaceId: 's_vega_simple',
  name: 'bench_weeks',
  renderer: 'vega_lite',
  rendererVersion: '5',
  revision: 1,
  title: 'Median time by week (Vega-Lite)',
  fallbackText:
      'render fell from 120 to 98 ms over four weeks; sync from 80 '
      'to 69 ms.',
  status: SurfaceStatus.ready,
  actions: const [],
  payload: simpleVegaLitePayload(),
);

/// The page's poster of [simpleVegaLitePayload] in [variant]'s theme.
Uint8List simpleVegaLitePoster(String variant) => File(
  'test/fixtures/vega_lite/posters/simple_$variant.png',
).readAsBytesSync();
