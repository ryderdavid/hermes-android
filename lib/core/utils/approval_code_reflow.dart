import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:hermes_android/core/utils/approval_code_detect.dart';
import 'package:hermes_android/core/utils/code_highlight.dart';

/// Reflows a Python or R script for reading on a narrow screen, or returns
/// null when it cannot prove the result is the same program.
///
/// The reflower never runs, imports or sends the code anywhere. It may only:
/// 1. break a line inside an open `(`/`[` (and `{` in Python): after the
///    opening bracket, after a comma, and before the closing bracket, with
///    indentation derived from bracket depth;
/// 2. rewrap a whole-line comment at word boundaries, repeating its marker
///    and indentation.
///
/// It never splits a string, moves a trailing comment, touches a decorator
/// or directive comment, or changes indentation outside brackets. Sources
/// with tabs, carriage returns, backslash continuations, unknown characters
/// or ambiguous strings are refused. The result is tokenized again and must
/// match the original token for token (comments compared after joining
/// rewrapped lines), with every logical line at its original indentation;
/// otherwise the result is null and only the original is shown.
///
/// [width] is the target column count. Lines with no legal break stay
/// intact and are wider than [width].
String? reflowApprovalScript(
  String source,
  ApprovalScriptLanguage language, {
  required int width,
  @visibleForTesting String Function(String formatted)? debugTransform,
}) {
  if (source.isEmpty || source.length > kCodeHighlightMaxChars) return null;
  final _Lexed lexed;
  try {
    lexed = _Lexed.of(source, language);
  } on _Unsafe {
    return null;
  }
  String formatted;
  try {
    formatted = _Reflower(lexed, math.max(width, 20)).run();
  } on _Unsafe {
    return null;
  }
  if (debugTransform != null) formatted = debugTransform(formatted);
  return verifyApprovalReflow(source, formatted, language) ? formatted : null;
}

/// Whether [formatted] is a safe reflow of [original]: identical tokens
/// (comments joined across rewrapped lines), the same statement breaks, and
/// every logical line at its original indentation.
bool verifyApprovalReflow(
  String original,
  String formatted,
  ApprovalScriptLanguage language,
) {
  try {
    final a = _Lexed.of(original, language).signature();
    final b = _Lexed.of(formatted, language).signature();
    return listEquals(a, b);
  } on _Unsafe {
    return false;
  }
}

class _Unsafe implements Exception {
  const _Unsafe(this.reason);
  final String reason;
  @override
  String toString() => 'unsafe: $reason';
}

enum _Kind { name, number, string, op, comment }

class _Tok {
  _Tok(this.kind, this.text, this.start, this.end);
  final _Kind kind;
  final String text;
  final int start;
  final int end;
  late int line;
  late int col;
  late int endLine;
  int match = -1;

  bool get isOpen => kind == _Kind.op && _opens.contains(text);
  bool get isClose => kind == _Kind.op && _closes.contains(text);
  bool get multiline => text.contains('\n');

  static const _opens = {'(', '[', '{'};
  static const _closes = {')', ']', '}'};
}

class _Lexed {
  _Lexed._(this.source, this.language, this.tokens, this.lineStarts);

  final String source;
  final ApprovalScriptLanguage language;
  final List<_Tok> tokens;
  final List<int> lineStarts;

  /// Units: the logical lines, as `[start, end)` token ranges.
  late final List<(int, int)> units = _units();

  bool get isPython => language == ApprovalScriptLanguage.python;

  /// Brackets whose contents continue across physical lines.
  bool continues(String opener) => isPython || opener != '{';

  static _Lexed of(String source, ApprovalScriptLanguage language) {
    if (source.contains('\r') || source.contains('\f')) {
      throw const _Unsafe('carriage return or form feed');
    }
    final tokens = language == ApprovalScriptLanguage.python
        ? _lexPython(source)
        : _lexR(source);
    final lineStarts = <int>[0];
    for (var i = 0; i < source.length; i++) {
      if (source.codeUnitAt(i) == 0x0A) lineStarts.add(i + 1);
    }
    int lineOf(int offset) {
      var lo = 0;
      var hi = lineStarts.length - 1;
      while (lo < hi) {
        final mid = (lo + hi + 1) >> 1;
        if (lineStarts[mid] <= offset) {
          lo = mid;
        } else {
          hi = mid - 1;
        }
      }
      return lo;
    }

    for (final tok in tokens) {
      tok.line = lineOf(tok.start);
      tok.col = tok.start - lineStarts[tok.line];
      tok.endLine = lineOf(math.max(tok.start, tok.end - 1));
    }
    final stack = <int>[];
    for (var i = 0; i < tokens.length; i++) {
      final tok = tokens[i];
      if (tok.isOpen) {
        stack.add(i);
      } else if (tok.isClose) {
        if (stack.isEmpty) throw const _Unsafe('unbalanced bracket');
        final open = stack.removeLast();
        const pairs = {')': '(', ']': '[', '}': '{'};
        if (tokens[open].text != pairs[tok.text]) {
          throw const _Unsafe('mismatched bracket');
        }
        tokens[open].match = i;
        tok.match = open;
      }
    }
    if (stack.isNotEmpty) throw const _Unsafe('unclosed bracket');
    return _Lexed._(source, language, tokens, lineStarts);
  }

