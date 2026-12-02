import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_messages.dart';

const _channel = 'c2FtcGxlLWNoYW5uZWwtaWQtMDEyMzQ1Njc4OQ';

String _msg(String type, [Map<String, dynamic> fields = const {}]) =>
    jsonEncode({'v': 1, 'channel': _channel, 'type': type, ...fields});

/// One valid message per page-to-app type in the contract.
final Map<String, Map<String, dynamic>> _valid = {
  'ready': {'engine': 'reactflow', 'engine_version': '12.12.1'},
  'ops': {
    'ops': [
      {
        'op': 'update',
        'id': 'n1',
        'patch': {'x': 40},
      },
    ],
    'local_seq': 1,
    'base_revision': 4,
  },
  'selection': {
    'ids': ['n1', 'n2'],
    'labels': ['One', 'Two'],
  },
  'action': {'name': 'open_ref', 'element_id': 'n1'},
  'viewport': {'x': -12.5, 'y': 0, 'zoom': 1.25},
  'export_result': {'id': 'e1', 'png_data_url': 'data:image/png;base64,AAAA'},
  'ref_options_request': {'id': 'r1'},
  'ui_state': {'dialog': true},
  'error': {'message': 'something broke'},
};

/// For each type, changes that must make the message fail the schema.
final Map<String, List<Map<String, dynamic>>> _broken = {
  'ready': [
    {'engine': null},
    {'engine': 7},
    {'engine': ''},
    {'engine_version': null},
    {'engine_version': 'x' * 129},
  ],
  'ops': [
    {'ops': null},
    {'ops': 'create'},
    {'ops': <Object>[]},
    {
      'ops': ['create'],
    },
    {
      'ops': [
        {'op': 'exec'},
      ],
    },
    {
      'ops': [
        {'id': 'n1'},
      ],
    },
    {'local_seq': null},
    {'local_seq': '1'},
    {'local_seq': -1},
    {'local_seq': 1.5},
    {'base_revision': null},
    {'base_revision': -3},
  ],
  'selection': [
    {'ids': null},
    {'ids': 'n1'},
    {
      'ids': [1, 2],
    },
    {
      'ids': ['n1'],
    },
    {'labels': null},
    {
      'labels': ['One', 2],
    },
    {
      'ids': ['', 'n2'],
    },
  ],
  'action': [
    {'name': 'delete_everything'},
    {'name': null},
    {'element_id': null},
    {'element_id': ''},
    {'element_id': 4},
  ],
  'viewport': [
    {'x': null},
    {'x': '1'},
    {'y': null},
    {'zoom': null},
    {'zoom': 0},
    {'zoom': -1},
    {'zoom': 'big'},
  ],
  'export_result': [
    {'id': null},
    {'id': ''},
    {'png_data_url': null},
    {'png_data_url': 'data:text/html;base64,AAAA'},
    {'png_data_url': 'https://example.com/x.png'},
  ],
  'ref_options_request': [
    {'id': null},
    {'id': ''},
    {'id': 7},
  ],
  'ui_state': [
    {'dialog': null},
    {'dialog': 'yes'},
    {'dialog': 1},
  ],
  'error': [
    {'message': null},
    {'message': 5},
    {
      'message': {'a': 1},
    },
  ],
};

