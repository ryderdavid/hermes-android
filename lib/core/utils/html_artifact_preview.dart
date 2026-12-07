/// Pure gating and CSP logic for the inline HTML artifact preview.
///
/// Everything here is deliberately free of Flutter WebView imports so the
/// decision logic is unit-testable — a WebView cannot be exercised in
/// `flutter test` widget tests. See
/// `openspec/changes/inline-html-artifact-preview/design.md` (D3/D4).
library;

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Brightness;

import 'package:html/dom.dart' as html_dom;
import 'package:html/parser.dart' as html_parser;

import 'media_tags.dart';

/// Maximum artifact size that mounts an inline preview. Bounds
/// `loadHtmlString` memory and keeps chat scrolling smooth.
const int kMaxPreviewBytes = 5 * 1024 * 1024; // 5 MiB

/// Extensions that mount an inline sandboxed preview (case-insensitive;
/// `MediaTagRef.extension` is already lowercased).
const Set<String> kPreviewableExts = {'html', 'htm'};

/// True when [ref] names an HTML artifact that may render inline.
bool isPreviewableHtmlRef(MediaTagRef ref) =>
    kPreviewableExts.contains(ref.extension);

/// True when a preview pane may mount: the message must be final (a
/// streaming `MEDIA:` path can still grow) and the downloaded size must be
/// known and within [kMaxPreviewBytes].
bool shouldMountPreview({required bool isFinal, required int? byteLength}) {
  if (!isFinal) return false;
  if (byteLength == null) return false;
  return byteLength <= kMaxPreviewBytes;
}

/// The CSP injected into every previewed artifact document. Mirrors the
/// desktop's opaque-origin sandboxed iframe: scripts run, but the page can
/// only load https: subresources (Tailwind/jsDelivr/Google Fonts used by
/// generated prototypes), cannot post forms, and cannot phone anywhere
/// except https:. `default-src 'none'` blocks everything else (plugins,
/// WebRTC, camera/mic via permissions policy is separate).
const String kArtifactPreviewCsp =
    "default-src 'none'; "
    "script-src 'unsafe-inline' https:; "
    "style-src 'unsafe-inline' https:; "
    "img-src data: blob: https:; "
    "font-src data: https:; "
    "connect-src https:; "
    "form-action 'none'; "
    "base-uri 'none'; "
    "object-src 'none'";

final RegExp _cspMetaPattern = RegExp(
  r'''<meta\s+[^>]*http-equiv\s*=\s*["']?content-security-policy["']?[^>]*>''',
  caseSensitive: false,
);

String get _cspMetaTag =>
    '<meta http-equiv="Content-Security-Policy" content="$kArtifactPreviewCsp">';

/// Injects the preview CSP into [html], replacing any existing CSP meta tag
/// (idempotent). Inserted as the first child of `<head>` when present, after
/// `<html>` otherwise, or at the very start for fragment documents.
String injectArtifactCsp(String html) {
  final stripped = html.replaceAll(_cspMetaPattern, '');
  final headMatch = RegExp(
    r'<head[^>]*>',
    caseSensitive: false,
  ).firstMatch(stripped);
  if (headMatch != null) {
    final at = headMatch.end;
    return '${stripped.substring(0, at)}$_cspMetaTag${stripped.substring(at)}';
  }
  final htmlMatch = RegExp(
    r'<html[^>]*>',
    caseSensitive: false,
  ).firstMatch(stripped);
  if (htmlMatch != null) {
    final at = htmlMatch.end;
    return '${stripped.substring(0, at)}$_cspMetaTag${stripped.substring(at)}';
  }
  return '$_cspMetaTag$stripped';
}

/// The app appearance mirrored into an adaptive artifact document.
///
/// Only these two literals ever reach the page: the host never sends
/// arbitrary strings, credentials or identifiers into the document.
enum ArtifactColorScheme {
  light,
  dark;

