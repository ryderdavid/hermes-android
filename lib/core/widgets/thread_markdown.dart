import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import 'markdown_tables.dart';

/// Markdown for a worker's completion report in the main chat.
///
/// It renders prose, bold and italic, inline code, lists and links in the
/// card's body style. It is deliberately inert, because the text is written
/// by a worker:
///
/// * images are never fetched; an image shows its alt text instead;
/// * links are styled but a tap does nothing (no navigation, no download).
///
/// The text is not selectable by itself: put it under a [SelectionArea], as
/// the cards do, so a selection can run across paragraphs and list items.
///
/// With [maxLines] it is a preview: only a bounded head of the source is
/// parsed and laid out ([threadMarkdownPreview]), and that is clipped to
/// [maxLines] body lines with the last lines fading out. The head ends on
/// a complete block or line, with any open fence or inline span closed, so
/// the cut never shows `**`, a backtick or a fence. A source that fits the
/// budget is rendered unchanged. Select all still copies the whole source
/// of a cut preview.
///
/// [onClippedChanged] reports, after the frame that settles it, whether the
/// preview hides part of the report: the source was cut before parsing, or
/// the rendered head is taller than [maxLines] at the card's width. A
/// disclosure can then offer the whole report only when there is more.
class ThreadMarkdown extends StatelessWidget {
  const ThreadMarkdown({
    required this.data,
    this.color,
    this.maxLines,
    this.onClippedChanged,
    super.key,
  });

  final String data;

  /// The text colour. Defaults to the body text colour of the theme.
  final Color? color;

  /// Bounds the height to this many lines of body text. `null` is unbounded.
  final int? maxLines;

  /// Called with whether a [maxLines] preview hides part of [data], each
  /// time that changes (first with `true` if it starts clipped). Never
  /// called for an unbounded body.
  final ValueChanged<bool>? onClippedChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
      color: color,
    );
    Widget markdown(String source) => MarkdownBody(
      data: source,
      // Keeps the worker's single line breaks, as the plain text did.
      softLineBreak: true,
      styleSheet: threadMarkdownStyleSheet(theme, base),
      // No onTapLink: a link is styled but inert.
      sizedImageBuilder: (config) => _ImageAlt(config.alt, style: base),
    );
    final lines = maxLines;
    if (lines == null) return markdown(data);
    final scaler = MediaQuery.textScalerOf(context);
    final fontSize = scaler.scale(base.fontSize ?? 14);
    final lineHeight = fontSize * (base.height ?? 1.43);
    final preview = threadMarkdownPreview(
      data,
      maxChars: threadMarkdownPreviewChars(
        // The card is narrower than the screen, so this errs long.
        width: MediaQuery.sizeOf(context).width,
        fontSize: fontSize,
        maxLines: lines,
      ),
      maxLines: lines * 4,
    );
    final bound = ThreadMarkdownBound(
      maxHeight: lineHeight * lines,
      fadeExtent: lineHeight * 1.5,
      // Any opaque colour: the fade uses only its alpha.
      maskColor: theme.colorScheme.onSurface,
      truncated: preview.truncated,
      onFadesChanged: onClippedChanged,
      child: markdown(preview.source),
    );
    if (!preview.truncated || SelectionContainer.maybeOf(context) == null) {
      return bound;
    }
    return _WholeSourceSelection(source: data, child: bound);
  }
}

/// A bounded head of a Markdown [source] for a clipped preview.
@immutable
class ThreadMarkdownPreview {
  const ThreadMarkdownPreview(this.source, {required this.truncated});

  /// The Markdown to parse: the whole input, or a well-formed head of it.
  final String source;

  /// Whether [source] is only a head of the input.
  final bool truncated;
}

/// The character budget of a [maxLines] preview at [fontSize] in [width]:
/// twice what the narrowest plausible text (0.35em a character) needs to
/// fill the lines, so a cut sits well below the visible part.
int threadMarkdownPreviewChars({
  required double width,
  required double fontSize,
  required int maxLines,
}) {
  final perLine = (width / math.max(1.0, fontSize * 0.35)).ceil();
  return (perLine * maxLines * 2).clamp(512, 16384);
}