void main() {
  late TrustedHostMessageValidator validator;
  setUp(() => validator = TrustedHostMessageValidator(channelId: _channel));

  test('covers every page-to-app type in the contract', () {
    expect(_valid.keys, TrustedHostMessageValidator.pageTypes);
    expect(_broken.keys, TrustedHostMessageValidator.pageTypes);
  });

  for (final type in TrustedHostMessageValidator.pageTypes) {
    test('$type: a valid message is delivered with only its fields', () {
      final message = validator.validate(
        _msg(type, {..._valid[type]!, 'extra': 'ignored', '__proto__': {}}),
      );
      expect(message, isNotNull);
      expect(message!.type, type);
      expect(message.fields, _valid[type]);
      expect(validator.droppedTotal, 0);
    });

    for (final change in _broken[type]!) {
      test('$type: dropped when ${jsonEncode(change)}', () {
        final fields = {..._valid[type]!, ...change}
          ..removeWhere((_, v) => v == null);
        expect(validator.validate(_msg(type, fields)), isNull);
        expect(validator.dropped, {TrustedHostDropReason.schema: 1});
      });
    }
  }

  group('envelope', () {
    void expectDropped(String raw, TrustedHostDropReason reason) {
      expect(validator.validate(raw), isNull);
      expect(validator.dropped, {reason: 1});
    }

    Map<String, dynamic> base() => {
      'v': 1,
      'channel': _channel,
      'type': 'error',
      'message': 'm',
    };

    test('wrong version', () {
      expectDropped(
        jsonEncode(base()..['v'] = 2),
        TrustedHostDropReason.version,
      );
    });
    test('version as text', () {
      expectDropped(
        jsonEncode(base()..['v'] = '1'),
        TrustedHostDropReason.version,
      );
    });
    test('version as a fraction', () {
      expectDropped(
        '{"v":1.0,"channel":"$_channel","type":"error","message":"m"}',
        TrustedHostDropReason.version,
      );
    });
    test('missing version', () {
      expectDropped(
        jsonEncode(base()..remove('v')),
        TrustedHostDropReason.version,
      );
    });
    test('another document\'s channel', () {
      expectDropped(
        jsonEncode(base()..['channel'] = 'b3RoZXItZG9jdW1lbnQtY2hhbm5lbC1pZA'),
        TrustedHostDropReason.channel,
      );
    });
    test('missing channel', () {
      expectDropped(
        jsonEncode(base()..remove('channel')),
        TrustedHostDropReason.channel,
      );
    });
    test('channel of the wrong kind', () {
      expectDropped(
        jsonEncode(base()..['channel'] = [_channel]),
        TrustedHostDropReason.channel,
      );
    });
    test('unknown type', () {
      expectDropped(
        jsonEncode(base()..['type'] = 'exec'),
        TrustedHostDropReason.unknownType,
      );
    });
    test('an app-to-page type', () {
      for (final type in ['init', 'apply', 'ack', 'reject', 'set_mode']) {
        expect(validator.validate(jsonEncode(base()..['type'] = type)), isNull);
      }
      expect(validator.dropped, {TrustedHostDropReason.unknownType: 5});
    });
    test('missing type', () {
      expectDropped(
        jsonEncode(base()..remove('type')),
        TrustedHostDropReason.unknownType,
      );
    });
    test('not JSON', () {
      expectDropped('not json {', TrustedHostDropReason.malformed);
    });
    test('JSON that is not an object', () {
      expectDropped('[1,2,3]', TrustedHostDropReason.malformed);
    });
    test('empty text', () {
      expectDropped('', TrustedHostDropReason.malformed);
    });
    test('one byte over the limit', () {
      final head = jsonEncode(base()..['message'] = '');
      final pad = trustedHostMaxMessageBytes - head.length + 1;
      final raw = jsonEncode(base()..['message'] = 'A' * pad);
      expect(utf8.encode(raw).length, trustedHostMaxMessageBytes + 1);
      expectDropped(raw, TrustedHostDropReason.oversize);
    });
    test('exactly at the limit is delivered', () {
      final head = jsonEncode(base()..['message'] = '');
      final pad = trustedHostMaxMessageBytes - head.length;
      final raw = jsonEncode(base()..['message'] = 'A' * pad);
      expect(utf8.encode(raw).length, trustedHostMaxMessageBytes);
      expect(validator.validate(raw), isNotNull);
    });
    test('the limit counts bytes, not characters', () {
      // 200000 three-byte characters: under the limit in characters only.
      final raw = jsonEncode(base()..['message'] = '€' * 200000);
      expect(raw.length, lessThan(trustedHostMaxMessageBytes));
      expectDropped(raw, TrustedHostDropReason.oversize);
    });
    test('drops are counted by reason', () {
      validator
        ..validate('x')
        ..validate('y')
        ..validate(jsonEncode(base()..['v'] = 9))
        ..noteNativeDrop();
      expect(validator.dropped, {
        TrustedHostDropReason.malformed: 2,
        TrustedHostDropReason.version: 1,
        TrustedHostDropReason.native: 1,
      });
      expect(validator.droppedTotal, 4);
    });
  });
}
