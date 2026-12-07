import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';

/// Stands in for the platform view and plays the Studio page's side of the
/// bridge.
class FakeStudioPage implements TrustedHostBackend {
  final raw = StreamController<String>.broadcast();
  final sent = <Map<String, dynamic>>[];
  String? channelId;
  String? assetPath;
  List<String>? allowedTypes;
  bool disposed = false;

  @override
  Widget buildView(BuildContext context) =>
      const SizedBox.expand(key: Key('fake-studio-page'));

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
      say('ready', {'engine': 'mock_studio', 'engine_version': '1'});

  List<Map<String, dynamic>> of(String type) =>
      sent.where((m) => m['type'] == type).toList();

  @override
  Stream<String> get rawMessages => raw.stream;
  @override
  Stream<void> get nativeDrops => const Stream.empty();
  final _gone = StreamController<void>.broadcast();
  @override
  Stream<void> get gone => _gone.stream;

  /// The page's process died.
  void crash() => _gone.add(null);

  @override
  Future<void> dispose() async => disposed = true;
}

/// The crafted threads fixture's node tree, as the page tests use it.
Map<String, dynamic> threadsPayload() {
  final parsed =
      jsonDecode(
            File(
              'web/mock_studio/test/fixtures/coordinator_threads.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  return {
    'pack': 'android-m3e',
    'targets': ['android-m3e'],
    'targets_source': 'inferred',
    'tree': parsed['tree'],
    'rules': parsed['rules'],
    'ops': <dynamic>[],
    'waivers': <dynamic>[],
  };
}

SurfaceEnvelope mockEnvelope({
  int revision = 2,
  Map<String, dynamic>? payload,
}) => SurfaceEnvelope.parse(
  mockEnvelopeJson(revision: revision, payload: payload),
)!;

/// The wire form of [mockEnvelope].
Map<String, dynamic> mockEnvelopeJson({
  int revision = 2,
  Map<String, dynamic>? payload,
}) => {
  'schema': 1,
  'surface_id': 's_m0c4d1e5f6a7',
  'name': 'coordinator-threads',
  'renderer': 'mock',
  'renderer_version': '1',
  'revision': revision,
  'title': 'Coordinator threads',
  'fallback_text': 'Threads list: five rows, filter chips and a FAB.',
  'status': 'ready',
  'actions': <String>[],
  'payload': payload ?? threadsPayload(),
};
