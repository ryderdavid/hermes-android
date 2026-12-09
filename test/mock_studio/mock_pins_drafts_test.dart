import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_comments.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_mock_gateway.dart';
import 'fake_studio_page.dart';
import 'studio_harness.dart';

const _id = 's_m0c4d1e5f6a7';

/// A snapshot of the mock with the gateway's comments, and
/// what the revision closed and removed.
Map<String, dynamic> _snapshot({
  List<Map<String, dynamic>> comments = const [],
  List<Map<String, dynamic>>? resolved,
  List<String>? removed,
}) => {
  'surface': {
    'surface_id': _id,
    'renderer': 'mock',
    'payload': {...threadsPayload(), 'comments': comments},
  },
  'resolved': ?resolved,
  'removed_mids': ?removed,
};

void main() {
  // hmy-b9hc.4.8: the gateway refused the message after it was written.
  test('a refused send puts its comments back in the tray, in order', () async {
    final h = StudioHarness();
    final comments = h.binding.commentsFor(_id);
    await comments.load();
    comments
      ..add(mid: 'row_1', label: 'Fix the flaky test', text: 'One')
      ..add(mid: 'row_2', label: 'Rotate the key', text: 'Two');
    final send = comments.buildSend(revision: 2)!;
    expect(await h.binding.sendComments(comments, send), isTrue);
    expect(comments.drafts, isEmpty);
    expect(comments.open, hasLength(2));

    h.refuse!();
    expect(comments.drafts.map((d) => d.text), ['One', 'Two']);
    expect(comments.open, isEmpty);
    expect(comments.draftNumber(comments.drafts.first), 1);
    // Kept on the device as unsent.
    await Future<void>.delayed(Duration.zero);
    final saved = (await _saved()).values.whereType<String>().join();
    expect(saved, contains('"drafts":[{"id"'));
    expect(saved, contains('"sent":[]'));
  });

  testWidgets('drafts survive a restart: pins and tray come back', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final before = ChatMockBinding(
      store: SurfaceStore(),
      comments: testCommentStore(),
    );
    final comments = before.commentsFor(_id);
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
      comments.add(mid: 'row_1', label: 'Fix the flaky test', text: 'shorter');
      comments.add(mid: 'row_2', label: 'Rotate the key', text: 'move up');
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    before.dispose();

    // A new app process: a new binding over the same storage.
    final h = StudioHarness(prefs: await _saved());
    await tester.runAsync(() async {
      h.binding.commentsFor(_id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await h.pump(tester);
    await h.ready(tester);
    expect(find.text('2 comments'), findsOneWidget);
    expect(h.lastPins(), [
      {'n': 1, 'mid': 'row_1', 'status': 'unsent'},
      {'n': 2, 'mid': 'row_2', 'status': 'unsent'},
    ]);
  });

  testWidgets('a resolved entry marks its pin done; Reopen returns it', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    await h.commentMode(tester);
    await h.pick(tester, 'row_2');
    await h.write(tester, 'move this up');
    await tester.tap(find.byKey(const Key('mock-tray-send')));
    await tester.pumpAndSettle();
    expect(h.lastPins().single['status'], 'open');

    h.binding.noteSnapshot(
      _snapshot(
        comments: [
          {
            'n': 1,
            'element_id': 'row_2',
            'label': 'Label of row_2',
            'status': 'open',
          },
        ],
        resolved: [
          {'n': 1, 'reply': 'Moved to the top.'},
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(h.lastPins().single, {
      'n': 1,
      'mid': 'row_2',
      'status': 'done',
      'frame': {'state': 'populated', 'pack': 'android-m3e'},
    });
    expect(find.text('1 done · 0 open'), findsOneWidget);

    // Tapping the done part shows the comment, the reply and Reopen.
    await h.pick(tester, 'row_2');
    expect(find.byKey(const Key('mock-done-detail')), findsOneWidget);
    expect(find.text('move this up'), findsOneWidget);
    expect(find.text('Moved to the top.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mock-done-reopen')));
    await tester.pumpAndSettle();
    expect(find.text('1 comment'), findsOneWidget);
    // The reopened comment keeps the frame it was made on.
    expect(h.lastPins(), [
      {
        'n': 2,
        'mid': 'row_2',
        'status': 'unsent',
        'frame': {'state': 'populated', 'pack': 'android-m3e'},
      },
    ]);
    await tester.tap(find.byKey(const Key('mock-tray-send')));
    await tester.pumpAndSettle();
    expect(h.sends.last.$1, '2. (reopens 1) move this up');
  });

  testWidgets('a removed part moves its open comment to the tray', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    final comments = h.binding.commentsFor(_id);
    comments.markSent(
      comments.buildSend(
        revision: 2,
        which: [comments.add(mid: 'row_3', label: 'Ship', text: 'drop').id],
      )!,
    );
    await tester.pump();
    expect(h.lastPins().single['status'], 'open');
    h.binding.noteSnapshot(_snapshot(removed: ['row_3']));
    await tester.pumpAndSettle();
    expect(find.text('1 comment'), findsOneWidget);
    expect(h.lastPins(), isEmpty);
    await tester.tap(find.byKey(const Key('mock-tray-review')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Part removed'), findsOneWidget);
    expect(find.byKey(const Key('mock-review-open-1')), findsNothing);
    // Sent without a part: the text goes, no comment context.
    Navigator.of(
      tester.element(find.byKey(const Key('mock-review-sheet'))),
    ).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mock-tray-send')));
    await tester.pumpAndSettle();
    expect(h.sends.last.$1, '2. drop');
    expect(h.sends.last.$2, isNull);
  });

  testWidgets('done pins hide once seen; Show done pins brings them back', (
    tester,
  ) async {
    final h = StudioHarness();
    final done = [
      {
        'n': 1,
        'element_id': 'row_1',
        'label': 'Fix',
        'status': 'done',
        'reply': 'Done.',
      },
    ];
    h.envelope = mockEnvelope(
      payload: {...threadsPayload(), 'comments': done, 'next_comment': 2},
    );
    await h.pump(tester);
    await h.ready(tester);
    await tester.pumpAndSettle();
    expect(h.lastPins().single['status'], 'done');

    // Leaving the Studio: seen.
    await tester.pumpWidget(const SizedBox());
    await h.pump(tester);
    await h.ready(tester);
    await tester.pumpAndSettle();
    expect(h.lastPins(), isEmpty);
    await tester.tap(find.byKey(const Key('mock-tray-review')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mock-review-done-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mock-show-done-pins')));
    await tester.pumpAndSettle();
    expect(h.lastPins().single, {'n': 1, 'mid': 'row_1', 'status': 'done'});
  });

  testWidgets('TalkBack comments from the parts list', (tester) async {
    final semantics = tester.ensureSemantics();
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    h.binding.commentsFor(_id).add(mid: 'row_1', label: 'Fix', text: 'a');
    await tester.pump();
    await tester.tap(find.byKey(const Key('mock-tray-review')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mock-comment-on-part')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mock-parts-list')), findsOneWidget);
    expect(find.text('Rotate the key'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mock-part-row_2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mock-comment-box')), findsOneWidget);
    expect(h.page.of('select').last['mid'], 'row_2');
    await h.write(tester, 'without pointing');
    expect(find.text('2 comments'), findsOneWidget);
    expect(h.binding.commentsFor(_id).drafts.last.mid, 'row_2');
    semantics.dispose();
  });

  testWidgets('Review edits and deletes, and sends the batch note first', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    final comments = h.binding.commentsFor(_id);
    final a = comments.add(mid: 'row_1', label: 'Fix', text: 'one');
    final b = comments.add(mid: 'row_2', label: 'Key', text: 'two');
    await tester.pump();
    await tester.tap(find.byKey(const Key('mock-tray-review')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('mock-review-delete-${a.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(Key('mock-review-draft-${a.id}')), findsNothing);
    expect(find.byKey(Key('mock-review-draft-${b.id}')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('mock-review-note')),
      'All on the threads screen:',
    );
    Navigator.of(
      tester.element(find.byKey(const Key('mock-review-sheet'))),
    ).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mock-tray-send')));
    await tester.pumpAndSettle();
    expect(h.sends.single.$1, 'All on the threads screen:\n1. two');
  });

  test('a deleted mock drops its comments from the device', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SurfaceStore();
    final binding = ChatMockBinding(store: store, comments: testCommentStore());
    final comments = binding.commentsFor(_id);
    await Future<void>.delayed(Duration.zero);
    comments.add(mid: 'row_1', label: 'Fix', text: 'x');
    await Future<void>.delayed(Duration.zero);
    expect((await SharedPreferences.getInstance()).getKeys(), isNotEmpty);
    store.applyEvent('ui.surface.snapshot', {'surface': mockEnvelopeJson()});
    store.applyEvent('ui.surface.removed', {'surface_id': _id, 'revision': 3});
    await Future<void>.delayed(Duration.zero);
    expect(
      (await SharedPreferences.getInstance()).getKeys().where(
        (k) => k.startsWith('mock_studio.comments'),
      ),
      isEmpty,
    );
  });

  test('numbers run across sends and are never reused', () {
    final comments = MockComments(surfaceId: _id, store: testCommentStore());
    final first = comments.buildSend(
      revision: 1,
      which: [comments.add(mid: 'a', label: 'A', text: 'x').id],
    )!;
    comments.markSent(first);
    comments.add(mid: 'b', label: 'B', text: 'y');
    final second = comments.buildSend(revision: 1)!;
    expect(second.text, '2. y');
    expect(comments.nextNumber, 2);
  });
}

Future<Map<String, Object>> _saved() async {
  final prefs = await SharedPreferences.getInstance();
  return {for (final k in prefs.getKeys()) k: prefs.get(k)!};
}
