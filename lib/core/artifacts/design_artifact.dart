/// Durable design artifact identity, revision history and the referent a
/// sent message carries (openspec `contextual-visual-replies`, design D4,
/// D5, D6).
///
/// Everything here is pure Dart so it is unit-testable. Identity comes from
/// the helper-written `MEDIA:` path; the document head repeats it in a
/// `hermes-artifact` meta. History, head and superseded state need only the
/// paths in the transcript, never file bytes.
library;

import 'dart:convert';
import 'dart:typed_data';

/// Ids: letters, digits, `_` and `-`, at most 64 characters (D4).
final RegExp _idPattern = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// Slug: lowercase letters, digits and `-`, at most 48 characters (D4).
final RegExp _slugPattern = RegExp(r'^[a-z0-9-]{1,48}$');

/// `<slug>.r<N>.html`; N is a positive integer without a leading zero.
final RegExp _fileNamePattern = RegExp(
  r'^([a-z0-9-]{1,48})\.r([1-9][0-9]{0,8})\.html$',
);

/// Maximum characters of a meta title (D4).
const int kDesignArtifactTitleMax = 120;

/// One revision of one durable artifact, parsed from its `MEDIA:` path
/// `…/artifacts/design/<project-id>/<artifact-id>/<slug>.r<N>.html`.
class DesignArtifactRef {
  const DesignArtifactRef({
    required this.path,
    required this.projectId,
    required this.artifactId,
    required this.slug,
    required this.n,
  });

  /// The gateway path exactly as the transcript carries it.
  final String path;
  final String projectId;
  final String artifactId;
  final String slug;

  /// The helper-assigned revision number.
  final int n;

  /// Groups every revision of one artifact.
  String get artifactKey => '$projectId/$artifactId';

