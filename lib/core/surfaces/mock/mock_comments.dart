import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mock_studio_session.dart' show MockPin;
import 'mock_wire.dart';

/// One comment of the owner's on a part of a mock (design MS7). Unsent while
/// [n] is null; [n] is the number it was sent under.
@immutable
class MockComment {
  const MockComment({
    required this.id,
    required this.mid,
    required this.label,
    required this.text,
    this.n,
    this.reopens,
    this.partRemoved = false,
    this.frame,
  });

  /// Local id of an unsent comment (its number is not known until it is
  /// sent).
  final String id;
  final String mid;
  final String label;
  final String text;
  final int? n;

  /// The done comment this one reopens.
  final int? reopens;

  /// Its part was removed by a later revision: it is sent without a part.
  final bool partRemoved;

  /// The frame (state and pack) it was made on (design MS8b).
  final MockFrame? frame;

  MockComment copyWith({String? text, int? n}) => MockComment(
    id: id,
    mid: mid,
    label: label,
    text: text ?? this.text,
    n: n ?? this.n,
    reopens: reopens,
    partRemoved: partRemoved,
    frame: frame,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'mid': mid,
    'label': label,
    'text': text,
    'n': ?n,
    'reopens': ?reopens,
    if (partRemoved) 'part_removed': true,
    'frame': ?frame?.toWire(),
  };

  static MockComment? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'], mid = raw['mid'], text = raw['text'];
    if (id is! String || mid is! String || text is! String) return null;
    return MockComment(
      id: id,
      mid: mid,
      label: raw['label'] is String ? raw['label'] as String : '',
      text: text,
      n: raw['n'] is int ? raw['n'] as int : null,
      reopens: raw['reopens'] is int ? raw['reopens'] as int : null,
      partRemoved: raw['part_removed'] == true,
      frame: MockFrame.fromWire(raw['frame']),
    );
  }
}

/// A sent comment as Review lists it: what the owner wrote (when this
/// device sent it) and the gateway's state.
@immutable
class MockSentComment {
  const MockSentComment({
    required this.n,
    required this.mid,
    required this.label,
    required this.text,
    required this.done,
    this.reply,
    this.frame,
  });

  final int n;
  final String mid;
  final String label;

  /// The frame it was made on, when this device sent it.
  final MockFrame? frame;

  /// Empty when another device sent it.
  final String text;
  final bool done;

  /// The agent's one-line reply: model text, shown as plain text only.
  final String? reply;
}

/// One send: the owner's text and the C9b context that goes with it.
@immutable
class MockSend {
  const MockSend(this.text, this.context, this.comments);

  final String text;

  /// `null` when no comment in it still has a part.
  final Map<String, dynamic>? context;

  /// The comments sent, numbered.
  final List<MockComment> comments;
}

/// Where unsent and sent comments of each mock are kept on the device,
/// keyed by surface id (drafts survive closing, folding and restarts).
class MockCommentStore {
  MockCommentStore({this.scope = '', this.prefs});

  /// The connection the comments belong to.
  final String scope;

  /// Injected storage (tests).
  final Future<SharedPreferences>? prefs;

  static const _sendNowKey = 'mock_studio.send_now';

  Future<SharedPreferences> get _instance =>
      prefs ?? SharedPreferences.getInstance();

  String _key(String surfaceId) => 'mock_studio.comments.$scope.$surfaceId';