/// The head of [data] that a preview parses: at most [maxChars] characters
/// and [maxLines] non-blank lines. Only that head is read.
///
/// A [data] within both budgets comes back unchanged. Otherwise the head
/// ends, in order of preference, before a blank line outside a code fence
/// (a block boundary), at the end of a line, or at a space in an overlong
/// line, as long as that keeps at least half of the budget. An open code
/// fence is then closed, and inside a cut paragraph an open code span or
/// emphasis is closed and an unfinished link is dropped, so the parsed
/// head shows no raw syntax.
ThreadMarkdownPreview threadMarkdownPreview(
  String data, {
  required int maxChars,
  required int maxLines,
}) {
  assert(maxChars > 0 && maxLines > 0);
  final limit = math.min(data.length, maxChars);
  _Fence? fence;
  var nonBlank = 0;
  var lineStart = 0;
  // Before the last blank line outside a fence, and after the last
  // complete line, with the fence open at that point.
  var blankCut = -1;
  var lineCut = -1;
  _Fence? fenceAtLineCut;
  var end = limit;
  var linesFull = false;
  while (lineStart < limit) {
    var newline = lineStart;
    while (newline < limit && data.codeUnitAt(newline) != 0x0A) {
      newline++;
    }
    // A line that runs past the budget is not complete.
    if (newline == limit && limit < data.length) break;
    final line = data.substring(lineStart, newline);
    if (line.trim().isEmpty) {
      if (fence == null && lineStart > 0) blankCut = lineStart;
    } else {
      if (++nonBlank > maxLines) {
        end = lineStart;
        linesFull = true;
        break;
      }
      fence = _Fence.after(fence, line);
    }
    lineCut = newline;
    fenceAtLineCut = fence;
    lineStart = newline + 1;
  }
  if (!linesFull && limit == data.length) {
    return ThreadMarkdownPreview(data, truncated: false);
  }

  final floor = end ~/ 2;
  int cut;
  _Fence? open;
  if (blankCut > 0 && blankCut >= floor) {
    cut = blankCut;
    open = null;
  } else if (lineCut > 0 && lineCut >= floor) {
    cut = lineCut;
    open = fenceAtLineCut;
  } else {
    // One overlong line: cut it at a space, else at the budget.
    open = fence;
    final from = math.max(floor, lineCut + 1);
    cut = end;
    for (var i = end - 1; i > from; i--) {
      final unit = data.codeUnitAt(i);
      if (unit == 0x20 || unit == 0x09) {
        cut = i;
        break;
      }
    }
    // Never split a surrogate pair.
    if (cut == end && cut > 0 && _isHighSurrogate(data.codeUnitAt(cut - 1))) {
      cut--;
    }
  }
  var head = data.substring(0, cut).trimRight();
  if (open != null) {
    head = '$head\n${open.closer}';
  } else if (cut != blankCut) {
    // The cut is inside a paragraph: balance its inline syntax.
    final blockStart = math.max(0, blankCut);
    final block = _balanceInline(
      head.substring(blockStart),
      floor - blockStart,
    );
    head = head.substring(0, blockStart) + block;
  }
  return ThreadMarkdownPreview(
    inertUnresolvedReferences(head),
    truncated: true,
  );
}