  List<(int, int)> _units() {
    final units = <(int, int)>[];
    final stack = <String>[];
    var start = 0;
    for (var i = 0; i < tokens.length; i++) {
      final tok = tokens[i];
      if (tok.isOpen) stack.add(tok.text);
      if (tok.isClose) stack.removeLast();
      final next = i + 1 < tokens.length ? tokens[i + 1] : null;
      if (next == null) {
        units.add((start, i + 1));
      } else if (next.line > tok.endLine && !stack.any(continues)) {
        units.add((start, i + 1));
        start = i + 1;
      }
    }
    return units;
  }

  /// What must survive a reflow unchanged.
  List<String> signature() {
    final out = <String>[];
    // Whole-line comments with the same marker and column join into one
    // paragraph, so rewrapping is invisible here.
    String? lastCommentKey;
    final stack = <String>[];
    for (final (start, end) in units) {
      final first = tokens[start];
      for (var i = start; i < end; i++) {
        final tok = tokens[i];
        final wholeLine = i == start || tokens[i - 1].endLine < tok.line;
        if (i > start && tokens[i - 1].endLine < tok.line) {
          // A newline inside the unit is a statement break when the
          // innermost bracket does not continue lines (R braces).
          if (stack.isNotEmpty && !continues(stack.last)) out.add('NL');
        }
        if (tok.kind == _Kind.comment && wholeLine) {
          final match = RegExp(r'^(#+ )(.*)$').firstMatch(tok.text);
          final key = match == null ? null : 'C${tok.col}:${match.group(1)}';
          if (key != null && key == lastCommentKey) {
            out[out.length - 1] = '${out.last} ${match!.group(2)}';
          } else {
            out.add(key == null ? 'K:${tok.text}' : '$key${match!.group(2)}');
          }
          lastCommentKey = key;
          continue;
        }
        if (i == start) out.add('U${first.col}');
        lastCommentKey = null;
        out.add('${tok.kind.name}:${tok.text}');
        if (tok.isOpen) stack.add(tok.text);
        if (tok.isClose) stack.removeLast();
      }
    }
    return out;
  }
}

// --- Python ---------------------------------------------------------------

final RegExp _pyName = RegExp(
  r'[\p{L}\p{Nl}_][\p{L}\p{N}\p{Mn}\p{Mc}_]*',
  unicode: true,
);
final RegExp _pyNumber = RegExp(
  r'0[xX][0-9a-fA-F_]+|0[oO][0-7_]+|0[bB][01_]+|'
  r'(?:\d[\d_]*(?:\.[\d_]*)?|\.\d[\d_]*)(?:[eE][+-]?\d[\d_]*)?[jJ]?',
);
final RegExp _pyStringStart = RegExp(r'''([rRbBuUfFtT]{0,2})('{3}|"{3}|'|")''');
const List<String> _pyOps = [
  '**=', '//=', '>>=', '<<=', '...', '->', ':=', '**', '//', '<<', '>>', //
  '<=', '>=', '==', '!=', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=',
  '@=', '+', '-', '*', '/', '%', '@', '&', '|', '^', '~', '<', '>', '(',
  ')', '[', ']', '{', '}', ',', ':', ';', '.', '=', '!',
];

