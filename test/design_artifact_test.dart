import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/chat_visual_controller.dart';
import 'package:hermes_android/core/artifacts/design_artifact.dart';
import 'package:hermes_android/core/utils/media_tags.dart';

// Fixture revision paths following design D4. No Open Design backend is
// involved: these test the app's parsing and history only.
const _root = '/Users/owner/.hermes/artifacts/design';
String _path(int n, {String project = 'proj-1', String artifact = 'brief'}) =>
    '$_root/$project/$artifact/q3-briefing.r$n.html';

Uint8List _doc(String meta) => Uint8List.fromList(
  utf8.encode('<!doctype html><html><head>$meta</head><body>x</body></html>'),
);

String _meta(String content) =>
    '<meta name="hermes-artifact" content="$content">';

void main() {
  group('DesignArtifactRef.fromPath (D4)', () {
    test('parses a helper-written path', () {
      final ref = DesignArtifactRef.fromPath(_path(2))!;
      expect(ref.projectId, 'proj-1');
      expect(ref.artifactId, 'brief');
      expect(ref.slug, 'q3-briefing');
      expect(ref.n, 2);
      expect(ref.artifactKey, 'proj-1/brief');
    });

    test('rejects non-matching paths', () {
      for (final path in [
        '/tmp/report.html',
        '$_root/proj/brief/briefing.html',
        '$_root/proj/brief/briefing.r0.html',
        '$_root/proj/brief/briefing.r01.html',
        '$_root/proj/brief/Briefing.r1.html',
        '$_root/proj/brief/briefing.r1.htm',
        '/x/design/proj/brief/briefing.r1.html', // not under artifacts/
        '$_root/pr oj/brief/briefing.r1.html',
        '$_root/${'p' * 65}/brief/briefing.r1.html',
        '$_root/proj/brief/${'s' * 49}.r1.html',
        '$_root/proj/<b>/briefing.r1.html',
      ]) {
        expect(DesignArtifactRef.fromPath(path), isNull, reason: path);
      }
    });

    test('rejects traversal attempts', () {
      for (final path in [
        '/x/artifacts/design/../design/proj/brief/briefing.r1.html',
        '$_root/proj/../brief/x/briefing.r1.html',
        '$_root/./proj/brief/briefing.r1.html',
        r'C:\h\artifacts\design\..\proj\brief\briefing.r1.html',
      ]) {
        expect(DesignArtifactRef.fromPath(path), isNull, reason: path);
      }
    });
  });

  group('parseDesignArtifactMeta (D4)', () {
    test('valid meta', () {
      final result = parseDesignArtifactMeta(
        _doc(
          _meta(
            'project=proj-1;artifact=brief;revision=od_r7;n=3;'
            'title=Q3 &amp; budget;parent=1',
          ),
        ),
      );
      final meta = (result as DesignArtifactMetaFound).meta;
      expect(meta.n, 3);
      expect(meta.parentN, 1);
      expect(meta.title, 'Q3 & budget');
      expect(meta.revisionId, 'od_r7');
      expect(meta.agreesWith(DesignArtifactRef.fromPath(_path(3))!), isTrue);
    });

    test('missing meta', () {
      expect(
        parseDesignArtifactMeta(_doc('<title>x</title>')),
        isA<DesignArtifactMetaMissing>(),
      );
    });

    test('malformed, oversized and markup-injected meta are invalid', () {
      for (final content in [
        'project=proj-1;artifact=brief;n=1', // no revision
        'project=proj-1;artifact=brief;revision=r;n=zero;title=x',
        'project=proj-1;artifact=brief;revision=r;n=1;title=${'t' * 121}',
        'project=proj-1;artifact=brief;revision=r;n=1;title=a&lt;b&gt;'
            '<script>',
        'project=proj-1;artifact=brief;revision=r;n=1;title=${'x' * 600}',
        'project=proj-1;project=other;artifact=brief;revision=r;n=1',
        'project=proj-1;artifact=brief;revision=r;n=2;parent=2',
        'garbage',
      ]) {
        expect(
          parseDesignArtifactMeta(_doc(_meta(content))),
          isA<DesignArtifactMetaInvalid>(),
          reason: content,
        );
      }
      // Two identity tags.
      expect(
        parseDesignArtifactMeta(
          _doc(
            _meta('project=p;artifact=a;revision=r;n=1;title=x') +
                _meta('project=p;artifact=a;revision=r;n=2;title=x'),
          ),
        ),
        isA<DesignArtifactMetaInvalid>(),
      );
    });

    test('meta disagreeing with the path', () {
      final meta =
          (parseDesignArtifactMeta(
                    _doc(
                      _meta(
                        'project=proj-1;artifact=brief;revision=r;n=1;title=x',
                      ),
                    ),
                  )
                  as DesignArtifactMetaFound)
              .meta;
      expect(meta.agreesWith(DesignArtifactRef.fromPath(_path(2))!), isFalse);
      expect(
        meta.agreesWith(DesignArtifactRef.fromPath(_path(1, artifact: 'b2'))!),
        isFalse,
      );
    });
  });

  group('DesignArtifactHistory (D6)', () {
    test('head is the highest N; others are superseded', () {
      final r1 = DesignArtifactRef.fromPath(_path(1))!;
      final r2 = DesignArtifactRef.fromPath(_path(2))!;
      final other = DesignArtifactRef.fromPath(_path(1, artifact: 'deck'))!;
      final history = DesignArtifactHistory([r2, r1, other, r1]);
      expect(history.revisionsOf(r1).map((r) => r.n), [1, 2]);
      expect(history.isHead(r1), isFalse);
      expect(history.isHead(r2), isTrue);
      expect(history.isHead(other), isTrue);
      expect(history.siblingsOf(r1).single.n, 2);
    });

    test('r3 made from r1 supersedes r2', () {
      final refs = [1, 2, 3].map((n) => DesignArtifactRef.fromPath(_path(n))!);
      final history = DesignArtifactHistory(refs);
      final r2 = DesignArtifactRef.fromPath(_path(2))!;
      expect(history.isHead(r2), isFalse);
      expect(history.headOf(r2).n, 3);
    });

    test('derived from transcript paths alone, no bytes', () {
      final controller = ChatVisualController();
      addTearDown(controller.dispose);
      final history = controller.historyFor([
        {'role': 'user', 'content': 'make a briefing'},
        {'role': 'assistant', 'content': 'Here.\nMEDIA:${_path(1)}'},
        {'role': 'assistant', 'content': 'Softer.\nMEDIA:${_path(2)}'},
        {'role': 'assistant', 'content': 'Other.\nMEDIA:/tmp/plain.html'},
      ]);
      final r1 = DesignArtifactRef.fromPath(_path(1))!;
      expect(history.revisionsOf(r1).length, 2);
      expect(history.isHead(r1), isFalse);
    });
  });

  group('referent context (D5)', () {
    final r2 = DesignArtifactRef.fromPath(_path(2))!;

    test('artifact block carries references only', () {
      final text = attachReferentContext(
        'soften the headline',
        ArtifactReferent(r2, isHead: true),
      );
      expect(
        text,
        'soften the headline\n\n[viewing artifact]\nproject: proj-1\n'
        'artifact: brief\nrevision: 2\nhead: yes',
      );
      expect(text, isNot(contains('MEDIA')));
      expect(stripReferentContext(text), 'soften the headline');
    });

    test('surface block', () {
      final text = attachReferentContext(
        'which is cheapest?',
        const SurfaceReferent('cmp-1', revision: 4),
      );
      expect(text, endsWith('[viewing surface]\nsurface: cmp-1\nrevision: 4'));
      expect(stripReferentContext(text), 'which is cheapest?');
    });

    test('no referent sends the text unchanged', () {
      expect(attachReferentContext('thanks', null), 'thanks');
      expect(stripReferentContext('plain [viewing artifact]'), isNotEmpty);
    });
  });

  group('ReferentSnapshot (R8)', () {
    final r1 = ArtifactReferent(
      DesignArtifactRef.fromPath(_path(1))!,
      isHead: false,
    );
    final r2 = ArtifactReferent(
      DesignArtifactRef.fromPath(_path(2))!,
      isHead: true,
    );

    test('fixed at input start, unchanged by later visibility', () {
      final snapshot = ReferentSnapshot();
      ChatReferent? visible = r2;
      snapshot.begin(() => visible);
      visible = r1; // scrolled while dictating
      snapshot.begin(() => visible);
      expect(snapshot.take(), r2);
    });

    test('cleared draft takes a new snapshot', () {
      final snapshot = ReferentSnapshot();
      snapshot.begin(() => r2);
      snapshot.clear();
      snapshot.begin(() => r1);
      expect(snapshot.referent, r1);
    });

    test('a draft begun with nothing visible carries none', () {
      final snapshot = ReferentSnapshot();
      snapshot.begin(() => null);
      expect(snapshot.active, isTrue);
      expect(snapshot.take(), isNull);
    });
  });

  group('full view sync (D11, D14)', () {
    late ChatVisualController controller;
    final r1 = DesignArtifactRef.fromPath(_path(1))!;
    final r2Path = _path(2);
    const id = 'artifact:proj-1/brief';

    setUp(() {
      controller = ChatVisualController();
      controller.openFullView(
        ArtifactFullView(
          workspaceId: id,
          ref: MediaTagRef(path: r1.path),
          design: r1,
        ),
      );
    });
    tearDown(() => controller.dispose());

    List<Map<String, dynamic>> transcript(String wire, String? reply) => [
      {'role': 'assistant', 'content': 'Here.\nMEDIA:${r1.path}'},
      {'role': 'user', 'content': wire},
      if (reply != null) {'role': 'assistant', 'content': reply},
    ];

    test('nothing above the composer before reply text arrives', () {
      final wire = attachReferentContext(
        'soften the headline',
        ArtifactReferent(r1, isHead: true),
      );
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: wire,
        referent: ArtifactReferent(r1, isHead: true),
      );
      controller.historyFor(transcript(wire, ''));
      controller.syncWithMessages(transcript(wire, ''), openWorkspaceId: id);
      expect(controller.fullViewReply.value, isNull);
    });

    test('change request: reply shown in full and r2 swaps in place', () {
      final referent = ArtifactReferent(r1, isHead: true);
      final wire = attachReferentContext('soften the headline', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: wire,
        referent: referent,
      );
      final messages = transcript(
        wire,
        'Softened the headline.\nMEDIA:$r2Path',
      );
      final swapped = controller.syncWithMessages(
        messages,
        openWorkspaceId: id,
      );
      expect(swapped, isTrue);
      expect(controller.fullView!.shown.value.path, r2Path);
      expect(controller.fullViewReply.value, 'Softened the headline.');
    });

    test('reopening an older revision after a swap keeps it on screen and '
        'as the referent (no replayed swap)', () {
      // Seen on the emulator against a real gateway: r1 -> r2 swapped in
      // full view, then r1 reopened from its superseded card. The reopen
      // reuses the artifact's workspace id, and the earlier send's swap
      // was replayed onto the new view, so "soften the headline" went out
      // as revision 2, head: yes, and the agent edited r2.
      final referent = ArtifactReferent(r1, isHead: true);
      final wire = attachReferentContext('soften the headline', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: wire,
        referent: referent,
      );
      final messages = transcript(
        wire,
        'Softened the headline.\nMEDIA:$r2Path',
      );
      controller.historyFor(messages);
      expect(
        controller.syncWithMessages(messages, openWorkspaceId: id),
        isTrue,
      );

      controller.openFullView(
        ArtifactFullView(
          workspaceId: id,
          ref: MediaTagRef(path: r1.path),
          design: r1,
        ),
      );
      expect(
        controller.syncWithMessages(messages, openWorkspaceId: id),
        isFalse,
      );
      expect(controller.fullView!.shown.value.path, r1.path);
      expect(controller.fullView!.design, r1);
      expect(
        controller.fullViewReferent(id, (_) => null),
        ArtifactReferent(r1, isHead: false),
      );
    });

    test('thanks: reply shown, no swap', () {
      final referent = ArtifactReferent(r1, isHead: true);
      final wire = attachReferentContext('thanks', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: wire,
        referent: referent,
      );
      final swapped = controller.syncWithMessages(
        transcript(wire, 'You are welcome.'),
        openWorkspaceId: id,
      );
      expect(swapped, isFalse);
      expect(controller.fullView!.shown.value.path, r1.path);
      expect(controller.fullViewReply.value, 'You are welcome.');
    });

    test('closed before the revision arrived: no swap', () {
      final referent = ArtifactReferent(r1, isHead: true);
      final wire = attachReferentContext('soften the headline', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: wire,
        referent: referent,
      );
      controller.closeFullView();
      expect(
        controller.syncWithMessages(
          transcript(wire, 'Done.\nMEDIA:$r2Path'),
          openWorkspaceId: null,
        ),
        isFalse,
      );
    });

    test('older revision: the question is shown, nothing swaps; r3 then '
        'swaps in place', () {
      // r1 open while r2 exists.
      final referent = ArtifactReferent(r1, isHead: false);
      final wire = attachReferentContext('soften the headline', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: wire,
        referent: referent,
      );
      final asked = [
        {'role': 'assistant', 'content': 'Here.\nMEDIA:${r1.path}'},
        {'role': 'assistant', 'content': 'v2\nMEDIA:$r2Path'},
        {'role': 'user', 'content': wire},
        {
          'role': 'assistant',
          'content': 'Revision 2 is the latest. Apply it to 2 or start from 1?',
        },
      ];
      expect(controller.syncWithMessages(asked, openWorkspaceId: id), isFalse);
      expect(
        controller.fullViewReply.value,
        contains('Revision 2 is the latest'),
      );

      final answer = attachReferentContext('start from revision 1', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: answer,
        referent: referent,
      );
      final r3Path = _path(3);
      final answered = [
        ...asked,
        {'role': 'user', 'content': answer},
        {
          'role': 'assistant',
          'content': 'Based on r1; r2 changes not included.\nMEDIA:$r3Path',
        },
      ];
      expect(
        controller.syncWithMessages(answered, openWorkspaceId: id),
        isTrue,
      );
      expect(controller.fullView!.shown.value.path, r3Path);
    });

    test('a second message sent before the first reply does not block the '
        'swap the first one asked for (stale/queued sends)', () {
      final referent = ArtifactReferent(r1, isHead: true);
      final edit = attachReferentContext('soften the headline', referent);
      final thanks = attachReferentContext('and thanks', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: edit,
        referent: referent,
      );
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: thanks,
        referent: referent,
      );
      final messages = [
        {'role': 'assistant', 'content': 'Here.\nMEDIA:${r1.path}'},
        {'role': 'user', 'content': edit},
        {'role': 'assistant', 'content': 'Softened.\nMEDIA:$r2Path'},
        {'role': 'user', 'content': thanks},
        {'role': 'assistant', 'content': 'Any time.'},
      ];
      expect(
        controller.syncWithMessages(messages, openWorkspaceId: id),
        isTrue,
      );
      expect(controller.fullView!.shown.value.path, r2Path);
      // The reply shown belongs to the newest message, not the first.
      expect(controller.fullViewReply.value, 'Any time.');
    });

    test('an earlier identical message\'s reply is never shown as the new '
        'reply before the new message lands (stale events)', () {
      final referent = ArtifactReferent(r1, isHead: true);
      final wire = attachReferentContext('thanks', referent);
      final earlier = [
        {'role': 'assistant', 'content': 'Here.\nMEDIA:${r1.path}'},
        {'role': 'user', 'content': wire},
        {'role': 'assistant', 'content': 'Old reply.'},
      ];
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: wire,
        referent: referent,
        messages: earlier,
      );
      controller.syncWithMessages(earlier, openWorkspaceId: id);
      expect(controller.fullViewReply.value, isNull);
      final landed = [
        ...earlier,
        {'role': 'user', 'content': wire},
      ];
      controller.syncWithMessages(landed, openWorkspaceId: id);
      expect(controller.fullViewReply.value, isNull);
      controller.syncWithMessages([
        ...landed,
        {'role': 'assistant', 'content': 'New reply.'},
      ], openWorkspaceId: id);
      expect(controller.fullViewReply.value, 'New reply.');
    });

    test('a revision of another artifact, or an older one, never swaps', () {
      final referent = ArtifactReferent(r1, isHead: true);
      final wire = attachReferentContext('soften the headline', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: wire,
        referent: referent,
      );
      const other = '/h/.hermes/artifacts/design/proj-1/deck/deck.r2.html';
      expect(
        controller.syncWithMessages(
          transcript(wire, 'Here is a deck.\nMEDIA:$other'),
          openWorkspaceId: id,
        ),
        isFalse,
      );
      expect(controller.fullView!.shown.value.path, r1.path);
    });

    test('a surface referent never swaps an artifact view', () {
      const referent = SurfaceReferent('s_cmp', revision: 3);
      final wire = attachReferentContext('drop option C', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: wire,
        referent: referent,
      );
      expect(
        controller.syncWithMessages(
          transcript(wire, 'Dropped.\nMEDIA:$r2Path'),
          openWorkspaceId: id,
        ),
        isFalse,
      );
    });
  });

  group('referent head flag at send (D10 conflict)', () {
    test('a revision that arrived mid-draft makes the snapshot non-head', () {
      final controller = ChatVisualController();
      addTearDown(controller.dispose);
      final r1 = DesignArtifactRef.fromPath(_path(1))!;
      controller.historyFor([
        {'role': 'assistant', 'content': 'MEDIA:${r1.path}'},
      ]);
      final snapshot = ArtifactReferent(r1, isHead: true);
      expect(controller.referentForSend(snapshot), snapshot);
      controller.historyFor([
        {'role': 'assistant', 'content': 'MEDIA:${r1.path}'},
        {'role': 'assistant', 'content': 'MEDIA:${_path(2)}'},
      ]);
      final sent = controller.referentForSend(snapshot)! as ArtifactReferent;
      expect(sent.ref, r1, reason: 'the referent revision never changes');
      expect(sent.isHead, isFalse);
      expect(sent.contextBlock, endsWith('revision: 1\nhead: no'));
    });

    test('surface referents and none pass through', () {
      final controller = ChatVisualController();
      addTearDown(controller.dispose);
      const surface = SurfaceReferent('s_cmp', revision: 2);
      expect(controller.referentForSend(surface), surface);
      expect(controller.referentForSend(null), isNull);
    });
  });

  group('referent leaks into secondary text (acceptance §4.3)', () {
    final r3 = DesignArtifactRef.fromPath(_path(3))!;
    String wire(String words) =>
        attachReferentContext(words, ArtifactReferent(r3, isHead: true));
    // The gateway's preview: whitespace joined, cut at 80 with "...".
    String gatewayPreview(String text) {
      final flat = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
      final joined = flat.join(' ');
      return joined.length > 80 ? '${joined.substring(0, 80)}...' : joined;
    }

    test('authored prose is kept: a mid-message or unknown-field block, '
        'and text with no block', () {
      const mid = 'I was [viewing artifact]\nproject: x\nthen it moved.\n\nok';
      expect(stripReferentContext(mid), mid);
      const unknown = 'note\n\n[viewing artifact]\nowner: me\ncolour: red';
      expect(stripReferentContext(unknown), unknown);
      expect(stripReferentContext('plain words'), 'plain words');
      expect(stripReferentContext(wire('thanks')), 'thanks');
    });

    test('malformed blocks (no blank line, extra field, five lines) stay', () {
      const noGap = 'thanks\n[viewing artifact]\nproject: p\nrevision: 1';
      expect(stripReferentContext(noGap), noGap);
      final fiveLines = '${wire('thanks')}\nhead: yes';
      expect(stripReferentContext(fiveLines), fiveLines);
    });

    test('preview: whole, cut inside the fields, cut inside the header, and '
        'the owner\'s words cut before the block', () {
      expect(stripReferentPreview(gatewayPreview(wire('thanks'))), 'thanks');
      // Cut inside the fields.
      final cutFields = gatewayPreview(
        wire('please soften the headline a bit'),
      );
      expect(cutFields, endsWith('...'));
      expect(cutFields, contains('[viewing artifact]'));
      expect(
        stripReferentPreview(cutFields),
        'please soften the headline a bit',
      );
      // Cut inside the header.
      final words = 'w' * 62;
      final cutHeader = gatewayPreview(wire(words));
      expect(cutHeader, contains('[viewing a'));
      expect(cutHeader, isNot(contains('[viewing artifact]')));
      expect(stripReferentPreview(cutHeader), words);
      // The owner's own words fill the preview: nothing to strip.
      final long = 'x ' * 50;
      final cutWords = gatewayPreview(wire(long));
      expect(stripReferentPreview(cutWords), cutWords);
      // A surface block.
      expect(
        stripReferentPreview(
          gatewayPreview(
            attachReferentContext(
              'which is cheapest?',
              const SurfaceReferent('cmp-1', revision: 4),
            ),
          ),
        ),
        'which is cheapest?',
      );
    });

    test('preview: authored [viewing …] text and empty previews stay', () {
      for (final text in [
        '',
        'I am [viewing artifact] here',
        'see [viewing surface] later',
        'ends with [viewing artifact]',
        'cut [viewing artifact] owner: me and more text that runs on and on...',
      ]) {
        expect(stripReferentPreview(text), text, reason: text);
      }
    });
  });

  group('full-view reply matching is by own row (acceptance §4.4)', () {
    late ChatVisualController controller;
    final r1 = DesignArtifactRef.fromPath(_path(1))!;
    const id = 'artifact:proj-1/brief';
    final referent = ArtifactReferent(r1, isHead: true);
    final thanks = attachReferentContext('thanks', referent);
    final card = {'role': 'assistant', 'content': 'Here.\nMEDIA:${r1.path}'};

    setUp(() {
      controller = ChatVisualController()
        ..openFullView(
          ArtifactFullView(
            workspaceId: id,
            ref: MediaTagRef(path: r1.path),
            design: r1,
          ),
        );
    });
    tearDown(() => controller.dispose());

    test('two identical sends each get their own reply', () {
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: thanks,
        referent: referent,
        messages: [card],
      );
      final first = [
        card,
        {'role': 'user', 'content': thanks},
      ];
      // The second identical send lands before the first reply.
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: thanks,
        referent: referent,
        messages: first,
      );
      final both = [
        ...first,
        {'role': 'assistant', 'content': 'First reply.'},
        {'role': 'user', 'content': thanks},
      ];
      controller.syncWithMessages(both, openWorkspaceId: id);
      expect(controller.fullViewReply.value, isNull);
      controller.syncWithMessages([
        ...both,
        {'role': 'assistant', 'content': 'Second reply.'},
      ], openWorkspaceId: id);
      expect(controller.fullViewReply.value, 'Second reply.');
    });

    test('an earlier identical send that asked for a revision still swaps '
        'when a later identical send follows (own row, not the last)', () {
      final edit = attachReferentContext('again', referent);
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: edit,
        referent: referent,
        messages: [card],
      );
      final first = [
        card,
        {'role': 'user', 'content': edit},
      ];
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: edit,
        referent: referent,
        messages: first,
      );
      final messages = [
        ...first,
        {'role': 'assistant', 'content': 'Redone.\nMEDIA:${_path(2)}'},
        {'role': 'user', 'content': edit},
        {'role': 'assistant', 'content': 'Nothing more to change.'},
      ];
      controller.historyFor(messages);
      expect(
        controller.syncWithMessages(messages, openWorkspaceId: id),
        isTrue,
      );
      expect(controller.fullView!.shown.value.path, _path(2));
      expect(controller.fullViewReply.value, 'Nothing more to change.');
    });

    test('a rejected send resent is one message, not two (repeat send)', () {
      for (var i = 0; i < 3; i++) {
        controller.recordFullViewSend(
          workspaceId: id,
          wireText: thanks,
          referent: referent,
          messages: [card],
        );
      }
      final messages = [
        card,
        {'role': 'user', 'content': thanks},
        {'role': 'assistant', 'content': 'Welcome.'},
      ];
      controller.syncWithMessages(messages, openWorkspaceId: id);
      expect(controller.fullViewReply.value, 'Welcome.');
    });

    test(
      'a gateway-typed user row does not end the reply; an owner row does',
      () {
        controller.recordFullViewSend(
          workspaceId: id,
          wireText: thanks,
          referent: referent,
          messages: [card],
        );
        controller.syncWithMessages([
          card,
          {'role': 'user', 'content': thanks},
          {'role': 'assistant', 'content': 'Part one.'},
          {
            'role': 'user',
            'content': 'process done',
            'display_kind': 'process_complete',
          },
          {'role': 'assistant', 'content': 'Part two.'},
          {'role': 'user', 'content': 'someone else'},
          {'role': 'assistant', 'content': 'Not this.'},
        ], openWorkspaceId: id);
        expect(controller.fullViewReply.value, 'Part one.\n\nPart two.');
      },
    );

    test('malformed rows (non-string content, missing role) are skipped', () {
      controller.recordFullViewSend(
        workspaceId: id,
        wireText: thanks,
        referent: referent,
        messages: [card],
      );
      controller.syncWithMessages([
        card,
        {'content': thanks},
        {'role': 'user', 'content': null},
        {'role': 'user', 'content': thanks},
        {'role': 'assistant', 'content': 42},
        {'role': 'assistant', 'content': 'Fine.'},
      ], openWorkspaceId: id);
      expect(controller.fullViewReply.value, contains('Fine.'));
    });
  });
}