/// [head], a cut preview, with every full or collapsed reference link or
/// image whose definition is not in [head] (`[text][label]`, `[text][]`,
/// `![alt][label]`) replaced by its plain text.
///
/// The definition of such a reference may sit beyond the cut, where the
/// preview cannot look without reading the whole report, and without it
/// the parser would print the brackets raw. The plain label is inert, as
/// a link in the preview is anyway. References defined inside [head],
/// inline links, shortcut references (`[label]`, indistinguishable from
/// literal bracket text), escaped brackets and code are left alone. Only
/// the preview is rewritten; the full report and its copy are not.
@visibleForTesting
String inertUnresolvedReferences(String head) {
  if (!head.contains('][')) return head;
  final lines = head.split('\n');
  // Pass 1: the labels defined in the head, outside code fences.
  final defined = <String>{};
  _Fence? fence;
  for (final line in lines) {
    if (fence == null) {
      final match = _definition.firstMatch(line);
      if (match != null) defined.add(_normalizeLabel(match.group(1)!));
    }
    if (line.trim().isNotEmpty) fence = _Fence.after(fence, line);
  }
  // Pass 2: rewrite unresolved references in each paragraph run of lines
  // outside fences and indented code.
  // Each chunk is one line or one paragraph of lines, so joining the
  // chunks with newlines restores the structure.
  final chunks = <String>[];
  final paragraph = <String>[];
  void flush() {
    if (paragraph.isEmpty) return;
    chunks.add(_rewriteReferences(paragraph.join('\n'), defined));
    paragraph.clear();
  }

  fence = null;
  var previousBlank = true;
  var previousCode = false;
  for (final line in lines) {
    final blank = line.trim().isEmpty;
    final indent = line.length - line.trimLeft().length;
    final inFence = fence != null;
    if (!blank) fence = _Fence.after(fence, line);
    // A fence line, a line inside a fence, or indented code.
    final fenced = !blank && (inFence || fence != null);
    final indentedCode =
        !blank && !inFence && indent >= 4 && (previousBlank || previousCode);
    if (blank || fenced || indentedCode) {
      flush();
      chunks.add(line);
    } else {
      paragraph.add(line);
    }
    previousCode = indentedCode || (previousCode && blank);
    previousBlank = blank;
  }
  flush();
  return chunks.join('\n');
}

/// A link reference definition line: `[label]: destination`.
final _definition = RegExp(r'^ {0,3}\[((?:[^\[\]\\]|\\.){1,999})\]:');

String _normalizeLabel(String label) =>
    label.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// The index of the `]` that closes the `[` at [open] in [text], skipping
/// escapes and code spans, or null within [_maxLinkText] characters.
int? _closingBracket(String text, int open) {
  var depth = 0;
  final limit = math.min(text.length, open + _maxLinkText);
  var i = open;
  while (i < limit) {
    final unit = text.codeUnitAt(i);
    if (unit == 0x5C) {
      i += 2;
      continue;
    }
    if (unit == 0x60) {
      final run = _runLength(text, i, unit);
      final close = text.indexOf('`' * run, i + run);
      if (close < 0 || close >= limit) return null;
      i = close + run;
      continue;
    }
    if (unit == 0x5B) depth++;
    if (unit == 0x5D && --depth == 0) return i;
    i++;
  }
  return null;
}

/// How far a link text or label may run before the scan gives up.
const _maxLinkText = 1000;