List<_Tok> _lexPython(String s) {
  final tokens = <_Tok>[];
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == ' ' || c == '\n') {
      i++;
      continue;
    }
    if (c == '\t') throw const _Unsafe('tab');
    if (c == r'\') throw const _Unsafe('backslash continuation');
    if (c == '#') {
      var end = s.indexOf('\n', i);
      if (end < 0) end = s.length;
      tokens.add(_Tok(_Kind.comment, s.substring(i, end), i, end));
      i = end;
      continue;
    }
    final string = _pyStringStart.matchAsPrefix(s, i);
    if (string != null && _validPyPrefix(string.group(1)!)) {
      final end = _scanPyString(s, i, string.group(1)!, string.group(2)!);
      tokens.add(_Tok(_Kind.string, s.substring(i, end), i, end));
      i = end;
      continue;
    }
    final number = _pyNumber.matchAsPrefix(s, i);
    if (number != null && number.end > i && (c != '.' || number.end > i + 1)) {
      tokens.add(_Tok(_Kind.number, number[0]!, i, number.end));
      i = number.end;
      continue;
    }
    final name = _pyName.matchAsPrefix(s, i);
    if (name != null) {
      tokens.add(_Tok(_Kind.name, name[0]!, i, name.end));
      i = name.end;
      continue;
    }
    final op = _pyOps.firstWhere((op) => s.startsWith(op, i), orElse: () => '');
    if (op.isEmpty) throw _Unsafe('unknown character ${c.codeUnitAt(0)}');
    tokens.add(_Tok(_Kind.op, op, i, i + op.length));
    i += op.length;
  }
  return tokens;
}

bool _validPyPrefix(String prefix) {
  final p = prefix.toLowerCase();
  return const {
    '', 'r', 'u', 'b', 'f', 't', 'br', 'rb', 'fr', 'rf', 'tr', 'rt', //
  }.contains(p);
}

/// The end of the string starting at [start]. Refuses unterminated strings,
/// backslash-newline inside one-line strings, and f-string expressions that
/// reuse the enclosing quote (ambiguous across Python versions).
int _scanPyString(String s, int start, String prefix, String quote) {
  final triple = quote.length == 3;
  final fmt = prefix.toLowerCase().contains(RegExp('[ft]'));
  var j = start + prefix.length + quote.length;
  var depth = 0;
  while (true) {
    if (j >= s.length) throw const _Unsafe('unterminated string');
    final ch = s[j];
    if (ch == '\n' && !triple) throw const _Unsafe('newline in string');
    if (ch == r'\' && depth == 0) {
      if (j + 1 < s.length && s[j + 1] == '\n' && !triple) {
        throw const _Unsafe('string continuation');
      }
      j += 2;
      continue;
    }
    if (fmt) {
      final next = j + 1 < s.length ? s[j + 1] : '';
      if (ch == '{') {
        if (depth == 0 && next == '{') {
          j += 2;
          continue;
        }
        depth++;
        j++;
        continue;
      }
      if (ch == '}') {
        if (depth == 0 && next == '}') {
          j += 2;
          continue;
        }
        if (depth > 0) depth--;
        j++;
        continue;
      }
      if (depth > 0 && (ch == "'" || ch == '"')) {
        if (s.startsWith(quote, j) || ch == quote[0]) {
          throw const _Unsafe('quote reused inside f-string expression');
        }
        // A nested string of the other quote: skip it so its braces do not
        // confuse the expression depth.
        final close = s.indexOf(ch, j + 1);
        final newline = s.indexOf('\n', j + 1);
        if (close < 0 || (newline >= 0 && newline < close)) {
          throw const _Unsafe('ambiguous f-string');
        }
        j = close + 1;
        continue;
      }
    }
    if (depth == 0 && s.startsWith(quote, j)) return j + quote.length;
    j++;
  }
}

// --- R --------------------------------------------------------------------

final RegExp _rName = RegExp(r'[\p{L}.][\p{L}\p{N}._]*', unicode: true);
final RegExp _rNumber = RegExp(
  r'0[xX][0-9a-fA-F]+[Li]?|(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?[Li]?',
);
final RegExp _rRawStart = RegExp(r'''[rR](["'])(-*)([(\[{])''');
const List<String> _rOps = [
  '<<-', '->>', ':::', '|>', '::', '<-', '->', '<=', '>=', '==', '!=', //
  '&&', '||', '+', '-', '*', '/', '^', '<', '>', '!', '&', '|', '=', ',',
  ';', ':', '(', ')', '[', ']', '{', '}', '~', '?', r'$', '@', '_',
];

