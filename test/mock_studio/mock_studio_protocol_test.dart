import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_studio_protocol.dart';
import 'package:hermes_android/core/surfaces/mock/mock_studio_session.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_messages.dart';

import 'fake_studio_page.dart';

const _channel = 'dGVzdC1jaGFubmVsLWlkLTAxMjM0NTY3ODk';

String _msg(String type, Map<String, dynamic> fields) =>
    jsonEncode({'v': 1, 'channel': _channel, 'type': type, ...fields});

const _valid = <String, Map<String, dynamic>>{
  'ready': {'engine': 'mock_studio', 'engine_version': '1'},
  'rendered': {
    'surface_id': 's_1',
    'revision': 3,
    'path': 'adopted',
    'parts': [
      {'mid': 'row_2', 'label': 'Ship the canvas size hint'},
    ],
  },
  'pick': {
    'surface_id': 's_1',
    'mid': 'row_2',
    'label': 'Ship the canvas size hint',
    'box': {'x': 16, 'y': 300.5, 'w': 380, 'h': 72},
  },
  'error': {'message': 'tree_refused'},
};

const _broken = <String, Map<String, dynamic>>{
  'ready': {'engine': 'reactflow', 'engine_version': '1'},
  'rendered': {
    'surface_id': 's_1',
    'revision': 3,
    'path': 'adopted',
    'parts': [
      {'mid': 'Row 2', 'label': 'x'},
    ],
  },
  'pick': {
    'surface_id': 's_1',
    'mid': 'row_2',
    'label': 'x',
    'box': {'x': 1, 'y': 2, 'w': 'wide', 'h': 4},
  },
  'error': {'message': ''},
};