String _rewriteReferences(String text, Set<String> defined) {
  if (!text.contains('][')) return text;
  final out = StringBuffer();
  var copied = 0;
  var i = 0;
  while (i < text.length) {
    final unit = text.codeUnitAt(i);
    if (unit == 0x5C) {
      i += 2;
      continue;
    }
    if (unit == 0x60) {
      // Skip a whole code span; an unmatched run is literal.
      final run = _runLength(text, i, unit);
      final close = text.indexOf('`' * run, i + run);
      i = close < 0 ? i + run : close + run;
      continue;
    }
    if (unit != 0x5B) {
      i++;
      continue;
    }
    final textEnd = _closingBracket(text, i);
    if (textEnd == null) {
      i++;
      continue;
    }
    if (textEnd + 1 >= text.length || text.codeUnitAt(textEnd + 1) != 0x5B) {
      // An inline link, a shortcut reference or literal brackets.
      i = textEnd + 1;
      continue;
    }
    final labelStart = textEnd + 2;
    final labelEnd = text.indexOf(']', labelStart);
    if (labelEnd < 0 || labelEnd - labelStart > 999) {
      i = textEnd + 1;
      continue;
    }
    final rawLabel = text.substring(labelStart, labelEnd);
    if (rawLabel.contains('[') || rawLabel.endsWith(r'\')) {
      i = textEnd + 1;
      continue;
    }
    final linkText = text.substring(i + 1, textEnd);
    final label = rawLabel.trim().isEmpty ? linkText : rawLabel;
    if (defined.contains(_normalizeLabel(label))) {
      i = labelEnd + 1;
      continue;
    }
    final image = i > 0 && text.codeUnitAt(i - 1) == 0x21;
    final start = image ? i - 1 : i;
    out
      ..write(text.substring(copied, start))
      ..write(linkText);
    copied = labelEnd + 1;
    i = labelEnd + 1;
  }
  if (copied == 0) return text;
  out.write(text.substring(copied));
  return out.toString();
}

bool _isHighSurrogate(int unit) => unit >= 0xD800 && unit <= 0xDBFF;

/// An open code fence: its character and length.
class _Fence {
  const _Fence(this.char, this.length);

  final String char;
  final int length;

  String get closer => char * length;

  static final _opener = RegExp(r'^(`{3,}|~{3,})(.*)$');

  /// The fence open after [line], given the one open before it.
  static _Fence? after(_Fence? open, String line) {
    // Lenient about indentation: fences in list items are indented.
    final text = line.trim();
    if (open != null) {
      final closes =
          text.length >= open.length &&
          text.split('').every((c) => c == open.char);
      return closes ? null : open;
    }
    final match = _opener.firstMatch(text);
    if (match == null) return null;
    final run = match.group(1)!;
    // A backtick fence's info string has no backtick.
    if (run[0] == '`' && match.group(2)!.contains('`')) return null;
    return _Fence(run[0], run.length);
  }
}

/// [text], the cut end of a paragraph, made well-formed: an unfinished
/// link that starts at or after [keep] is dropped, then an open code span
/// and open emphasis are closed. Approximates CommonMark's rules; a closer
/// it adds by mistake lands at the cut, below the visible preview.
String _balanceInline(String text, int keep) {
  var result = text;
  final linkStart = _unfinishedLinkStart(result);
  if (linkStart != null && linkStart >= keep) {
    result = result.substring(0, linkStart).trimRight();
  }
  return result + _inlineClosers(result);
}

bool _isSpace(int unit) =>
    unit == 0x20 || unit == 0x09 || unit == 0x0A || unit == 0x0D;

bool _isAlphanumeric(int unit) =>
    (unit >= 0x30 && unit <= 0x39) ||
    (unit >= 0x41 && unit <= 0x5A) ||
    (unit >= 0x61 && unit <= 0x7A) ||
    unit > 0x7F;

/// The length of the run of [unit] that starts at [start] in [text].
int _runLength(String text, int start, int unit) {
  var i = start;
  while (i < text.length && text.codeUnitAt(i) == unit) {
    i++;
  }
  return i - start;
}

/// Where the outermost link or image still open at the end of [text]
/// starts (its text or its destination unclosed), or null.
int? _unfinishedLinkStart(String text) {
  int? code;
  int? start;
  var depth = 0;
  var inDestination = false;
  var i = 0;
  while (i < text.length) {
    final unit = text.codeUnitAt(i);
    if (inDestination) {
      if (unit == 0x29) {
        inDestination = false;
        start = null;
      }
      i++;
      continue;
    }
    if (unit == 0x5C) {
      i += 2;
      continue;
    }
    if (unit == 0x60) {
      final run = _runLength(text, i, unit);
      code = code == null ? run : (code == run ? null : code);
      i += run;
      continue;
    }
    if (code != null) {
      i++;
      continue;
    }
    if (unit == 0x5B) {
      if (depth == 0) {
        start = i > 0 && text.codeUnitAt(i - 1) == 0x21 ? i - 1 : i;
      }
      depth++;
    } else if (unit == 0x5D && depth > 0) {
      depth--;
      if (depth == 0) {
        if (i + 1 < text.length && text.codeUnitAt(i + 1) == 0x28) {
          inDestination = true;
          i += 2;
          continue;
        }
        start = null;
      }
    }
    i++;
  }
  return depth > 0 || inDestination ? start : null;
}

/// What closes the code span and emphasis still open at the end of [text].
String _inlineClosers(String text) {
  int? code;
  final open = <String>[];
  var i = 0;
  while (i < text.length) {
    final unit = text.codeUnitAt(i);
    if (unit == 0x5C && code == null) {
      i += 2;
      continue;
    }
    if (unit == 0x60) {
      final run = _runLength(text, i, unit);
      code = code == null ? run : (code == run ? null : code);
      i += run;
      continue;
    }
    final emphasis = unit == 0x2A || unit == 0x5F || unit == 0x7E;
    if (code != null || !emphasis) {
      i++;
      continue;
    }
    final run = _runLength(text, i, unit);
    final before = i > 0 ? text.codeUnitAt(i - 1) : 0x20;
    final after = i + run < text.length ? text.codeUnitAt(i + run) : 0x20;
    var canOpen = !_isSpace(after);
    var canClose = !_isSpace(before);
    if (unit == 0x5F) {
      // snake_case is not emphasis.
      canOpen = canOpen && !_isAlphanumeric(before);
      canClose = canClose && !_isAlphanumeric(after);
    }
    final char = String.fromCharCode(unit);
    final isTilde = unit == 0x7E;
    if (isTilde && run < 2) {
      i += run;
      continue;
    }
    final match = canClose ? open.lastIndexWhere((d) => d[0] == char) : -1;
    if (match >= 0) {
      open.removeRange(match, open.length);
    } else if (canOpen) {
      open.add(char * math.min(run, isTilde ? 2 : 3));
    }
    i += run;
  }
  return [if (code != null) '`' * code, ...open.reversed].join();
}

/// Under a [SelectionArea], makes Select all on a cut preview copy the
/// whole [source] rather than just the parsed head. Any other selection
/// copies what it covers.
class _WholeSourceSelection extends StatefulWidget {
  const _WholeSourceSelection({required this.source, required this.child});

  final String source;
  final Widget child;

  @override
  State<_WholeSourceSelection> createState() => _WholeSourceSelectionState();
}

class _WholeSourceSelectionState extends State<_WholeSourceSelection> {
  late final _delegate = _WholeSourceSelectionDelegate(widget.source);

  @override
  void didUpdateWidget(_WholeSourceSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    _delegate.source = widget.source;
  }

  @override
  void dispose() {
    _delegate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SelectionContainer(delegate: _delegate, child: widget.child);
}

class _WholeSourceSelectionDelegate extends StaticSelectionContainerDelegate {
  _WholeSourceSelectionDelegate(this.source);

  String source;
  bool _all = false;

  @override
  SelectionResult dispatchSelectionEvent(SelectionEvent event) {
    _all = event.type == SelectionEventType.selectAll;
    return super.dispatchSelectionEvent(event);
  }

  @override
  SelectedContent? getSelectedContent() {
    final content = super.getSelectedContent();
    if (!_all || content == null) return content;
    return SelectedContent(plainText: source);
  }
}

/// The card style: the given body style for prose, the chat's inline code
/// treatment, and headings kept to title size so a report stays compact.
MarkdownStyleSheet threadMarkdownStyleSheet(ThemeData theme, TextStyle base) {
  final scheme = theme.colorScheme;
  final heading = (theme.textTheme.titleSmall ?? base).copyWith(
    color: base.color,
  );
  return MarkdownStyleSheet(
    p: base,
    listBullet: base,
    tableBody: base,
    tableHead: base.copyWith(fontWeight: FontWeight.bold),
    tableHeadAlign: TextAlign.start,
    // Wide tables scroll sideways in their own box (artboard 31).
    tableColumnWidth: MarkdownTables.columnWidth,
    tableBorder: MarkdownTables.border(scheme),
    tableCellsPadding: MarkdownTables.cellPadding,
    strong: base.copyWith(fontWeight: FontWeight.bold),
    em: base.copyWith(fontStyle: FontStyle.italic),
    del: base.copyWith(decoration: TextDecoration.lineThrough),
    a: base.copyWith(color: scheme.primary),
    // Same inline code as chat messages.
    code: base.copyWith(
      backgroundColor: scheme.surfaceContainerHighest,
      fontFamily: 'monospace',
    ),
    codeblockPadding: const EdgeInsets.all(8),
    codeblockDecoration: BoxDecoration(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
    ),
    h1: heading,
    h2: heading,
    h3: heading,
    h4: heading,
    h5: heading,
    h6: heading,
    blockquote: base.copyWith(color: scheme.onSurfaceVariant),
    blockquoteDecoration: BoxDecoration(
      border: Border(left: BorderSide(color: scheme.primary, width: 3)),
    ),
    blockquotePadding: const EdgeInsets.only(left: 12),
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(color: scheme.outlineVariant)),
    ),
    checkbox: base,
    blockSpacing: 8,
  );
}