List<_Tok> _lexR(String s) {
  final tokens = <_Tok>[];
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == ' ' || c == '\n') {
      i++;
      continue;
    }
    if (c == '\t') throw const _Unsafe('tab');
    if (c == '#') {
      var end = s.indexOf('\n', i);
      if (end < 0) end = s.length;
      tokens.add(_Tok(_Kind.comment, s.substring(i, end), i, end));
      i = end;
      continue;
    }
    final raw = _rRawStart.matchAsPrefix(s, i);
    if (raw != null) {
      const closers = {'(': ')', '[': ']', '{': '}'};
      final closer = '${closers[raw.group(3)]}${raw.group(2)}${raw.group(1)}';
      final end = s.indexOf(closer, raw.end);
      if (end < 0) throw const _Unsafe('unterminated raw string');
      final stop = end + closer.length;
      tokens.add(_Tok(_Kind.string, s.substring(i, stop), i, stop));
      i = stop;
      continue;
    }
    if (c == '"' || c == "'") {
      var j = i + 1;
      while (true) {
        if (j >= s.length) throw const _Unsafe('unterminated string');
        if (s[j] == r'\') {
          j += 2;
          continue;
        }
        if (s[j] == c) break;
        j++;
      }
      tokens.add(_Tok(_Kind.string, s.substring(i, j + 1), i, j + 1));
      i = j + 1;
      continue;
    }
    if (c == '`') {
      final end = s.indexOf('`', i + 1);
      final newline = s.indexOf('\n', i + 1);
      if (end < 0 || (newline >= 0 && newline < end)) {
        throw const _Unsafe('unterminated backtick name');
      }
      tokens.add(_Tok(_Kind.name, s.substring(i, end + 1), i, end + 1));
      i = end + 1;
      continue;
    }
    if (c == '%') {
      final end = s.indexOf('%', i + 1);
      final newline = s.indexOf('\n', i + 1);
      if (end < 0 || (newline >= 0 && newline < end)) {
        throw const _Unsafe('unterminated infix operator');
      }
      tokens.add(_Tok(_Kind.op, s.substring(i, end + 1), i, end + 1));
      i = end + 1;
      continue;
    }
    if (c == r'\') {
      // R 4.1 lambda shorthand `\(x)`; anything else is not R.
      if (i + 1 < s.length && s[i + 1] == '(') {
        tokens.add(_Tok(_Kind.op, c, i, i + 1));
        i++;
        continue;
      }
      throw const _Unsafe('backslash');
    }
    final number = _rNumber.matchAsPrefix(s, i);
    if (number != null && number.end > i) {
      tokens.add(_Tok(_Kind.number, number[0]!, i, number.end));
      i = number.end;
      continue;
    }
    final name = _rName.matchAsPrefix(s, i);
    if (name != null) {
      tokens.add(_Tok(_Kind.name, name[0]!, i, name.end));
      i = name.end;
      continue;
    }
    final op = _rOps.firstWhere((op) => s.startsWith(op, i), orElse: () => '');
    if (op.isEmpty) throw _Unsafe('unknown character ${c.codeUnitAt(0)}');
    tokens.add(_Tok(_Kind.op, op, i, i + op.length));
    i += op.length;
  }
  return tokens;
}

// --- Reflow ---------------------------------------------------------------

/// Comment bodies that are instructions to tools, never prose to rewrap.
final RegExp _directive = RegExp(
  r'^\s*(type:|noqa|pylint:|pragma|fmt:|isort:|mypy:|pyright:|ruff:|nosec|'
  r'nolint|styler:|yapf:|pyre|flake8|vim:|-\*-)|coding[:=]|noqa|nolint',
  caseSensitive: false,
);

class _Reflower {
  _Reflower(this.lexed, this.width);

  final _Lexed lexed;
  final int width;

  List<_Tok> get t => lexed.tokens;
  String get src => lexed.source;
  int get unit => lexed.isPython ? 4 : 2;

  String run() {
    final out = StringBuffer();
    var cursor = 0;
    for (final (start, end) in lexed.units) {
      final first = t[start];
      final last = t[end - 1];
      final lineStart = lexed.lineStarts[first.line];
      // Decorators are never split.
      if (lexed.isPython && first.kind == _Kind.op && first.text == '@') {
        continue;
      }
      final original = src.substring(lineStart, last.end);
      if (original.split('\n').every((line) => line.length <= width)) {
        continue;
      }
      final lines = _layout(start, end, first.col, 0, inBrackets: false);
      final formatted = lines.join('\n');
      if (formatted == original) continue;
      out.write(src.substring(cursor, lineStart));
      out.write(formatted);
      cursor = last.end;
    }
    out.write(src.substring(cursor));
    return out.toString();
  }