void main() {
  late TrustedHostMessageValidator validator;
  setUp(
    () => validator = TrustedHostMessageValidator(
      channelId: _channel,
      protocol: const MockStudioPageProtocol(),
    ),
  );

  test('the fixtures cover every Studio message type', () {
    expect(_valid.keys, MockStudioPageProtocol.types);
    expect(_broken.keys, MockStudioPageProtocol.types);
  });

  for (final type in MockStudioPageProtocol.types) {
    test('$type: the valid form is delivered, the broken one dropped', () {
      final ok = validator.validate(_msg(type, {..._valid[type]!, 'extra': 1}));
      expect(ok, isNotNull);
      expect(ok!.type, type);
      expect(ok.fields.containsKey('extra'), isFalse);
      expect(validator.validate(_msg(type, _broken[type]!)), isNull);
      expect(validator.dropped[TrustedHostDropReason.schema], 1);
    });
  }

  test('canvas message types are not Studio types', () {
    for (final type in ['ops', 'selection', 'action', 'export_result']) {
      expect(validator.validate(_msg(type, const {})), isNull);
    }
    expect(validator.dropped[TrustedHostDropReason.unknownType], 4);
  });

  test('a label over 200 characters and over 400 parts are dropped', () {
    expect(
      validator.validate(
        _msg('pick', {..._valid['pick']!, 'label': 'x' * 201}),
      ),
      isNull,
    );
    expect(
      validator.validate(
        _msg('rendered', {
          ..._valid['rendered']!,
          'parts': List.generate(401, (i) => {'mid': 'p$i', 'label': ''}),
        }),
      ),
      isNull,
    );
  });

  test('the native view is given the Studio type list', () async {
    final page = FakeStudioPage();
    final controller = TrustedHostController(
      backend: page,
      protocol: const MockStudioPageProtocol(),
    );
    await controller.load(mockStudioPageAsset, channelId: controller.channelId);
    expect(page.assetPath, 'assets/mock_studio/index.html');
    expect(page.allowedTypes, MockStudioPageProtocol.types);
    controller.dispose();
  });

  group('MockStudioSession', () {
    late FakeStudioPage page;
    late MockStudioSession session;
    late TrustedHostController controller;

    setUp(() async {
      page = FakeStudioPage();
      controller = TrustedHostController(
        backend: page,
        protocol: const MockStudioPageProtocol(),
      );
      session = MockStudioSession(
        surfaceId: 's_1',
        payload: MockPayload.parse(threadsPayload())!,
        revision: 3,
        view: const MockView(pack: 'android-m3e'),
      );
      await controller.load(
        mockStudioPageAsset,
        channelId: controller.channelId,
      );
      session.attach(controller);
    });

    tearDown(() {
      session.dispose();
      controller.dispose();
    });

    test('sends the mock once the page is ready, then views', () async {
      session.setView(const MockView(pack: 'ios-26'));
      expect(page.sent, isEmpty);
      page.ready();
      await pumpEventQueue();
      final render = page.of('render').single;
      expect(render['surface_id'], 's_1');
      expect(render['revision'], 3);
      expect(render['view'], {
        'pack': 'ios-26',
        'state': 'populated',
        'width_class': 'compact',
        'theme': 'light',
      });
      expect((render['tree'] as List).length, greaterThan(3));
      session.setView(const MockView(pack: 'ios-26', state: MockState.empty));
      await pumpEventQueue();
      expect(page.of('view').single, containsPair('state', 'empty'));
      expect(page.of('view').single, containsPair('surface_id', 's_1'));
    });

    test('drops page messages about another surface', () async {
      page.ready();
      page.say('rendered', {..._valid['rendered']!, 'surface_id': 's_other'});
      page.say('pick', {..._valid['pick']!, 'surface_id': 's_other'});
      await pumpEventQueue();
      expect(session.parts, isEmpty);
      expect(session.droppedForOtherSurface, 2);
    });

    test('keeps parts of the current revision and relays picks', () async {
      final picks = <MockPick>[];
      session.picks.listen(picks.add);
      session.setCommentMode(true);
      page.ready();
      page.say('rendered', {..._valid['rendered']!, 'revision': 2});
      await pumpEventQueue();
      expect(session.parts, isEmpty);
      page.say('rendered', _valid['rendered']!);
      page.say('pick', _valid['pick']!);
      await pumpEventQueue();
      expect(session.parts.single.mid, 'row_2');
      expect(picks.single.mid, 'row_2');
      expect(picks.single.box.height, 72);
    });

    test('with Comment mode off nothing is picked', () async {
      final picks = <MockPick>[];
      session.picks.listen(picks.add);
      page.ready();
      page.say('pick', _valid['pick']!);
      await pumpEventQueue();
      expect(picks, isEmpty);
      expect(page.of('comment_mode').single['on'], isFalse);
    });

    test('a kept page that said ready gets the mock on attach', () async {
      page.ready();
      await pumpEventQueue();
      session.detach();
      final next = MockStudioSession(
        surfaceId: 's_2',
        payload: MockPayload.parse(threadsPayload())!,
        revision: 1,
        view: const MockView(pack: 'android-m3e'),
      )..setPins(const [MockPin(1, 'row_2', 'unsent')]);
      next.attach(controller);
      await pumpEventQueue();
      expect(page.of('render').last['surface_id'], 's_2');
      expect(page.of('pins').last['pins'], [
        {'n': 1, 'mid': 'row_2', 'status': 'unsent'},
      ]);
      next.dispose();
    });

    test('a new revision is sent as a new render', () async {
      page.ready();
      await pumpEventQueue();
      session.update(MockPayload.parse(threadsPayload())!, 4);
      await pumpEventQueue();
      expect(page.of('render').map((m) => m['revision']), [3, 4]);
    });
  });

  test('MockPayload refuses what is not a mock', () {
    expect(MockPayload.parse(null), isNull);
    expect(MockPayload.parse({'pack': 'windows-11', 'tree': []}), isNull);
    expect(MockPayload.parse({'pack': 'ios-26', 'tree': 'x'}), isNull);
    final p = MockPayload.parse({
      'pack': 'ios-26',
      'tree': [],
      'targets': ['x'],
    });
    expect(p!.targets, ['ios-26']);
    expect(MockWidthClass.forWidth(599), MockWidthClass.compact);
    expect(MockWidthClass.forWidth(600), MockWidthClass.medium);
    expect(MockWidthClass.forWidth(840), MockWidthClass.expanded);
  });
}
