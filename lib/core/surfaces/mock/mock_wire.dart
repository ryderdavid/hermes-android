import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;

/// The `mock` renderer's wire format (hermes-agent `docs/ui-surfaces.md`,
/// "Mock", M2; openspec `mock-studio`). The gateway sends a sanitized node
/// tree and rule list, never markup; the app only passes them to the
/// bundled Studio page, which builds them with element and CSSOM APIs.
abstract final class MockRenderer {
  static const String id = 'mock';
  static const Set<String> versions = {'1'};
}

/// The four bundled token packs (design MS4), in the order the Studio offers
/// them.
const List<String> mockPacks = [
  'android-m3e',
  'ios-26',
  'macos-26',
  'web-saas',
];

/// The version of each bundled pack, as `assets/mock_studio/packs/
/// manifest.json` gives it (a test keeps the two in step). Advertised with
/// renderer `mock`, so posters key on the packs this build draws.
const Map<String, String> mockPackVersions = {
  'android-m3e': '1+1b70c32af1',
  'ios-26': '1+98e1ccd98f',
  'macos-26': '1+427e66f2c9',
  'web-saas': '1+734f43ad1a',
};

/// RPC methods and events of the owner's own changes to a mock and its
/// posters (hermes-agent `docs/ui-surfaces.md`, M6 to M8).
abstract final class MockRpc {
  static const posterGet = 'ui.mock.poster.get';
  static const waive = 'ui.mock.waive';
  static const unwaive = 'ui.mock.unwaive';
  static const targets = 'ui.mock.targets';
}

abstract final class MockEventType {
  /// A render or edit refused by the lint rules: the findings sheet.
  static const refused = 'ui.mock.refused';

  /// The posters of a revision are ready (or not).
  static const posters = 'ui.mock.posters';

  static const all = {refused, posters};
}

/// The gateway's capability key for mocks (`session.info.capabilities`).
const mockCapabilityKey = 'ui.mock';

/// The gateway takes `frame` on each comment of a mock's `surface_context`
/// (design MS8b). Without it a comment's frame is left out: the gateway
/// refuses unknown keys, and the message with them.
const mockCommentFrameCapabilityKey = 'ui.mock.comment_frame';

/// The most comments one send carries (C9b `MAX_SELECTED`), and the longest
/// label (`MAX_LABEL_CHARS`).
const int mockMaxCommentsPerSend = 20;
const int mockMaxLabelChars = 200;
const int mockMaxCommentChars = 1000;
const int mockMaxWaiverReasonChars = 200;

/// [context] with no `frame` on its comments, for a gateway without
/// [mockCommentFrameCapabilityKey]; any other context unchanged.
Map<String, dynamic>? mockContextWithoutFrames(Map<String, dynamic>? context) {
  final comments = context?['comments'];
  if (context == null || comments is! List) return context;
  return {
    ...context,
    'comments': [
      for (final c in comments)
        if (c is Map) ({...c}..remove('frame')) else c,
    ],
  };
}

/// One poster reference of a mock (M8): fetched with [MockRpc.posterGet].
class MockPoster {
  const MockPoster({
    required this.posterId,
    required this.pack,
    required this.state,
    required this.widthClass,
  });

  final String posterId;
  final String pack;
  final String state;
  final String widthClass;

  /// A compact poster is drawn at 412 x 892 CSS px.
  static const double compactAspect = 412 / 892;

  static List<MockPoster> parseList(Object? raw) => [
    if (raw is List)
      for (final item in raw)
        if (item is Map &&
            item['poster_id'] is String &&
            item['pack'] is String &&
            item['state'] is String)
          MockPoster(
            posterId: item['poster_id'] as String,
            pack: item['pack'] as String,
            state: item['state'] as String,
            widthClass: item['width_class'] is String
                ? item['width_class'] as String
                : 'compact',
          ),
  ];
}

/// The posters of a mock and whether the worker could make them.
class MockPosters {
  const MockPosters(this.posters, this.status);

  final List<MockPoster> posters;

  /// `ready`, `pending` or `unavailable`.
  final String status;

  /// The card's strip: [pack] at compact width in populated, empty and
  /// error, or `null` when the posters cannot be shown.
  List<MockPoster>? strip(String pack) {
    if (status != 'ready') return null;
    final out = <MockPoster>[];
    for (final state in const ['populated', 'empty', 'error']) {
      final match = posters.where(
        (p) => p.pack == pack && p.state == state && p.widthClass == 'compact',
      );
      if (match.isEmpty) return null;
      out.add(match.first);
    }
    return out;
  }
}

/// A comment of a mock as the gateway recorded it (M2 `comments`).
class MockGatewayComment {
  const MockGatewayComment({
    required this.n,
    required this.elementId,
    required this.label,
    required this.done,
    this.reply,
  });

  final int n;
  final String elementId;
  final String label;
  final bool done;
  final String? reply;

  static List<MockGatewayComment> parseList(Object? raw) => [
    if (raw is List)
      for (final item in raw)
        if (item is Map && item['n'] is int && item['element_id'] is String)
          MockGatewayComment(
            n: item['n'] as int,
            elementId: item['element_id'] as String,
            label: item['label'] is String ? item['label'] as String : '',
            done: item['status'] == 'done',
            reply: item['reply'] is String ? item['reply'] as String : null,
          ),
  ];
}

/// A lint rule the owner waived for a mock (MS3b).
class MockWaiver {
  const MockWaiver(this.rule, this.reason);
  final String rule;
  final String reason;