  /// Renders tokens `[a, b)` with their original spacing. Continuation
  /// lines keep their indentation plus [shift].
  String _render(int a, int b, int shift) {
    if (a >= b) return '';
    final sb = StringBuffer(t[a].text);
    for (var k = a + 1; k < b; k++) {
      final prev = t[k - 1];
      final cur = t[k];
      if (prev.endLine == cur.line) {
        sb.write(src.substring(prev.end, cur.start));
      } else {
        for (var line = prev.endLine + 1; line < cur.line; line++) {
          sb.write('\n');
          sb.write(_lineText(line).trimRight());
        }
        sb.write('\n');
        sb.write(' ' * (cur.col + shift));
      }
      sb.write(cur.text);
    }
    return sb.toString();
  }

  String _lineText(int line) {
    final start = lexed.lineStarts[line];
    final end = line + 1 < lexed.lineStarts.length
        ? lexed.lineStarts[line + 1] - 1
        : src.length;
    return src.substring(start, end);
  }

  List<String> _lines(int a, int b, int indent, int shift) =>
      '${' ' * indent}${_render(a, b, shift)}'.split('\n');

  bool _fits(List<String> lines) => lines.every((l) => l.length <= width);

  /// Top-level items of `[a, b)`: single tokens, or whole matched groups as
  /// `(open, close)`. Brackets matched outside the range are plain tokens.
  List<(int, int)> _items(int a, int b) {
    final items = <(int, int)>[];
    var k = a;
    while (k < b) {
      final tok = t[k];
      if (tok.isOpen && tok.match < b) {
        items.add((k, tok.match));
        k = tok.match + 1;
      } else {
        items.add((k, k));
        k++;
      }
    }
    return items;
  }

  bool _balanced(int a, int b) {
    for (var k = a; k < b; k++) {
      final tok = t[k];
      if ((tok.isOpen || tok.isClose) && (tok.match < a || tok.match >= b)) {
        return false;
      }
    }
    return true;
  }

  List<String> _layout(
    int a,
    int b,
    int indent,
    int shift, {
    required bool inBrackets,
  }) {
    final lines = _lines(a, b, indent, shift);
    if (_fits(lines)) return lines;
    if (b - a == 1 && t[a].kind == _Kind.comment) {
      return _rewrapComment(t[a], indent) ?? lines;
    }
    final items = _items(a, b);

    // Already split across lines at this level: lay out each line.
    final segments = <(int, int)>[];
    var segStart = a;
    for (var i = 1; i < items.length; i++) {
      if (t[items[i - 1].$2].endLine < t[items[i].$1].line) {
        segments.add((segStart, items[i].$1));
        segStart = items[i].$1;
      }
    }
    if (segments.isNotEmpty) {
      if (!inBrackets) return lines;
      segments.add((segStart, b));
      final out = <String>[];
      for (var s = 0; s < segments.length; s++) {
        final (sa, sb) = segments[s];
        if (s > 0) {
          final prevEnd = t[segments[s - 1].$2 - 1].endLine;
          for (var line = prevEnd + 1; line < t[sa].line; line++) {
            out.add(_lineText(line).trimRight());
          }
        }
        final segIndent = t[sa].col + shift;
        out.addAll(
          _balanced(sa, sb)
              ? _layout(sa, sb, segIndent, shift, inBrackets: true)
              : _lines(sa, sb, segIndent, shift),
        );
      }
      return out;
    }

    // A trailing comment (often a directive) stays on its line.
    if (items.any((item) => t[item.$1].kind == _Kind.comment)) return lines;

    if (inBrackets) {
      final commas = [
        for (final item in items)
          if (t[item.$1].kind == _Kind.op && t[item.$1].text == ',') item.$1,
      ];
      // A lone trailing comma is not a split point of its own: the element
      // would be the whole range again.
      if (commas.isNotEmpty &&
          !(commas.length == 1 && commas.single == b - 1)) {
        final out = <String>[];
        var elementStart = a;
        for (final comma in commas) {
          out.addAll(
            _layout(elementStart, comma + 1, indent, shift, inBrackets: true),
          );
          elementStart = comma + 1;
        }
        if (elementStart < b) {
          out.addAll(_layout(elementStart, b, indent, shift, inBrackets: true));
        }
        return out;
      }
    }

    // Split the rightmost bracket pair that leaves a fitting head and tail.
    (int, int)? chosen;
    (int, int)? fallback;
    for (final (open, close) in items.reversed) {
      if (open == close || !_splittable(open, close)) continue;
      final (o, c) = _hug(open, close);
      fallback ??= (o, c);
      if (_fits(_lines(a, o + 1, indent, shift)) &&
          _fits(_lines(c, b, indent, shift))) {
        chosen = (o, c);
        break;
      }
    }
    chosen ??= fallback;
    if (chosen == null) return lines;
    final (o, c) = chosen;
    if (_alreadyBroken(o, c)) {
      return [
        ..._lines(a, o + 1, indent, shift),
        ..._layout(o + 1, c, t[o + 1].col + shift, shift, inBrackets: true),
        ..._lines(c, b, t[c].col + shift, shift),
      ];
    }
    return [
      ..._lines(a, o + 1, indent, shift),
      ..._layout(o + 1, c, indent + unit, shift + unit, inBrackets: true),
      ..._lines(c, b, indent, shift),
    ];
  }

