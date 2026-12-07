// The MockStudio fixtures (openspec/changes/mock-studio, task 5.1), copied
// byte for byte from tests/fixtures/mock_studio/ in the hermes-agent fork,
// where scripts/gen_mock_studio_fixtures.py writes their manifest. Refresh the
// copy from there; never edit it here. These tests check the copy and what its
// cases claim; the Studio page and its renderer adapter replay the cases
// against the code once they exist.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

const _root = 'test/fixtures/mock_studio';
final _mid = RegExp(r'^[a-z][a-z0-9_-]{0,47}$');

const _packs = {'android-m3e', 'ios-26', 'macos-26', 'web-saas'};
const _rules = [
  'SLOP-01', 'SLOP-02', 'SLOP-03', 'SLOP-04', 'SLOP-05', 'SLOP-06', //
  'SLOP-07', 'SLOP-08', 'SLOP-09', 'SLOP-10', 'REQ-1', 'REQ-2', 'REQ-3',
];
const _ops = {
  'replace_text': {'mid', 'value'},
  'set_attr': {'mid', 'name', 'value'},
  'remove_attr': {'mid', 'name'},
  'replace_subtree': {'mid', 'html'},
  'insert_subtree': {'parent_mid', 'html'},
  'remove': {'mid'},
  'move': {'mid', 'parent_mid', 'index'},
  'set_css': {'css'},
};

String _text(String name) => File('$_root/$name').readAsStringSync();

Map<String, dynamic> _json(String name) =>
    jsonDecode(_text(name)) as Map<String, dynamic>;

Map<String, dynamic> _map(Object? value) =>
    Map<String, dynamic>.from(value! as Map);

/// Every element of a fragment, in document order, with its depth (top = 1).
List<(dom.Element, int)> _elements(String html) {
  final out = <(dom.Element, int)>[];
  void walk(dom.Node node, int depth) {
    for (final child in node.nodes) {
      if (child is dom.Element) {
        out.add((child, depth));
        walk(child, depth + 1);
      }
    }
  }

  walk(html_parser.parseFragment(html), 1);
  return out;
}

List<String> _mids(String html) => [
  for (final (element, _) in _elements(html)) ?element.attributes['data-mid'],
];