  /// The scheme for the app's active theme brightness. Callers pass
  /// `Theme.of(context).brightness`, which honours the in-app Appearance
  /// override; the WebView's own `prefers-color-scheme` follows the OS
  /// instead, so it can disagree.
  static ArtifactColorScheme fromBrightness(Brightness brightness) =>
      brightness == Brightness.dark
      ? ArtifactColorScheme.dark
      : ArtifactColorScheme.light;
}

/// Root attribute an adaptive artifact reads (`:root[data-hermes-color-scheme
/// ="dark"]`). Takes precedence over the document's own
/// `prefers-color-scheme` fallback in its CSS.
const String kArtifactColorSchemeAttribute = 'data-hermes-color-scheme';

/// `name` of the opt-in meta element.
const String _optInMetaName = 'hermes-color-scheme';

/// Cheap literal pre-check, so ordinary documents are never parsed. An
/// opt-in spelled with character references is not recognised (the page
/// then simply keeps its own `prefers-color-scheme` styling).
final RegExp _optInHint = RegExp(_optInMetaName, caseSensitive: false);

/// A real root start tag: `<html` then whitespace, `/` or `>`.
final RegExp _rootStartTag = RegExp(
  r'<html[\t\n\f\r />]',
  caseSensitive: false,
);

const String _htmlNamespace = 'http://www.w3.org/1999/xhtml';

/// Content-flow reports can opt in independently of app appearance. Existing
/// canvases and documents sized to their viewport keep the bounded preview.
bool artifactOptsIntoInlineContentHeight(String html) {
  const name = 'hermes-inline-layout';
  if (!html.toLowerCase().contains(name)) return false;
  final source = html.startsWith('\uFEFF') ? html.substring(1) : html;
  return _headHasMeta(html_parser.parse(source), name, 'content-height');
}

/// Measure the body rather than the root's viewport-floored scrollHeight so
/// the card can shrink after a disclosure closes. Return a ratio to account
/// for layout CSS pixels being scaled to fit the native WebView width.
const artifactContentHeightScript = '''
(() => {
  const body = document.body;
  const width = window.visualViewport?.width || window.innerWidth;
  if (!body || !width) return 0;
  const rect = body.getBoundingClientRect();
  const after = parseFloat(getComputedStyle(body).marginBottom) || 0;
  const bottom = rect.top + window.scrollY +
      Math.max(rect.height, body.scrollHeight) + Math.max(0, after);
  return bottom / width;
})()
''';

/// The host's fixed script that names the element under a point of the
/// view, for Target mode (placement rule G5). The point is a fraction of
/// the native view's width and height, so page zoom and a scaled layout
/// viewport do not matter. It returns a JSON string, or null where there is
/// no element. Nothing in the page can call it: no bridge is added.
String artifactElementAtScript(double fractionX, double fractionY) {
  final x = fractionX.clamp(0.0, 1.0).toStringAsFixed(4);
  final y = fractionY.clamp(0.0, 1.0).toStringAsFixed(4);
  return '''
(() => {
  const v = window.visualViewport;
  const w = v ? v.width : window.innerWidth;
  const h = v ? v.height : window.innerHeight;
  const el = document.elementFromPoint(
      (v ? v.offsetLeft : 0) + $x * w, (v ? v.offsetTop : 0) + $y * h);
  if (!el) return null;
  return JSON.stringify({
    tag: el.tagName.toLowerCase(),
    id: el.id || '',
    classes: Array.from(el.classList || []).slice(0, 2),
    label: el.getAttribute('aria-label') || '',
    text: (el.innerText || el.textContent || '').slice(0, 200),
  });
})()
''';
}

/// The element picked in Target mode, as the page described it. Every
/// field is untrusted page text, bounded and on one line.
class HtmlArtifactTarget {
  const HtmlArtifactTarget({
    required this.tag,
    this.id = '',
    this.classes = const [],
    this.label = '',
    this.text = '',
  });

  final String tag;
  final String id;
  final List<String> classes;
  final String label;
  final String text;