class _ImageAlt extends StatelessWidget {
  const _ImageAlt(this.alt, {required this.style});

  final String? alt;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final text = alt?.trim() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();
    return Text(
      text,
      style: style.copyWith(
        fontStyle: FontStyle.italic,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Lays its child out at full height and shows at most [maxHeight] of it.
/// When the child is taller, it is clipped and its last [fadeExtent] fades
/// out, so the cut reads as "more below" rather than as a sliced line.
/// A [truncated] child (a cut preview) fades even when it fits.
///
/// The fade is a compositing layer, so this needs compositing exactly
/// while it fades, and works without any repaint boundary around it.
class ThreadMarkdownBound extends SingleChildRenderObjectWidget {
  const ThreadMarkdownBound({
    required this.maxHeight,
    required this.fadeExtent,
    required this.maskColor,
    this.truncated = false,
    this.onFadesChanged,
    super.child,
    super.key,
  });

  final double maxHeight;
  final double fadeExtent;

  /// The fade's mask colour; only its opacity is used.
  final Color maskColor;

  /// Whether the child is only the head of the content.
  final bool truncated;

  /// Told, after the frame, whenever [RenderThreadMarkdownBound.fades]
  /// changes; the first report is a `true` (a preview that starts cut).
  final ValueChanged<bool>? onFadesChanged;

  @override
  RenderThreadMarkdownBound createRenderObject(BuildContext context) =>
      RenderThreadMarkdownBound(
        maxHeight: maxHeight,
        fadeExtent: fadeExtent,
        maskColor: maskColor,
        truncated: truncated,
        onFadesChanged: onFadesChanged,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderThreadMarkdownBound renderObject,
  ) {
    renderObject
      ..maxHeight = maxHeight
      ..fadeExtent = fadeExtent
      ..maskColor = maskColor
      ..truncated = truncated
      ..onFadesChanged = onFadesChanged;
  }
}

class RenderThreadMarkdownBound extends RenderProxyBox {
  RenderThreadMarkdownBound({
    required this._maxHeight,
    required this._fadeExtent,
    required this._maskColor,
    this._truncated = false,
    this._onFadesChanged,
  });

  /// See [ThreadMarkdownBound.onFadesChanged].
  ValueChanged<bool>? get onFadesChanged => _onFadesChanged;
  ValueChanged<bool>? _onFadesChanged;
  set onFadesChanged(ValueChanged<bool>? value) {
    if (value == _onFadesChanged) return;
    _onFadesChanged = value;
    // A new listener has not heard the current state yet.
    _reportedFades = false;
    if (hasSize) _scheduleFadesReport();
  }

  /// The [fades] last reported (or being reported) to [onFadesChanged].
  bool _reportedFades = false;
  bool _reportScheduled = false;

  double _maxHeight;
  double get maxHeight => _maxHeight;
  set maxHeight(double value) {
    if (value == _maxHeight) return;
    _maxHeight = value;
    markNeedsLayout();
  }

  double _fadeExtent;
  double get fadeExtent => _fadeExtent;
  set fadeExtent(double value) {
    if (value == _fadeExtent) return;
    _fadeExtent = value;
    markNeedsPaint();
  }

  Color _maskColor;
  Color get maskColor => _maskColor;
  set maskColor(Color value) {
    if (value == _maskColor) return;
    _maskColor = value;
    markNeedsPaint();
  }

  bool _truncated;
  bool get truncated => _truncated;
  set truncated(bool value) {
    if (value == _truncated) return;
    final fadedBefore = fades;
    _truncated = value;
    if (fades != fadedBefore) markNeedsCompositingBitsUpdate();
    // Layout reports the change of [fades] to [onFadesChanged].
    markNeedsLayout();
  }

  /// Whether the child is taller than [maxHeight] and is cut.
  bool get overflows => _overflows;
  bool _overflows = false;

  /// Whether the bottom fades out: the child is cut or [truncated].
  bool get fades => child != null && (_overflows || _truncated);

  // The fade pushes a ShaderMaskLayer. Ancestors must know, or they clip
  // with the canvas, which does not reach a layer.
  @override
  bool get alwaysNeedsCompositing => fades;

  final _clip = LayerHandle<ClipRectLayer>();
  final _mask = LayerHandle<ShaderMaskLayer>();

  @override
  void performLayout() {
    final fadedBefore = fades;
    _layoutChild();
    // Compositing bits are flushed after layout, so this is in time.
    if (fades != fadedBefore) markNeedsCompositingBitsUpdate();
    _scheduleFadesReport();
  }

  /// Reports a change of [fades] after this frame: a listener may rebuild
  /// (to show a disclosure, say), which is not allowed during layout.
  void _scheduleFadesReport() {
    if (onFadesChanged == null || fades == _reportedFades) return;
    if (_reportScheduled) return;
    _reportScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _reportScheduled = false;
      final callback = onFadesChanged;
      if (!attached || callback == null) return;
      final now = fades;
      if (now == _reportedFades) return;
      _reportedFades = now;
      callback(now);
    }, debugLabel: 'ThreadMarkdownBound.fades');
  }

  void _layoutChild() {
    final child = this.child;
    if (child == null) {
      _overflows = false;
      size = constraints.smallest;
      return;
    }
    child.layout(
      BoxConstraints(
        minWidth: constraints.minWidth,
        maxWidth: constraints.maxWidth,
      ),
      parentUsesSize: true,
    );
    final cap = math.min(maxHeight, constraints.maxHeight);
    _overflows = child.size.height > cap;
    size = constraints.constrain(
      Size(child.size.width, math.min(child.size.height, cap)),
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      math.min(super.computeMinIntrinsicHeight(width), maxHeight);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      math.min(super.computeMaxIntrinsicHeight(width), maxHeight);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final full = child.getDryLayout(
      BoxConstraints(
        minWidth: constraints.minWidth,
        maxWidth: constraints.maxWidth,
      ),
    );
    final cap = math.min(maxHeight, constraints.maxHeight);
    return constraints.constrain(Size(full.width, math.min(full.height, cap)));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    return super.hitTest(result, position: position);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (!fades) {
      _clip.layer = null;
      _mask.layer = null;
      context.paintChild(child, offset);
      return;
    }
    final bounds = Offset.zero & size;
    final fade = math.min(fadeExtent, size.height);
    _clip.layer = context.pushClipRect(needsCompositing, offset, bounds, (
      context,
      offset,
    ) {
      final mask = _mask.layer ?? ShaderMaskLayer();
      // Only the alpha of the gradient matters (dstIn).
      mask
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            maskColor.withValues(alpha: 1),
            maskColor.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, size.height - fade, size.width, fade))
        ..maskRect = offset & size
        ..blendMode = BlendMode.dstIn;
      _mask.layer = mask;
      context.pushLayer(
        mask,
        (context, offset) => context.paintChild(child, offset),
        offset,
      );
    }, oldLayer: _clip.layer);
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      _overflows ? Offset.zero & size : null;

  @override
  void dispose() {
    _clip.layer = null;
    _mask.layer = null;
    super.dispose();
  }
}
