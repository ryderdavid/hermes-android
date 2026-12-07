import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_comments.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1x1 PNGs in three colours, for poster strips.
final List<Uint8List> posterPngs = [
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGOomHDiPwAGJALQqqjm1AAAAABJRU5ErkJggg==',
  ),
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGM4ceLSfwAIIANi7Kp5MQAAAABJRU5ErkJggg==',
  ),
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGO4U5H3HwAGuALCzRRZ1QAAAABJRU5ErkJggg==',
  ),
];

/// The three compact posters of [pack] the payload lists.
List<Map<String, dynamic>> posterRefs({String pack = 'android-m3e'}) => [
  for (final state in ['populated', 'empty', 'error'])
    {
      'poster_id': 'p_${pack}_$state',
      'pack': pack,
      'state': state,
      'width_class': 'compact',
    },
];

/// A MockStudio gateway that records its calls.
class FakeMockGateway implements MockGateway {
  FakeMockGateway({this.supported = true, this.postersFail = false});

  bool supported;
  bool postersFail;
  final calls = <(String, Map<String, dynamic>)>[];
  final changes = ChangeNotifier();
  List<MockFinding> waiveLeaves = const [];

  @override
  bool get mockSupported => supported;

  @override
  Listenable get supportChanges => changes;

  @override
  Future<Uint8List> getPoster(String surfaceId, String posterId) async {
    calls.add((MockRpc.posterGet, {'poster_id': posterId}));
    if (postersFail) throw StateError('poster_unavailable');
    final state = posterId.split('_').last;
    return posterPngs[['populated', 'empty', 'error'].indexOf(state) % 3];
  }

  @override
  Future<List<MockFinding>> waive({
    required String surfaceId,
    required String rule,
    required String reason,
  }) async {
    calls.add((
      MockRpc.waive,
      {'surface_id': surfaceId, 'rule': rule, 'reason': reason},
    ));
    return waiveLeaves;
  }

  /// The surface id a first render stored by a waiver gets.
  String storedSurfaceId = 's_m0c4d1e5f6a7';

  /// Runs while a waive is in flight (the gateway publishes a stored
  /// revision before it answers).
  void Function()? whileWaiving;

  @override
  Future<({List<MockFinding> failures, String? surfaceId})> waiveFirstRender({
    required String name,
    required String rule,
    required String reason,
  }) async {
    calls.add((MockRpc.waive, {'name': name, 'rule': rule, 'reason': reason}));
    whileWaiving?.call();
    return (
      failures: waiveLeaves,
      surfaceId: waiveLeaves.isEmpty ? storedSurfaceId : null,
    );
  }

  @override
  Future<void> unwaive({
    required String surfaceId,
    required String rule,
  }) async =>
      calls.add((MockRpc.unwaive, {'surface_id': surfaceId, 'rule': rule}));

  @override
  Future<void> setTargets({
    required String surfaceId,
    required List<String> targets,
  }) async => calls.add((
    MockRpc.targets,
    {'surface_id': surfaceId, 'targets': targets},
  ));
}

/// A comment store over the test's mocked preferences.
MockCommentStore testCommentStore() =>
    MockCommentStore(scope: 'test', prefs: SharedPreferences.getInstance());