  /// Parses what [artifactElementAtScript] returned (the platform may hand
  /// back the JSON string itself or that string encoded once more), or
  /// null when it named no element.
  static HtmlArtifactTarget? parse(Object? result) {
    Object? value = result;
    for (var depth = 0; depth < 2 && value is String; depth++) {
      try {
        value = jsonDecode(value);
      } on FormatException {
        return null;
      }
    }
    if (value is! Map) return null;
    String field(Object? raw, int max) {
      if (raw is! String) return '';
      final line = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
      return line.length <= max ? line : '${line.substring(0, max - 1)}…';
    }

    final tag = field(value['tag'], 20);
    if (tag.isEmpty || !RegExp(r'^[a-z][a-z0-9-]*$').hasMatch(tag)) {
      return null;
    }
    final classes = value['classes'];
    return HtmlArtifactTarget(
      tag: tag,
      id: field(value['id'], 40),
      classes: [
        if (classes is List)
          for (final name in classes.take(2))
            if (field(name, 30) case final String c when c.isNotEmpty) c,
      ],
      label: field(value['label'], 80),
      text: field(value['text'], 80),
    );
  }

  /// A short reference for the composer, such as
  /// `<button#buy.primary> "Buy now"`.
  String describe() {
    final selector = StringBuffer(tag);
    if (id.isNotEmpty) selector.write('#$id');
    for (final name in classes) {
      selector.write('.$name');
    }
    final words = label.isNotEmpty ? label : text;
    return words.isEmpty ? '<$selector>' : '<$selector> "$words"';
  }
}

/// Where an adaptive document receives the host appearance before its
/// first paint. Only [findArtifactColorSchemeTarget] creates one, and only
/// for a document that opted in.
class ArtifactColorSchemeTarget {
  const ArtifactColorSchemeTarget._({this.offset, this.rootTagPresent = false});

  /// Source offset of the stamp, or null when no structurally safe
  /// pre-paint position was found (the page-finished sync still applies
  /// the scheme, after the first paint).
  final int? offset;

  /// True when [offset] is just after `<html` in the document's real root
  /// start tag; false when a root start tag is inserted at [offset].
  final bool rootTagPresent;
}

/// The stamp target when [html] opts in to host appearance sync with a
/// `<meta name="hermes-color-scheme" content="adaptive">` that is a direct
/// child of the parsed `<head>`, else null. Artifacts without the opt-in
/// are never touched, so arbitrary pages are not recoloured. The same
/// markup inside a comment, script, `<title>`/`<textarea>`, attribute
/// value, `<template>`, the body, or on another element does not count.
///
/// Documents that never mention the opt-in name are rejected before any
/// parsing; only those are parsed (with `package:html`, the HTML5 parsing
/// algorithm). The artifact itself is never re-serialised.
ArtifactColorSchemeTarget? findArtifactColorSchemeTarget(String html) {
  if (!_optInHint.hasMatch(html)) return null;
  // A leading BOM is dropped when the page is decoded; package:html would
  // read it as text, so parse without it and shift offsets back.
  final bom = html.startsWith('\uFEFF') ? 1 : 0;
  final document = html_parser.parse(
    bom == 0 ? html : html.substring(bom),
    generateSpans: true,
  );
  if (!_headHasMeta(document, _optInMetaName, 'adaptive')) return null;
  return _rootStampTarget(document, html, bom);
}

/// True when [html] opts in to host appearance sync; see
/// [findArtifactColorSchemeTarget].
bool artifactOptsIntoHostColorScheme(String html) =>
    findArtifactColorSchemeTarget(html) != null;

bool _headHasMeta(html_dom.Document document, String name, String value) {
  final head = document.head;
  if (head == null) return false;
  for (final child in head.children) {
    if (child.localName != 'meta' || child.namespaceUri != _htmlNamespace) {
      continue;
    }
    if (child.attributes['name']?.toLowerCase() == name &&
        child.attributes['content']?.toLowerCase() == value) {
      return true;
    }
  }
  return false;
}

