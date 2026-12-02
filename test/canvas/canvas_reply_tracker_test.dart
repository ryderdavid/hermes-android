// Reply identity for the Canvas chat drawer (openspec
// android-canvas-chat-drawer, D6): replies after an anchor, by position,
// never by text.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_reply_tracker.dart';

Map<String, dynamic> _user(String text) => {'role': 'user', 'content': text};

Map<String, dynamic> _hidden() => {
  'role': 'user',
  'content': '[surface action]',
  'display_kind': 'hidden',
};

Map<String, dynamic> _reply(String text, {int? id, bool pending = false}) => {
  'role': 'assistant',
  'content': text,
  'id': ?id,
  if (pending) '_gateway_pending_response': true,
};

bool _never(Map<String, dynamic> _) => false;

void main() {
  test('a hidden follow-up marker ends a run, so an Ask reply is its own', () {
    final messages = [
      _user('Q1'),
      _reply('A1', id: 4),
      _hidden(),
      _reply('Follow-up'),
    ];
    final replies = canvasConversationReplies(messages, busy: false);
    expect(replies.map((m) => m['content']), ['A1', 'Follow-up']);
    // While busy the last run is not counted yet; a streaming row never is.
    expect(canvasConversationReplies(messages, busy: true), hasLength(1));
    messages.last['_gateway_pending_response'] = true;
    expect(canvasConversationReplies(messages, busy: false), hasLength(1));
  });

  test('pending from Ask until the reply; the reply is unread until seen', () {
    final messages = [_user('Q1'), _reply('A1', id: 4)];
    final tracker = CanvasReplyTracker()..expect(messages, busy: false);
    expect(tracker.pending, isTrue);
    expect(tracker.unread, 0);

    // The follow-up turn runs and streams.
    messages
      ..add(_hidden())
      ..add(_reply('About 04A', pending: true));
    var sync = tracker.sync(messages, busy: true, visible: _never);
    expect(sync.any, isFalse);
    expect(tracker.pending, isTrue);

    messages.last.remove('_gateway_pending_response');
    sync = tracker.sync(messages, busy: false, visible: _never);
    expect(sync.arrived, 1);
    expect(sync.arrivedUnread, 1);
    expect(tracker.pending, isFalse);
    expect(tracker.unread, 1);
    expect(tracker.firstUnread, same(messages.last));

    // Seen in the drawer.
    final reply = messages.last;
    expect(tracker.markVisible((m) => identical(m, reply)), isTrue);
    expect(tracker.unread, 0);
  });

  test('two replies with identical text count as two', () {
    final messages = [_user('Q1'), _reply('A1', id: 4)];
    final tracker = CanvasReplyTracker()..expect(messages, busy: false);
    messages
      ..add(_hidden())
      ..add(_reply('Same words'))
      ..add(_hidden())
      ..add(_reply('Same words'));
    tracker.sync(messages, busy: false, visible: _never);
    expect(tracker.unread, 2);
    // Reading the second leaves the first unread: identity, not text.
    final second = messages.last;
    tracker.markVisible((m) => identical(m, second));
    expect(tracker.unread, 1);
    expect(tracker.firstUnread, isNot(same(second)));
  });

  test('the stored row replacing the live one keeps the reply identity', () {
    final live = [_user('Q1'), _reply('A1', id: 4)];
    final tracker = CanvasReplyTracker()..expect(live, busy: false);
    live
      ..add(_hidden())
      ..add(_reply('About 04A'));
    tracker.sync(live, busy: false, visible: _never);
    expect(tracker.unread, 1);

    // History read: new maps, the reply now has its row id.
    final stored = [
      _user('Q1'),
      _reply('A1', id: 4),
      _hidden(),
      _reply('About 04A', id: 9),
    ];
    final sync = tracker.sync(stored, busy: false, visible: _never);
    expect(sync.any, isFalse, reason: 'not a second arrival');
    expect(tracker.unread, 1);
    expect(tracker.firstUnread, same(stored.last));
    expect(tracker.firstUnreadIndex, 0);
  });

  test('replyAt finds a reply by its place in the transcript as it is now', () {
    final live = [_user('Q1'), _reply('A1', id: 4)];
    final tracker = CanvasReplyTracker()..expect(live, busy: false);
    live
      ..add(_hidden())
      ..add(_reply('About 04A'));
    tracker.sync(live, busy: false, visible: _never);
    // Replaced before the tracker read it again.
    final stored = [
      _user('Q1'),
      _reply('A1', id: 4),
      _hidden(),
      _reply('About 04A', id: 9),
    ];
    expect(tracker.replyAt(stored, busy: false, index: 0), same(stored.last));
    expect(tracker.replyAt(stored, busy: false, index: 1), isNull);
    expect(CanvasReplyTracker().replyAt(stored, busy: false, index: 0), isNull);
  });

  test('older history put in front keeps the identities', () {
    final messages = [_user('Q1'), _reply('A1', id: 4)];
    final tracker = CanvasReplyTracker()..expect(messages, busy: false);
    messages
      ..add(_hidden())
      ..add(_reply('About 04A', id: 9));
    tracker.sync(messages, busy: false, visible: _never);
    final older = [_user('Q0'), _reply('A0', id: 2), ...messages];
    final sync = tracker.sync(older, busy: false, visible: _never);
    expect(sync.any, isFalse);
    expect(tracker.unread, 1);
  });

  test('a turn that ends without a reply clears pending', () {
    final messages = [_user('Q1'), _reply('A1', id: 4)];
    final tracker = CanvasReplyTracker()..expect(messages, busy: true);
    tracker.sync(messages, busy: true, visible: _never);
    expect(tracker.pending, isTrue);
    tracker.sync(messages, busy: false, visible: _never);
    expect(tracker.pending, isFalse);
    expect(tracker.unread, 0);
  });

  test('a reply already on screen arrives read', () {
    final messages = [_user('Q1'), _reply('A1', id: 4)];
    final tracker = CanvasReplyTracker()..expect(messages, busy: false);
    messages
      ..add(_hidden())
      ..add(_reply('About 04A'));
    final sync = tracker.sync(messages, busy: false, visible: (_) => true);
    expect(sync.arrived, 1);
    expect(sync.arrivedUnread, 0);
    expect(tracker.unread, 0);
  });

  test('asking again while a reply is unread keeps it counted', () {
    final messages = [_user('Q1'), _reply('A1', id: 4)];
    final tracker = CanvasReplyTracker()..expect(messages, busy: false);
    messages
      ..add(_hidden())
      ..add(_reply('First'));
    tracker.sync(messages, busy: false, visible: _never);
    tracker.expect(messages, busy: false);
    expect(tracker.unread, 1);
    messages
      ..add(_hidden())
      ..add(_reply('Second'));
    tracker.sync(messages, busy: false, visible: _never);
    expect(tracker.unread, 2);
  });

  test('a chat with no earlier reply counts its first one', () {
    final messages = <Map<String, dynamic>>[];
    final tracker = CanvasReplyTracker()..expect(messages, busy: false);
    messages
      ..add(_hidden())
      ..add(_reply('Hello'));
    tracker.sync(messages, busy: false, visible: _never);
    expect(tracker.unread, 1);
    tracker.reset();
    expect(tracker.unread, 0);
    expect(tracker.pending, isFalse);
  });
}