  /// Parses [path], or returns `null` when it does not follow D4 exactly.
  /// A path that does not match is an ordinary HTML card.
  static DesignArtifactRef? fromPath(String path) {
    if (path.isEmpty || path.length > 1024) return null;
    final normalized = path.replaceAll('\\', '/');
    final segments = normalized.split('/');
    if (segments.length < 5) return null;
    // A traversal segment anywhere disqualifies the path, even if the tail
    // looks right: the identity must be the real storage location.
    if (segments.any((s) => s == '..' || s == '.')) return null;
    final count = segments.length;
    final file = segments[count - 1];
    final artifactId = segments[count - 2];
    final projectId = segments[count - 3];
    if (segments[count - 4] != 'design' || segments[count - 5] != 'artifacts') {
      return null;
    }
    if (!_idPattern.hasMatch(projectId) || !_idPattern.hasMatch(artifactId)) {
      return null;
    }
    final match = _fileNamePattern.firstMatch(file);
    if (match == null) return null;
    final slug = match.group(1)!;
    final n = int.parse(match.group(2)!);
    if (!_slugPattern.hasMatch(slug) || n < 1) return null;
    return DesignArtifactRef(
      path: path,
      projectId: projectId,
      artifactId: artifactId,
      slug: slug,
      n: n,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DesignArtifactRef &&
      other.projectId == projectId &&
      other.artifactId == artifactId &&
      other.n == n &&
      other.path == path;

  @override
  int get hashCode => Object.hash(projectId, artifactId, n, path);

  @override
  String toString() => 'DesignArtifactRef($artifactKey r$n)';
}

/// The `hermes-artifact` meta of a delivered document (D4). Fields are plain
/// text; nothing here is executed or used as a URL.
class DesignArtifactMeta {
  const DesignArtifactMeta({
    required this.projectId,
    required this.artifactId,
    required this.revisionId,
    required this.n,
    required this.title,
    this.parentN,
  });

  final String projectId;
  final String artifactId;

  /// The Open Design revision id (an opaque id, D4 rules).
  final String revisionId;
  final int n;
  final String title;

  /// Present when the revision was made from an older one (D10).
  final int? parentN;

  /// Whether this meta names the same revision as [ref].
  bool agreesWith(DesignArtifactRef ref) =>
      projectId == ref.projectId && artifactId == ref.artifactId && n == ref.n;
}

/// What the head of a document says about its identity.
sealed class DesignArtifactMetaResult {
  const DesignArtifactMetaResult();
}

/// The document has no `hermes-artifact` meta.
final class DesignArtifactMetaMissing extends DesignArtifactMetaResult {
  const DesignArtifactMetaMissing();
}

/// The meta is present but does not follow D4 (malformed, oversized, or
/// carrying markup). The card is then an ordinary HTML card.
final class DesignArtifactMetaInvalid extends DesignArtifactMetaResult {
  const DesignArtifactMetaInvalid();
}

final class DesignArtifactMetaFound extends DesignArtifactMetaResult {
  const DesignArtifactMetaFound(this.meta);
  final DesignArtifactMeta meta;
}

/// Only the head is searched; the meta must sit in the first part of the
/// file, where the helper injects it.
const int _metaSearchBytes = 64 * 1024;

/// Upper bound on a meta `content` value. Anything longer is invalid.
const int _metaContentMax = 512;

final RegExp _metaTagPattern = RegExp(
  r'''<meta\b[^>]*\bname\s*=\s*["']?hermes-artifact["']?[^>]*>''',
  caseSensitive: false,
);

final RegExp _fieldSeparator = RegExp(
  r';(?=\s*(?:project|artifact|revision|n|title|parent)=)',
);

final RegExp _contentAttrPattern = RegExp(
  r'''\bcontent\s*=\s*(?:"([^"]*)"|'([^']*)')''',
  caseSensitive: false,
);

/// Reads the `hermes-artifact` meta from [bytes] (D4).
DesignArtifactMetaResult parseDesignArtifactMeta(Uint8List bytes) {
  final head = bytes.length > _metaSearchBytes
      ? bytes.sublist(0, _metaSearchBytes)
      : bytes;
  final text = utf8.decode(head, allowMalformed: true);
  final matches = _metaTagPattern.allMatches(text).toList();
  if (matches.isEmpty) return const DesignArtifactMetaMissing();
  // Two identity tags disagree by construction: the helper writes one.
  if (matches.length > 1) return const DesignArtifactMetaInvalid();
  final contentMatch = _contentAttrPattern.firstMatch(matches.first.group(0)!);
  if (contentMatch == null) return const DesignArtifactMetaInvalid();
  final content = contentMatch.group(1) ?? contentMatch.group(2) ?? '';
  if (content.isEmpty || content.length > _metaContentMax) {
    return const DesignArtifactMetaInvalid();
  }
  if (content.contains('<') || content.contains('>')) {
    return const DesignArtifactMetaInvalid();
  }
  final fields = <String, String>{};
  // Split only before a known field, so a title may contain `;` (for
  // example from a character reference such as `&amp;`).
  for (final part in content.split(_fieldSeparator)) {
    final eq = part.indexOf('=');
    if (eq <= 0) return const DesignArtifactMetaInvalid();
    final key = part.substring(0, eq).trim();
    final value = part.substring(eq + 1).trim();
    if (fields.containsKey(key)) return const DesignArtifactMetaInvalid();
    fields[key] = value;
  }
  final project = fields['project'];
  final artifact = fields['artifact'];
  final revision = fields['revision'];
  final nText = fields['n'];
  final title = fields['title'] ?? '';
  if (project == null ||
      artifact == null ||
      revision == null ||
      nText == null ||
      !_idPattern.hasMatch(project) ||
      !_idPattern.hasMatch(artifact) ||
      !_idPattern.hasMatch(revision)) {
    return const DesignArtifactMetaInvalid();
  }
  final n = _positiveInt(nText);
  if (n == null) return const DesignArtifactMetaInvalid();
  if (title.length > kDesignArtifactTitleMax) {
    return const DesignArtifactMetaInvalid();
  }
  int? parentN;
  final parentText = fields['parent'];
  if (parentText != null) {
    parentN = _positiveInt(parentText);
    if (parentN == null || parentN >= n) {
      return const DesignArtifactMetaInvalid();
    }
  }
  return DesignArtifactMetaFound(
    DesignArtifactMeta(
      projectId: project,
      artifactId: artifact,
      revisionId: revision,
      n: n,
      title: _decodeEntities(title),
      parentN: parentN,
    ),
  );
}

int? _positiveInt(String text) {
  if (!RegExp(r'^[1-9][0-9]{0,8}$').hasMatch(text)) return null;
  return int.parse(text);
}

/// Decodes the few character references an attribute value may carry, so
/// the title shows as text. The result is only ever drawn as plain text.
String _decodeEntities(String value) => value
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');

/// Every revision of every artifact known in one chat, derived from the
/// transcript's `MEDIA:` paths alone (D6).
class DesignArtifactHistory {
  DesignArtifactHistory(Iterable<DesignArtifactRef> refs) {
    for (final ref in refs) {
      final list = _byArtifact.putIfAbsent(ref.artifactKey, () => []);
      if (!list.any((r) => r.n == ref.n)) list.add(ref);
    }
    for (final list in _byArtifact.values) {
      list.sort((a, b) => a.n.compareTo(b.n));
    }
  }

  static final DesignArtifactHistory empty = DesignArtifactHistory(const []);

  final Map<String, List<DesignArtifactRef>> _byArtifact = {};

  bool get isEmpty => _byArtifact.isEmpty;

  /// Every artifact key, in first-seen order.
  Iterable<String> get artifactKeys => _byArtifact.keys;

  /// Revisions of [ref]'s artifact ordered by N; includes [ref] when known.
  List<DesignArtifactRef> revisionsOf(DesignArtifactRef ref) =>
      List.unmodifiable(_byArtifact[ref.artifactKey] ?? const []);

  /// The head (highest N) of [ref]'s artifact, or [ref] itself when the
  /// history does not know the artifact yet.
  DesignArtifactRef headOf(DesignArtifactRef ref) {
    final list = _byArtifact[ref.artifactKey];
    if (list == null || list.isEmpty) return ref;
    final head = list.last;
    return head.n >= ref.n ? head : ref;
  }

  bool isHead(DesignArtifactRef ref) => headOf(ref).n == ref.n;

  /// The other revisions of [ref]'s artifact.
  List<DesignArtifactRef> siblingsOf(DesignArtifactRef ref) => [
    for (final other in revisionsOf(ref))
      if (other.n != ref.n) other,
  ];

  bool sameAs(DesignArtifactHistory other) {
    if (other._byArtifact.length != _byArtifact.length) return false;
    for (final entry in _byArtifact.entries) {
      final theirs = other._byArtifact[entry.key];
      if (theirs == null || theirs.length != entry.value.length) return false;
      for (var i = 0; i < theirs.length; i++) {
        if (theirs[i] != entry.value[i]) return false;
      }
    }
    return true;
  }
}

/// What was on screen when a draft began (D5). Sent as references only.
sealed class ChatReferent {
  const ChatReferent();

  /// The labelled block appended to the sent text.
  String get contextBlock;
}

final class ArtifactReferent extends ChatReferent {
  const ArtifactReferent(this.ref, {required this.isHead});

  final DesignArtifactRef ref;

  /// Whether [ref] was the head when the snapshot was taken.
  final bool isHead;

  @override
  String get contextBlock =>
      '$kViewingArtifactHeader\n'
      'project: ${ref.projectId}\n'
      'artifact: ${ref.artifactId}\n'
      'revision: ${ref.n}\n'
      'head: ${isHead ? 'yes' : 'no'}';

  @override
  bool operator ==(Object other) =>
      other is ArtifactReferent && other.ref == ref && other.isHead == isHead;

  @override
  int get hashCode => Object.hash(ref, isHead);

  @override
  String toString() => 'ArtifactReferent($ref, head: $isHead)';
}

final class SurfaceReferent extends ChatReferent {
  const SurfaceReferent(this.surfaceId, {this.revision});

  final String surfaceId;
  final int? revision;

  @override
  String get contextBlock =>
      '$kViewingSurfaceHeader\n'
      'surface: ${_oneLine(surfaceId)}'
      '${revision == null ? '' : '\nrevision: $revision'}';

  @override
  bool operator ==(Object other) =>
      other is SurfaceReferent &&
      other.surfaceId == surfaceId &&
      other.revision == revision;

  @override
  int get hashCode => Object.hash(surfaceId, revision);

  @override
  String toString() => 'SurfaceReferent($surfaceId r$revision)';
}

String _oneLine(String value) {
  final flat = value.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  return flat.length > 200 ? flat.substring(0, 200) : flat;
}

const String kViewingArtifactHeader = '[viewing artifact]';
const String kViewingSurfaceHeader = '[viewing surface]';

/// The text sent for [text] with [referent] attached (D5): the owner's words
/// first, then a blank line and the labelled block. No referent, no block.
String attachReferentContext(String text, ChatReferent? referent) {
  if (referent == null) return text;
  return '$text\n\n${referent.contextBlock}';
}

/// The fields the app writes in a referent block (D5). Only a block made
/// of these, in a trailing position, is the app's; anything else is the
/// owner's own words and is kept.
const String _referentKeys = '(?:project|artifact|revision|head|surface)';

final RegExp _trailingContextPattern = RegExp(
  '\\n\\n\\[viewing (?:artifact|surface)\\]\\n'
  '(?:$_referentKeys: [^\\n]*(?:\\n|\$)){1,4}\$',
);

/// [text] without a trailing referent block, for display, edit and export.
/// Text with no block is returned unchanged; a `[viewing …]` line the owner
/// typed mid-message, or one with fields the app never writes, is kept.
String stripReferentContext(String text) {
  final match = _trailingContextPattern.firstMatch(text);
  if (match == null) return text;
  return text.substring(0, match.start);
}

/// A gateway session preview without the referent block the app appended to
/// the message it was cut from. The gateway joins the message's whitespace
/// into single spaces and cuts it at 80 characters with `...`, so the
/// block arrives flattened at the end and possibly cut short; a cut block
/// is removed from its header on, leaving the owner's whole words with no
/// `...`. The owner's own words are kept, as is a
/// `[viewing …]` they typed that is not followed by the app's fields.
String stripReferentPreview(String preview) {
  final cut = preview.endsWith('...');
  final body = cut ? preview.substring(0, preview.length - 3) : preview;
  final whole = RegExp(
    '\\s*\\[viewing (?:artifact|surface)\\]'
    '(?: $_referentKeys: .*?){1,4}\$',
  ).firstMatch(body);
  if (whole != null) {
    return body.substring(0, whole.start).trimRight();
  }
  if (!cut) return preview;
  // Cut inside the block: the header, perhaps partial, then at most a
  // partial run of the app's fields.
  final header = RegExp(r'\s\[viewing(?: [a-z]*\]?)?').allMatches(body);
  for (final match in header) {
    final rest = body.substring(match.end);
    final complete = body.substring(match.start, match.end).trim();
    final headerWhole =
        complete == kViewingArtifactHeader || complete == kViewingSurfaceHeader;
    final partialHeader =
        rest.isEmpty &&
        (kViewingArtifactHeader.startsWith(complete) ||
            kViewingSurfaceHeader.startsWith(complete));
    if (partialHeader ||
        (headerWhole &&
            RegExp(
              '^(?: $_referentKeys: \\S*)*(?: [a-z]*:? ?\\S*)?\$',
            ).hasMatch(rest))) {
      // The cut fell inside the block, so the owner's words are whole.
      return body.substring(0, match.start).trimRight();
    }
  }
  return preview;
}

/// Holds the referent of the draft in progress (D5, owner decision R8):
/// taken when a draft begins, kept until it is sent or cleared.
class ReferentSnapshot {
  ChatReferent? _referent;
  bool _active = false;

  /// Whether a draft is in progress (a snapshot was taken, maybe of none).
  bool get active => _active;
  ChatReferent? get referent => _referent;

  /// Called when typing or dictation begins. A draft already in progress
  /// keeps its snapshot.
  void begin(ChatReferent? Function() visibleSubject) {
    if (_active) return;
    _active = true;
    _referent = visibleSubject();
  }

  /// Called when the draft is cleared without sending.
  void clear() {
    _active = false;
    _referent = null;
  }

  /// The referent handed over by the last [take].
  ChatReferent? get lastTaken => _lastTaken;
  ChatReferent? _lastTaken;

  /// Hands over the referent for a send and ends the draft.
  ChatReferent? take() {
    final referent = _referent;
    clear();
    _lastTaken = referent;
    return referent;
  }

  /// Puts a referent back after a rejected send.
  void restore(ChatReferent? referent) {
    _active = true;
    _referent = referent;
  }
}