/// Finds where the root element starts. Before the root, the HTML parser
/// only keeps the doctype and comments (as document children) and skips
/// whitespace, extra doctypes and stray end tags; the root is created by
/// the first other token. So, after the last leading doctype/comment and
/// any whitespace, either the real `<html …>` start tag follows, or the
/// root is implied and a `<html …>` inserted right after that last node
/// builds the same tree (the doctype, and with it the rendering mode,
/// stays first; a later `<html>` start tag only merges its attributes).
ArtifactColorSchemeTarget _rootStampTarget(
  html_dom.Document document,
  String html,
  int bom,
) {
  const none = ArtifactColorSchemeTarget._();
  var leadingEnd = 0;
  for (final node in document.nodes) {
    if (identical(node, document.documentElement)) break;
    final span = node.sourceSpan;
    if (span == null) return none;
    leadingEnd = span.end.offset;
  }
  var at = _sourceOffset(html, bom, leadingEnd);
  // package:html ends a bogus comment's span (`<?…>`, `<!x>`, `</ x>`)
  // just before its closing `>`, which such a comment cannot contain.
  if (at > bom &&
      at < html.length &&
      html.codeUnitAt(at - 1) != 0x3E &&
      html.codeUnitAt(at) == 0x3E) {
    at++;
  }
  // A comment left open runs to the end: nothing after it can take effect.
  if (at > bom && (at > html.length || html.codeUnitAt(at - 1) != 0x3E)) {
    return none;
  }
  var tag = at;
  while (tag < html.length && _isHtmlSpace(html.codeUnitAt(tag))) {
    tag++;
  }
  if (_rootStartTag.matchAsPrefix(html, tag) != null) {
    return ArtifactColorSchemeTarget._(offset: tag + 5, rootTagPresent: true);
  }
  return ArtifactColorSchemeTarget._(offset: at);
}

/// Maps a package:html source offset back into [html]: the parser reads
/// the text after a [bom] and folds each CRLF into one LF.
int _sourceOffset(String html, int bom, int parsedOffset) {
  var i = bom;
  if (!html.contains('\r\n')) return i + parsedOffset;
  for (var parsed = 0; parsed < parsedOffset && i < html.length; parsed++) {
    final crlf =
        html.codeUnitAt(i) == 0x0D &&
        i + 1 < html.length &&
        html.codeUnitAt(i + 1) == 0x0A;
    i += crlf ? 2 : 1;
  }
  return i;
}

bool _isHtmlSpace(int c) =>
    c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0C || c == 0x0D;

/// Stamps [scheme] on the root element of [html] at [target] so the first
/// paint is already in the app's appearance; [html] is otherwise returned
/// byte-for-byte. The attribute goes first in the real `<html>` start tag:
/// HTML parsers keep the first duplicate attribute, so the host value wins
/// over a default the document ships. When the root is implied, a
/// `<html …>` start tag is inserted where the parser would create it.
/// Without a safe [ArtifactColorSchemeTarget.offset], [html] is unchanged.
String applyArtifactColorScheme(
  String html,
  ArtifactColorSchemeTarget target,
  ArtifactColorScheme scheme,
) {
  final at = target.offset;
  if (at == null || at > html.length) return html;
  final attribute = '$kArtifactColorSchemeAttribute="${scheme.name}"';
  final stamp = target.rootTagPresent ? ' $attribute' : '<html $attribute>';
  return '${html.substring(0, at)}$stamp${html.substring(at)}';
}

/// One-way script that updates the root attribute of an already-loaded
/// document without reloading it, so in-page interactive state survives an
/// appearance change. Built only from [ArtifactColorScheme] literals.
String artifactColorSchemeScript(ArtifactColorScheme scheme) =>
    'document.documentElement&&document.documentElement.setAttribute('
    "'$kArtifactColorSchemeAttribute','${scheme.name}');";

/// Decodes artifact bytes as UTF-8 for `loadHtmlString`. Artifacts are
/// required to be UTF-8 (the gateway refuses undecodable publishes); the
/// replacement-character fallback keeps a bad file from throwing.
String decodeArtifactHtml(Uint8List bytes) =>
    utf8.decode(bytes, allowMalformed: true);
