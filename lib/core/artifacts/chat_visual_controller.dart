import 'package:flutter/widgets.dart';

import '../utils/media_tags.dart';
import '../utils/message_content.dart';
import '../widgets/targeting_mode.dart';
import 'chat_visual_scope.dart';
import 'design_artifact.dart';

/// The workspace id of an artifact's full view. One per artifact, so a new
/// revision replaces the document in place (design D14).
String artifactWorkspaceId(MediaTagRef ref, DesignArtifactRef? design) =>
    design != null ? 'artifact:${design.artifactKey}' : 'html:${ref.path}';

bool isArtifactWorkspaceId(String id) =>
    id.startsWith('artifact:') || id.startsWith('html:');

/// An artifact open in full view.
class ArtifactFullView {
  ArtifactFullView({
    required this.workspaceId,
    required MediaTagRef ref,
    required DesignArtifactRef? design,
    this.origin,
  }) : shown = ValueNotifier<MediaTagRef>(ref),
       _design = design; // ignore: prefer_initializing_formals

  final String workspaceId;

  /// The document shown; replaced in place by a requested revision.
  final ValueNotifier<MediaTagRef> shown;
  DesignArtifactRef? _design;
  DesignArtifactRef? get design => _design;

  /// The card that opened full view; accessibility focus returns to it.
  final BuildContext? origin;

  /// Target mode of the document (placement rule G5): while on, a tap picks
  /// an element to point the agent at instead of reaching the page.
  final targeting = TargetingModeController();

  void swapTo(DesignArtifactRef next) {
    _design = next;
    shown.value = MediaTagRef(path: next.path);
  }

  void dispose() {
    shown.dispose();
    targeting.dispose();
  }
}

/// A message sent while full view was open (design D11): its reply is shown
/// above the composer there, and a revision it asked for swaps in place.
class _FullViewSend {
  _FullViewSend({
    required this.workspaceId,
    required this.wireText,
    required this.referent,
    required this.earlierMatches,
  });

  final String workspaceId;
  final String wireText;
  final ChatReferent? referent;

  /// How many owner messages with the same words were already in the
  /// transcript when this one was sent. Until a further one appears, an
  /// earlier identical message's reply is not this message's reply.
  final int earlierMatches;
}

/// The chat's state for contextual visual replies (openspec
/// `contextual-visual-replies`): history from the transcript, what is on
/// screen, the draft's referent snapshot, and the artifact full view.
class ChatVisualController {
  final VisibleSubjectRegistry registry = VisibleSubjectRegistry();
  final ReferentSnapshot snapshot = ReferentSnapshot();

  /// The reply to the last message sent from full view, once it has text.
  final ValueNotifier<String?> fullViewReply = ValueNotifier<String?>(null);

  ArtifactFullView? _fullView;
  ArtifactFullView? get fullView => _fullView;

  /// Messages sent while the current full view was open, oldest first. The
  /// reply shown is the newest one's; any of them may bring the revision
  /// that swaps in place (a second message sent before the first reply
  /// arrived must not block the swap the first one asked for).
  final List<_FullViewSend> _pendingSends = [];

  /// Whether the composer under full view had focus when it closed.
  bool footerComposerFocused = false;

  final Expando<(String, List<DesignArtifactRef>)> _refsByMessage = Expando(
    'design-artifact-refs',
  );
  DesignArtifactHistory _history = DesignArtifactHistory.empty;
  DesignArtifactHistory get history => _history;

  /// Every durable artifact revision named in [messages] (D6). Each
  /// message's paths are parsed once per content string.
  DesignArtifactHistory historyFor(List<Map<String, dynamic>> messages) {
    final refs = <DesignArtifactRef>[];
    for (final message in messages) {
      if (message['role'] != 'assistant') continue;
      refs.addAll(_refsOf(message));
    }
    final next = DesignArtifactHistory(refs);
    if (!next.sameAs(_history)) _history = next;
    return _history;
  }