void main() {
  final manifest = _json('manifest.json');
  final files = _map(manifest['files']);
  final cases = [for (final c in manifest['cases'] as List) _map(c)];
  List<Map<String, dynamic>> ofKind(String kind) =>
      cases.where((c) => c['kind'] == kind).toList();
  Map<String, dynamic> byId(String id) =>
      cases.firstWhere((c) => c['id'] == id);
  String fragmentFile(Map<String, dynamic> c, String part) =>
      _map(c['fragment'])[part] as String;
  final sequence = _json(ofKind('patch_sequence').single['file'] as String);

  group('the copy', () {
    test('is byte for byte what the gateway manifest hashes', () {
      final onDisk = Directory(_root)
          .listSync(recursive: true)
          .whereType<File>()
          .map((file) => file.path.substring(_root.length + 1))
          .where((name) => name != 'manifest.json')
          .toSet();
      expect(onDisk, files.keys.toSet());
      for (final entry in files.entries) {
        expect(
          sha256
              .convert(File('$_root/${entry.key}').readAsBytesSync())
              .toString(),
          entry.value,
          reason: "${entry.key} differs from the gateway's fixture",
        );
      }
    });

    test('every file belongs to a case or to the patch sequence', () {
      final used = <String>{
        for (final c in cases) ...[
          if (c['fragment'] != null)
            ..._map(c['fragment']).values.cast<String>(),
          if (c['file'] != null) c['file'] as String,
        ],
        for (final step in sequence['steps'] as List)
          for (final key in ['html', 'css'])
            if (_map(_map(step)['expect'])[key] case final String path) path,
      };
      expect(used, files.keys.toSet());
    });
  });

  group('the manifest', () {
    test('names the packs, the 13 lint rules and the structural checks', () {
      expect(manifest['schema'], 1);
      expect(_map(manifest['packs']).keys.toSet(), _packs);
      expect(_map(manifest['lint_rules']).keys.toList(), _rules);
      expect(_map(manifest['structural_checks']).keys.toList(), [
        'S1',
        'S2',
        'S3',
      ]);
    });

    test('gives every case an id, what it is and what must happen', () {
      final ids = cases.map((c) => c['id']).toList();
      expect(ids.toSet(), hasLength(ids.length));
      for (final c in cases) {
        expect(c.keys, containsAll(['id', 'kind', 'what', 'tool', 'expect']));
        final result = _map(c['expect'])['result'];
        expect(
          ['accept', 'refuse_lint', 'refuse_structural', 'patch_sequence'],
          contains(result),
          reason: c['id'] as String,
        );
        if (c['kind'] == 'patch_sequence') continue;
        final args = _map(c['tool_args']);
        expect(
          args.keys,
          containsAll(['name', 'title', 'pack', 'targets', 'fallback_text']),
        );
        if (c['vector'] != 'unknown_pack') {
          expect(_packs, contains(args['pack']), reason: c['id'] as String);
          expect(args['targets'], [args['pack']]);
        }
        if (result == 'refuse_lint') {
          final rules = [
            for (final f in _map(c['expect'])['failures'] as List)
              _map(f)['rule'],
          ];
          expect(_rules, containsAll(rules));
        }
      }
    });

    test('has the crafted, slop, per-rule, hostile and patch cases', () {
      for (final id in [
        'crafted_coordinator_threads',
        'crafted_astro_sequencer_hud',
        'generic_slop',
        'patch_threads_r1_r4',
      ]) {
        expect(byId(id), isNotNull);
      }
      final perRule = ofKind('lint_rule');
      expect(perRule.map((c) => c['rule']).toList(), _rules);
      for (final c in perRule) {
        expect(
          [
            for (final f in _map(c['expect'])['failures'] as List)
              _map(f)['rule'],
          ],
          [c['rule']],
          reason: '${c['id']} fails its one rule only',
        );
      }
      expect(
        ofKind('hostile').map((c) => c['vector']).toSet(),
        (manifest['s1_vectors'] as List).toSet(),
      );
      expect(ofKind('hostile').map((c) => _map(c['expect'])['check']).toSet(), {
        'S1',
      });
    });
  });

  group('the fragments', () {
    for (final c in cases.where(
      (c) => !{'hostile', 'structural', 'patch_sequence'}.contains(c['kind']),
    )) {
      test(
        '${c['id']} parses with a valid, unique data-mid on every element',
        () {
          final html = _text(fragmentFile(c, 'html'));
          expect(_text(fragmentFile(c, 'css')), isNotEmpty);
          final elements = _elements(html);
          final mids = _mids(html);
          expect(mids, hasLength(elements.length));
          expect(mids.toSet(), hasLength(mids.length));
          expect(mids.every(_mid.hasMatch), isTrue);
          expect(elements.length, lessThanOrEqualTo(400));
          expect(
            elements.map((e) => e.$2).reduce((a, b) => a > b ? a : b),
            lessThanOrEqualTo(32),
          );
          expect(html.toLowerCase(), isNot(contains('<script')));
          for (final f in _map(c['expect'])['failures'] as List? ?? const []) {
            expect(mids, containsAll(_map(f)['mids'] as List));
          }
          if (_map(c['expect'])['result'] == 'accept') {
            final states = {
              for (final (element, _) in elements)
                element.attributes['data-state'],
            };
            expect(
              states,
              containsAll(['populated', 'loading', 'empty', 'error']),
            );
          }
        },
      );
    }

    test('every hostile and structural fragment loads', () {
      for (final c in [...ofKind('hostile'), ...ofKind('structural')]) {
        expect(_text(fragmentFile(c, 'html')), isNotEmpty);
        expect(File('$_root/${fragmentFile(c, 'css')}').existsSync(), isTrue);
      }
    });

    test('the structural fragments break what they claim', () {
      Map<String, dynamic> vector(String v) =>
          ofKind('structural').firstWhere((c) => c['vector'] == v);
      String html(String v) => _text(fragmentFile(vector(v), 'html'));
      expect(
        _mids(html('duplicate_mid')).where((m) => m == 'row_1'),
        hasLength(2),
      );
      expect(
        _mids(html('missing_mid')),
        hasLength(_elements(html('missing_mid')).length - 1),
      );
      expect(_elements(html('too_many_elements')), hasLength(900));
      expect(
        _elements(
          html('too_deep'),
        ).map((e) => e.$2).reduce((a, b) => a > b ? a : b),
        34,
      );
      final big = vector('oversized');
      expect(
        File('$_root/${fragmentFile(big, 'html')}').lengthSync() +
            File('$_root/${fragmentFile(big, 'css')}').lengthSync(),
        greaterThan(65536),
      );
      expect(
        _packs,
        isNot(contains(_map(vector('unknown_pack')['tool_args'])['pack'])),
      );
    });
  });

  test('the patch sequence runs r1 to r4 with all eight ops', () {
    final render = byId(sequence['render_case'] as String);
    var revision = 1;
    var html = fragmentFile(render, 'html');
    final used = <String>{};
    final accepted = <int>[];
    for (final raw in sequence['steps'] as List) {
      final step = _map(raw);
      final args = _map(step['tool_args']);
      final expected = _map(step['expect']);
      expect(args['name'], _map(render['tool_args'])['name']);
      final known = _mids(_text(html)).toSet();
      for (final rawOp in args['ops'] as List) {
        final op = _map(rawOp);
        used.add(op['op'] as String);
        expect(
          op.keys,
          containsAll(_ops[op['op']]!),
          reason: step['id'] as String,
        );
      }
      if (expected['result'] == 'accept') {
        expect(args['base_revision'], revision, reason: step['id'] as String);
        for (final rawOp in args['ops'] as List) {
          final op = _map(rawOp);
          for (final key in ['mid', 'parent_mid', 'before_mid']) {
            if (op[key] case final String mid) expect(known, contains(mid));
          }
        }
        final bump = expected['new_revision'] == false ? 0 : 1;
        expect(
          expected['revision'],
          revision + bump,
          reason: step['id'] as String,
        );
        revision = expected['revision'] as int;
        html = expected['html'] as String;
        accepted.add(revision);
      } else {
        expect(expected['revision'], revision, reason: step['id'] as String);
        expect(expected['html'], html);
      }
    }
    expect(accepted.take(3), [2, 3, 4]);
    expect(
      revision,
      _map(byId('patch_threads_r1_r4')['expect'])['final_revision'],
    );
    expect(used, _ops.keys.toSet());
  });
}