  Future<Map<String, dynamic>?> read(String surfaceId) async {
    try {
      final raw = (await _instance).getString(_key(surfaceId));
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String surfaceId, Map<String, dynamic>? state) async {
    try {
      final prefs = await _instance;
      if (state == null) {
        await prefs.remove(_key(surfaceId));
      } else {
        await prefs.setString(_key(surfaceId), jsonEncode(state));
      }
    } catch (_) {
      // Storage is unavailable: the comments stay in memory.
    }
  }

  Future<bool> readSendNow() async {
    try {
      return (await _instance).getBool(_sendNowKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> writeSendNow(bool value) async {
    try {
      await (await _instance).setBool(_sendNowKey, value);
    } catch (_) {}
  }
}

/// The comments of one mock: unsent ones in the tray, sent ones by number,
/// and which done pins are hidden. Kept by the chat's mock binding, so it
/// outlives the Studio.
class MockComments extends ChangeNotifier {
  MockComments({
    required this.surfaceId,
    required this.store,
    String Function()? newId,
  }) : _newId = newId ?? _counterId;

  static int _counter = 0;
  static String _counterId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_counter++}';

  final String surfaceId;
  final MockCommentStore store;
  final String Function() _newId;

  final List<MockComment> _drafts = [];
  final Map<int, MockComment> _sent = {};
  final Map<int, MockGatewayComment> _gateway = {};
  final Map<int, String> _resolved = {};

  /// Sent comments handed back to the tray (reopened, or their part
  /// removed): no longer drawn or listed under their old number.
  final Set<int> _superseded = {};

  /// Done comments whose pins were seen and are now hidden.
  final Set<int> _hidden = {};

  /// Done comments whose pins the open Studio has shown.
  final Set<int> _seen = {};
  int _gatewayNext = 1;
  bool _loaded = false;
  bool _disposed = false;

  /// Shows hidden done pins again until the Studio closes.
  bool get showDone => _showDone;
  bool _showDone = false;
  set showDone(bool value) {
    if (value == _showDone) return;
    _showDone = value;
    _notify();
  }

  bool get loaded => _loaded;

  /// Reads what the device kept for this mock.
  Future<void> load() async {
    final saved = await store.read(surfaceId);
    if (_disposed) return;
    if (saved != null) {
      for (final raw in saved['drafts'] as List? ?? const []) {
        final comment = MockComment.fromJson(raw);
        if (comment != null && !_drafts.any((d) => d.id == comment.id)) {
          _drafts.add(comment);
        }
      }
      for (final raw in saved['sent'] as List? ?? const []) {
        final comment = MockComment.fromJson(raw);
        if (comment?.n != null) _sent.putIfAbsent(comment!.n!, () => comment);
      }
      _superseded.addAll(_ints(saved['superseded']));
      _hidden.addAll(_ints(saved['hidden']));
    }
    _loaded = true;
    _notify();
  }

  static Iterable<int> _ints(Object? raw) =>
      raw is List ? raw.whereType<int>() : const [];

  void _save() {
    final empty =
        _drafts.isEmpty &&
        _sent.isEmpty &&
        _superseded.isEmpty &&
        _hidden.isEmpty;
    unawaited(
      store.write(
        surfaceId,
        empty
            ? null
            : {
                'drafts': [for (final d in _drafts) d.toJson()],
                'sent': [for (final s in _sent.values) s.toJson()],
                'superseded': _superseded.toList(),
                'hidden': _hidden.toList(),
              },
      ),
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// The mock's payload as the gateway last sent it: its recorded comments
  /// and the next number.
  void applyPayload(MockPayload payload) {
    var changed = payload.nextComment != _gatewayNext;
    _gatewayNext = payload.nextComment;
    for (final comment in payload.comments) {
      final held = _gateway[comment.n];
      if (held == null ||
          held.done != comment.done ||
          held.reply != comment.reply) {
        // A comment the agent closed stays closed: a snapshot read before
        // the resolve cannot reopen it.
        if (held != null && held.done && !comment.done) continue;
        _gateway[comment.n] = comment;
        changed = true;
      }
    }
    if (changed) _notify();
  }

  /// A revision closed comments (`resolved`) or removed parts
  /// (`removed_mids`). An open comment whose part went moves to the tray,
  /// marked as about a removed part.
  void applyRevision({
    List<({int n, String reply})> resolved = const [],
    List<String> removedMids = const [],
  }) {
    var changed = false;
    for (final r in resolved) {
      if (_resolved[r.n] != r.reply) {
        _resolved[r.n] = r.reply;
        changed = true;
      }
    }
    if (removedMids.isNotEmpty) {
      final removed = removedMids.toSet();
      for (final comment in open) {
        if (!removed.contains(comment.mid)) continue;
        _superseded.add(comment.n);
        _drafts.add(
          MockComment(
            id: _newId(),
            mid: comment.mid,
            label: comment.label,
            text: comment.text,
            partRemoved: true,
            frame: comment.frame,
          ),
        );
        changed = true;
      }
    }
    if (changed) {
      _save();
      _notify();
    }
  }

  // ── What there is ────────────────────────────────────────────────────

  /// Comments waiting in the tray, in order.
  List<MockComment> get drafts => List.unmodifiable(_drafts);

  /// The number the next sent comment gets.
  int get nextNumber {
    var next = _gatewayNext;
    for (final n in [..._sent.keys, ..._gateway.keys]) {
      if (n >= next) next = n + 1;
    }
    return next;
  }

  /// The number an unsent comment would be sent under now.
  int draftNumber(MockComment draft) {
    final index = _drafts.indexWhere((d) => d.id == draft.id);
    return nextNumber + (index < 0 ? 0 : index);
  }

  List<MockSentComment> _sentComments() {
    final numbers = {..._sent.keys, ..._gateway.keys}.toList()..sort();
    return [
      for (final n in numbers)
        if (!_superseded.contains(n))
          MockSentComment(
            n: n,
            mid: _gateway[n]?.elementId ?? _sent[n]!.mid,
            label: _gateway[n]?.label ?? _sent[n]?.label ?? '',
            text: _sent[n]?.text ?? '',
            done: _resolved.containsKey(n) || (_gateway[n]?.done ?? false),
            reply: _resolved[n] ?? _gateway[n]?.reply,
            frame: _sent[n]?.frame,
          ),
    ];
  }

  /// Sent comments the agent has not closed.
  List<MockSentComment> get open => [
    for (final c in _sentComments())
      if (!c.done) c,
  ];

  /// Sent comments the agent closed.
  List<MockSentComment> get done => [
    for (final c in _sentComments())
      if (c.done) c,
  ];

  MockSentComment? sentComment(int n) {
    for (final c in _sentComments()) {
      if (c.n == n) return c;
    }
    return null;
  }

  bool isHidden(int n) => _hidden.contains(n);

  /// The pins the page draws: unsent filled, open outlined, done with a
  /// check until seen. With [studioOpen] the done pins drawn count as seen.
  List<MockPin> pins({bool studioOpen = false}) {
    final out = <MockPin>[
      for (final d in _drafts)
        if (!d.partRemoved)
          MockPin(draftNumber(d), d.mid, 'unsent', frame: d.frame),
      for (final c in open) MockPin(c.n, c.mid, 'open', frame: c.frame),
    ];
    for (final c in done) {
      if (_hidden.contains(c.n) && !_showDone) continue;
      out.add(MockPin(c.n, c.mid, 'done', frame: c.frame));
      if (studioOpen) _seen.add(c.n);
    }
    return out;
  }

  // ── Changes ──────────────────────────────────────────────────────────

  MockComment add({
    required String mid,
    required String label,
    required String text,
    MockFrame? frame,
  }) {
    final comment = MockComment(
      id: _newId(),
      mid: mid,
      label: _clip(label, mockMaxLabelChars),
      text: _clip(text.trim(), mockMaxCommentChars),
      frame: frame,
    );
    _drafts.add(comment);
    _save();
    _notify();
    return comment;
  }

  void edit(String id, String text) {
    final index = _drafts.indexWhere((d) => d.id == id);
    if (index < 0) return;
    _drafts[index] = _drafts[index].copyWith(
      text: _clip(text.trim(), mockMaxCommentChars),
    );
    _save();
    _notify();
  }

  void delete(String id) {
    _drafts.removeWhere((d) => d.id == id);
    _save();
    _notify();
  }

  /// Puts done comment [n] back in the tray, unsent, with its text.
  void reopen(int n) {
    final comment = sentComment(n);
    if (comment == null || !comment.done) return;
    _superseded.add(n);
    _drafts.add(
      MockComment(
        id: _newId(),
        mid: comment.mid,
        label: comment.label,
        text: comment.text.isEmpty ? comment.label : comment.text,
        reopens: n,
        frame: comment.frame,
      ),
    );
    _save();
    _notify();
  }

  /// The send of [which] (every draft when `null`), numbered from
  /// [nextNumber], with the optional batch [note] first; `null` when there
  /// is nothing to send or more than [mockMaxCommentsPerSend].
  MockSend? buildSend({
    required int revision,
    Iterable<String>? which,
    String note = '',
  }) {
    final ids = which?.toSet();
    final chosen = [
      for (final d in _drafts)
        if (ids == null || ids.contains(d.id)) d,
    ];
    if (chosen.isEmpty || chosen.length > mockMaxCommentsPerSend) return null;
    var n = nextNumber;
    final numbered = [for (final d in chosen) d.copyWith(n: n++)];
    final lines = [
      if (note.trim().isNotEmpty) note.trim(),
      for (final c in numbered)
        c.reopens == null
            ? '${c.n}. ${c.text}'
            : '${c.n}. (reopens ${c.reopens}) ${c.text}',
    ];
    final withPart = [
      for (final c in numbered)
        if (!c.partRemoved)
          {
            'n': c.n,
            'element_id': c.mid,
            'label': c.label,
            // Dropped on the way for a gateway that does not take it.
            'frame': ?c.frame?.toWire(),
          },
    ];
    return MockSend(
      lines.join('\n'),
      withPart.isEmpty
          ? null
          : {
              'surface_id': surfaceId,
              'revision': revision,
              'comments': withPart,
            },
      numbered,
    );
  }

  /// [send] went: its comments leave the tray under their numbers, and done
  /// pins the owner has seen are hidden.
  void markSent(MockSend send) {
    final ids = {for (final c in send.comments) c.id};
    _drafts.removeWhere((d) => ids.contains(d.id));
    for (final c in send.comments) {
      _sent[c.n!] = c;
    }
    _hideSeen();
    _save();
    _notify();
  }

  /// The gateway refused [send] after it was written: its comments go back
  /// to the front of the tray, unsent, in their order.
  void unsend(MockSend send) {
    final back = [
      for (final c in send.comments)
        if (_sent[c.n]?.id == c.id) c,
    ];
    if (back.isEmpty) return;
    for (final c in back) {
      _sent.remove(c.n);
    }
    _drafts.insertAll(0, [
      for (final c in back)
        MockComment(
          id: c.id,
          mid: c.mid,
          label: c.label,
          text: c.text,
          reopens: c.reopens,
          partRemoved: c.partRemoved,
          frame: c.frame,
        ),
    ]);
    _save();
    _notify();
  }

  /// The owner left the Studio: done pins seen there are hidden, and the
  /// "Show done pins" switch turns off.
  void leaveStudio() {
    _showDone = false;
    _hideSeen();
    _save();
    _notify();
  }

  void _hideSeen() {
    _hidden.addAll(_seen);
    _seen.clear();
  }

  /// The mock was deleted: nothing of it is kept.
  void drop() {
    _drafts.clear();
    _sent.clear();
    _superseded.clear();
    _hidden.clear();
    unawaited(store.write(surfaceId, null));
    _notify();
  }

  static String _clip(String s, int max) =>
      s.length <= max ? s : String.fromCharCodes(s.runes.take(max));

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