  List<DesignArtifactRef> _refsOf(Map<String, dynamic> message) {
    final text = messageContentToText(message['content']);
    final cached = _refsByMessage[message];
    if (cached != null && identical(cached.$1, text)) return cached.$2;
    if (cached != null && cached.$1 == text) return cached.$2;
    final refs = <DesignArtifactRef>[];
    if (text.contains('MEDIA:')) {
      for (final segment in splitMediaTags(text, isFinal: true)) {
        final media = segment.media;
        if (media == null) continue;
        final ref = DesignArtifactRef.fromPath(media.path);
        if (ref != null) refs.add(ref);
      }
    }
    _refsByMessage[message] = (text, refs);
    return refs;
  }

  /// Records that [view] is now open in the workspace.
  void openFullView(ArtifactFullView view) {
    final current = _fullView;
    // Every revision of one artifact shares a workspace id, so reopening an
    // older revision lands here too. Its sends stay only when the same
    // revision is reopened: a swap that an earlier send asked for must never
    // move a revision the owner has just chosen to look at, or the draft's
    // referent silently becomes the head (D10, D14).
    final sameRevision =
        current?.workspaceId == view.workspaceId &&
        current?.shown.value.path == view.shown.value.path;
    current?.dispose();
    if (!sameRevision) {
      _pendingSends.clear();
      fullViewReply.value = null;
    }
    _fullView = view;
  }

  /// Full view closed: forget its send and reply. Returns the view that
  /// closed, if any, so the caller can restore focus.
  ArtifactFullView? closeFullView() {
    final view = _fullView;
    _fullView = null;
    _pendingSends.clear();
    fullViewReply.value = null;
    return view;
  }

  /// The referent for a send, with its head flag re-read from the current
  /// history (D5, D10). The snapshot keeps the revision that was on screen
  /// when the draft began, but a newer revision that arrived meanwhile
  /// makes it a non-head referent: telling the agent `head: yes` then would
  /// let a change silently displace the newer revision.
  ChatReferent? referentForSend(ChatReferent? referent) {
    if (referent is! ArtifactReferent) return referent;
    final isHead = _history.isHead(referent.ref);
    if (isHead == referent.isHead) return referent;
    return ArtifactReferent(referent.ref, isHead: isHead);
  }

  /// The referent of a draft begun while [workspaceId] is open (D5: full
  /// view first). [surfaceRevision] resolves a native surface's revision.
  ChatReferent? fullViewReferent(
    String workspaceId,
    int? Function(String surfaceId) surfaceRevision,
  ) {
    if (isArtifactWorkspaceId(workspaceId)) {
      final view = _fullView;
      final design = view?.workspaceId == workspaceId ? view?.design : null;
      if (design == null) return null;
      return ArtifactReferent(design, isHead: _history.isHead(design));
    }
    return SurfaceReferent(workspaceId, revision: surfaceRevision(workspaceId));
  }

  /// A message was sent while [workspaceId] was open.
  void recordFullViewSend({
    required String workspaceId,
    required String wireText,
    required ChatReferent? referent,
    List<Map<String, dynamic>> messages = const [],
  }) {
    if (_pendingSends.isNotEmpty &&
        _pendingSends.last.workspaceId != workspaceId) {
      _pendingSends.clear();
    }
    final earlier = _userMatchesOf(messages, wireText).length;
    // Sending the same words again before the first copy reached the
    // transcript (a rejected send resent) is the same message, not a second
    // one: recording it twice would point both at one row.
    _pendingSends.removeWhere(
      (pending) =>
          pending.wireText == wireText && pending.earlierMatches == earlier,
    );
    _pendingSends.add(
      _FullViewSend(
        workspaceId: workspaceId,
        wireText: wireText,
        referent: referent,
        earlierMatches: earlier,
      ),
    );
    // Nothing is shown for the new message until its reply has text.
    fullViewReply.value = null;
  }