  bool _alreadyBroken(int open, int close) =>
      t[open + 1].line > t[open].endLine &&
      t[close].line > t[close - 1].endLine;

  /// Whether a new line may start right inside this bracket pair.
  bool _splittable(int open, int close) {
    if (!lexed.continues(t[open].text) || close <= open + 1) return false;
    for (var k = open + 1; k < close; k++) {
      // Shifting a line that continues a multi-line string would change it.
      if (t[k].kind == _Kind.string && t[k].multiline) return false;
    }
    // Lines already broken right inside both brackets are kept and laid out
    // one by one.
    if (_alreadyBroken(open, close)) return true;
    // Otherwise the contents must sit on one line at this level (nested
    // groups may span lines); hanging (visual) indents are left alone.
    if (t[open + 1].line != t[open].endLine ||
        t[close].line != t[close - 1].endLine) {
      return false;
    }
    final items = _items(open + 1, close);
    for (var i = 1; i < items.length; i++) {
      if (t[items[i - 1].$2].endLine < t[items[i].$1].line) return false;
    }
    return true;
  }

  /// `f([a, b])` splits as `f([` / `a, b` / `])`.
  (int, int) _hug(int open, int close) {
    if (_alreadyBroken(open, close)) return (open, close);
    final inner = open + 1;
    if (t[inner].isOpen &&
        t[inner].match == close - 1 &&
        _splittable(inner, close - 1) &&
        !_alreadyBroken(inner, close - 1)) {
      return (inner, close - 1);
    }
    return (open, close);
  }

  List<String>? _rewrapComment(_Tok tok, int indent) {
    final match = RegExp(r'^(#+ )(\S.*)$').firstMatch(tok.text);
    if (match == null) return null; // `#!`, `#'`, `#:` and the like.
    final marker = match.group(1)!;
    final body = match.group(2)!;
    if (body.contains('  ') || body.endsWith(' ')) return null;
    if (_directive.hasMatch(body)) return null;
    final available = width - indent - marker.length;
    if (available < 12) return null;
    final words = body.split(' ');
    final n = words.length;
    // Fewest lines, then breaks after punctuation, then even lines.
    final cost = List<(int, int, int)?>.filled(n + 1, null);
    final next = List<int>.filled(n + 1, n);
    cost[n] = (0, 0, 0);
    for (var i = n - 1; i >= 0; i--) {
      var length = -1;
      for (var j = i + 1; j <= n; j++) {
        length += words[j - 1].length + 1;
        if (length > available && j > i + 1) break;
        final rest = cost[j]!;
        final last = j == n;
        final punct = !last && RegExp(r'[,;:.!?)]$').hasMatch(words[j - 1]);
        final slack = last ? 0 : math.pow(math.max(available - length, 0), 2);
        final c = (
          rest.$1 + 1,
          rest.$2 - (punct ? 1 : 0),
          rest.$3 + slack.toInt(),
        );
        final best = cost[i];
        if (best == null ||
            c.$1 < best.$1 ||
            (c.$1 == best.$1 &&
                (c.$2 < best.$2 || (c.$2 == best.$2 && c.$3 < best.$3)))) {
          cost[i] = c;
          next[i] = j;
        }
        if (length > available) break;
      }
    }
    final out = <String>[];
    for (var i = 0; i < n; i = next[i]) {
      out.add('${' ' * indent}$marker${words.sublist(i, next[i]).join(' ')}');
    }
    return out;
  }
}