  static List<MockWaiver> parseList(Object? raw) => [
    if (raw is List)
      for (final item in raw)
        if (item is Map && item['rule'] is String)
          MockWaiver(
            item['rule'] as String,
            item['reason'] is String ? item['reason'] as String : '',
          ),
  ];
}

/// One failing lint rule of a refused render or edit (M6).
class MockFinding {
  const MockFinding(this.rule, this.text, this.mids);
  final String rule;
  final String text;
  final List<String> mids;

  static List<MockFinding> parseList(Object? raw) => [
    if (raw is List)
      for (final item in raw)
        if (item is Map && item['rule'] is String)
          MockFinding(
            item['rule'] as String,
            item['text'] is String ? item['text'] as String : '',
            [
              if (item['mids'] is List)
                for (final m in item['mids'] as List)
                  if (m is String) m,
            ],
          ),
  ];
}

/// The states a mock declares with `data-state` (design MS5).
enum MockState { populated, loading, empty, error }

/// The Studio's width classes (design MS4): compact below 600, medium below
/// 840, expanded from 840.
enum MockWidthClass {
  compact,
  medium,
  expanded;

  static MockWidthClass forWidth(double width) => width < 600
      ? compact
      : width < 840
      ? medium
      : expanded;
}

/// One frame of the artboard, and the frame a comment was made on (design
/// MS8b): a state of the mock in one pack.
@immutable
class MockFrame {
  const MockFrame(this.state, this.pack);

  final MockState state;
  final String pack;

  Map<String, dynamic> toWire() => {'state': state.name, 'pack': pack};

  /// The frame in [raw], or `null` when it is not one this build knows.
  static MockFrame? fromWire(Object? raw) {
    if (raw is! Map) return null;
    final pack = raw['pack'];
    final state = MockState.values.asNameMap()[raw['state']];
    if (state == null || pack is! String || !mockPacks.contains(pack)) {
      return null;
    }
    return MockFrame(state, pack);
  }

  @override
  bool operator ==(Object other) =>
      other is MockFrame && other.state == state && other.pack == pack;

  @override
  int get hashCode => Object.hash(state, pack);
}

/// What the Studio shows a mock as: view state, never a new revision.
class MockView {
  const MockView({
    required this.pack,
    this.state = MockState.populated,
    this.widthClass = MockWidthClass.compact,
    this.dark = false,
  });

  final String pack;
  final MockState state;
  final MockWidthClass widthClass;
  final bool dark;

  MockView copyWith({
    String? pack,
    MockState? state,
    MockWidthClass? widthClass,
    bool? dark,
  }) => MockView(
    pack: pack ?? this.pack,
    state: state ?? this.state,
    widthClass: widthClass ?? this.widthClass,
    dark: dark ?? this.dark,
  );

  /// The frame the single view shows.
  MockFrame get frame => MockFrame(state, pack);

  Map<String, dynamic> toWire() => {
    'pack': pack,
    'state': state.name,
    'width_class': widthClass.name,
    'theme': dark ? 'dark' : 'light',
  };

  @override
  bool operator ==(Object other) =>
      other is MockView &&
      other.pack == pack &&
      other.state == state &&
      other.widthClass == widthClass &&
      other.dark == dark;

  @override
  int get hashCode => Object.hash(pack, state, widthClass, dark);
}

/// The parts of a `mock` payload the app uses. The tree and rules are kept
/// as the gateway sent them and checked again by the page.
class MockPayload {
  const MockPayload({
    required this.pack,
    required this.targets,
    required this.tree,
    required this.rules,
    this.posters = const MockPosters([], 'unavailable'),
    this.comments = const [],
    this.nextComment = 1,
    this.waivers = const [],
    this.patchBytes = 0,
  });

  final String pack;
  final List<String> targets;
  final List<dynamic> tree;
  final List<dynamic> rules;
  final MockPosters posters;

  /// The comments the gateway recorded, and the number it gives the next.
  final List<MockGatewayComment> comments;
  final int nextComment;
  final List<MockWaiver> waivers;

  /// The size of the operations that made this revision, in UTF-8 bytes of
  /// JSON; 0 for a first render.
  final int patchBytes;

  /// The payload, or `null` when it is not a mock this build can draw.
  static MockPayload? parse(Map<String, dynamic>? payload) {
    if (payload == null) return null;
    final pack = payload['pack'];
    final tree = payload['tree'];
    final rules = payload['rules'] ?? const <dynamic>[];
    if (pack is! String || !mockPacks.contains(pack)) return null;
    if (tree is! List || rules is! List) return null;
    final rawTargets = payload['targets'];
    final targets = rawTargets is List
        ? [
            for (final t in rawTargets)
              if (t is String && mockPacks.contains(t)) t,
          ]
        : <String>[];
    final ops = payload['ops'];
    var patchBytes = 0;
    if (ops is List && ops.isNotEmpty) {
      try {
        patchBytes = utf8.encode(jsonEncode(ops)).length;
      } catch (_) {}
    }
    final next = payload['next_comment'];
    return MockPayload(
      pack: pack,
      targets: targets.isEmpty ? [pack] : targets,
      tree: tree,
      rules: rules,
      posters: MockPosters(
        MockPoster.parseList(payload['posters']),
        payload['poster_status'] is String
            ? payload['poster_status'] as String
            : 'unavailable',
      ),
      comments: MockGatewayComment.parseList(payload['comments']),
      nextComment: next is int && next > 0 ? next : 1,
      waivers: MockWaiver.parseList(payload['waivers']),
      patchBytes: patchBytes,
    );
  }
}