  /// Called after the transcript changed: updates the reply shown in full
  /// view and swaps the document when the requested revision arrived.
  /// Returns true when the document was swapped.
  bool syncWithMessages(
    List<Map<String, dynamic>> messages, {
    required String? openWorkspaceId,
  }) {
    final send = _pendingSends.isEmpty ? null : _pendingSends.last;
    if (send == null || openWorkspaceId != send.workspaceId) {
      if (fullViewReply.value != null && send == null) {
        fullViewReply.value = null;
      }
      return false;
    }
    // The reply shown is the newest message's own reply, never an earlier
    // turn's text (stale events).
    final latest = _replyAfter(messages, send);
    final nextReply = latest == null || latest.$1.isEmpty ? null : latest.$1;
    if (fullViewReply.value != nextReply) fullViewReply.value = nextReply;

    // D14: only a revision of the artifact a message was about, and only
    // while full view still shows the revision it was sent from.
    final view = _fullView;
    if (view == null || view.workspaceId != send.workspaceId) return false;
    final shown = view.design;
    if (shown == null) return false;
    DesignArtifactRef? newest;
    for (final pending in _pendingSends) {
      final referent = pending.referent;
      if (referent is! ArtifactReferent || referent.ref.path != shown.path) {
        continue;
      }
      final arrived = identical(pending, send)
          ? latest?.$2
          : _replyAfter(messages, pending)?.$2;
      for (final ref in arrived ?? const <DesignArtifactRef>[]) {
        if (ref.artifactKey != shown.artifactKey || ref.n <= shown.n) continue;
        if (newest == null || ref.n > newest.n) newest = ref;
      }
    }
    if (newest == null) return false;
    view.swapTo(newest);
    return true;
  }

  /// The reply prose and artifact revisions that follow the owner message
  /// of [send], up to the next owner message; `null` while that message is
  /// not in the transcript yet.
  (String, List<DesignArtifactRef>)? _replyAfter(
    List<Map<String, dynamic>> messages,
    _FullViewSend send,
  ) {
    final matches = _userMatchesOf(messages, send.wireText);
    if (matches.length <= send.earlierMatches) return null;
    // This message's own row: the first identical one after those already
    // there when it was sent. A later identical send has its own row and
    // its own reply, so neither ever takes the other's.
    final userIndex = matches[send.earlierMatches];
    final replyParts = <String>[];
    final arrived = <DesignArtifactRef>[];
    for (var i = userIndex + 1; i < messages.length; i++) {
      final message = messages[i];
      final role = message['role'];
      if (role == 'user' && message['display_kind'] == null) break;
      if (role != 'assistant') continue;
      final text = messageContentToText(message['content']);
      final prose = _proseOf(text).trim();
      if (prose.isNotEmpty) replyParts.add(prose);
      arrived.addAll(_refsOf(message));
    }
    return (replyParts.join('\n\n'), arrived);
  }

  /// Indexes of the owner messages carrying [wireText], oldest first.
  static List<int> _userMatchesOf(
    List<Map<String, dynamic>> messages,
    String wireText,
  ) {
    final plain = stripReferentContext(wireText).trim();
    final found = <int>[];
    for (var i = 0; i < messages.length; i++) {
      final message = messages[i];
      if (message['role'] != 'user') continue;
      final text = messageContentToText(message['content']).trim();
      if (text == wireText.trim() ||
          stripReferentContext(text).trim() == plain) {
        found.add(i);
      }
    }
    return found;
  }

  /// Reply text without its `MEDIA:` file references: the document itself
  /// is what full view shows.
  static String _proseOf(String text) {
    if (!text.contains('MEDIA:')) return text;
    return splitMediaTags(text, isFinal: true)
        .where((segment) => !segment.isMedia)
        .map((segment) => segment.text)
        .join();
  }

  void dispose() {
    _fullView?.dispose();
    fullViewReply.dispose();
  }
}
