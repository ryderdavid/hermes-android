import 'package:flutter/foundation.dart';
import 'package:highlight/highlight_core.dart';
import 'package:highlight/languages/bash.dart';
import 'package:highlight/languages/cpp.dart';
import 'package:highlight/languages/cs.dart';
import 'package:highlight/languages/css.dart';
import 'package:highlight/languages/dart.dart';
import 'package:highlight/languages/diff.dart';
import 'package:highlight/languages/dockerfile.dart';
import 'package:highlight/languages/go.dart';
import 'package:highlight/languages/ini.dart';
import 'package:highlight/languages/java.dart';
import 'package:highlight/languages/javascript.dart';
import 'package:highlight/languages/json.dart';
import 'package:highlight/languages/kotlin.dart';
import 'package:highlight/languages/lua.dart';
import 'package:highlight/languages/makefile.dart';
import 'package:highlight/languages/markdown.dart';
import 'package:highlight/languages/php.dart';
import 'package:highlight/languages/powershell.dart';
import 'package:highlight/languages/python.dart';
import 'package:highlight/languages/r.dart';
import 'package:highlight/languages/ruby.dart';
import 'package:highlight/languages/rust.dart';
import 'package:highlight/languages/scss.dart';
import 'package:highlight/languages/shell.dart';
import 'package:highlight/languages/sql.dart';
import 'package:highlight/languages/swift.dart';
import 'package:highlight/languages/typescript.dart';
import 'package:highlight/languages/xml.dart';
import 'package:highlight/languages/yaml.dart';

/// Code longer than this is shown plain: highlighting is a regex pass over
/// the whole source, and a huge tool dump is read, not admired.
const int kCodeHighlightMaxChars = 16000;

/// One run of source text and the grammar scopes it sits in, outermost
/// first (e.g. `['string', 'subst']` for an f-string placeholder).
@immutable
class CodeToken {
  const CodeToken(this.text, this.scopes);

  final String text;
  final List<String> scopes;

  @override
  String toString() => 'CodeToken(${scopes.join('.')}: $text)';
}

/// The grammars the chat knows, by canonical name. A curated set keeps the
/// app small; anything else renders plain.
final Map<String, Mode> _grammars = {
  'bash': bash,
  'console': shell,
  'cpp': cpp,
  'cs': cs,
  'css': css,
  'dart': dart,
  'diff': diff,
  'dockerfile': dockerfile,
  'go': go,
  'ini': ini,
  'java': java,
  'javascript': javascript,
  'json': json,
  'kotlin': kotlin,
  'lua': lua,
  'makefile': makefile,
  'markdown': markdown,
  'php': php,
  'powershell': powershell,
  'python': python,
  'r': r,
  'ruby': ruby,
  'rust': rust,
  'scss': scss,
  'sql': sql,
  'swift': swift,
  'typescript': typescript,
  'xml': xml,
  'yaml': yaml,
};

/// Fence labels people write that the grammars do not list themselves.
const Map<String, String> _extraAliases = {
  'shell': 'bash',
  'shellscript': 'bash',
  'jsonc': 'json',
  'json5': 'json',
  'tsx': 'typescript',
  'mts': 'typescript',
  'cts': 'typescript',
  'kts': 'kotlin',
  'svg': 'xml',
  'make': 'makefile',
  'ps1': 'powershell',
  'pwsh': 'powershell',
  'c': 'cpp',
  'objc': 'cpp',
  'patch': 'diff',
};

/// Fence labels that mean "no grammar".
const Set<String> _plainLabels = {
  'text',
  'txt',
  'plain',
  'plaintext',
  'none',
  'output',
  'log',
};

final Map<String, String> _aliases = () {
  final aliases = <String, String>{};
  for (final MapEntry(key: name, value: mode) in _grammars.entries) {
    aliases[name] = name;
    for (final alias in mode.aliases ?? const <String>[]) {
      aliases.putIfAbsent(alias.toLowerCase(), () => name);
    }
  }
  aliases.addAll(_extraAliases);
  return aliases;
}();

final Highlight _highlighter = () {
  final highlighter = Highlight();
  _grammars.forEach(highlighter.registerLanguage);
  return highlighter;
}();

/// The grammar name for a fence label, or null when the label is missing,
/// plain text or unknown. Never guesses from the code itself.
String? codeHighlightLanguage(String? label) {
  final key = label?.trim().toLowerCase();
  if (key == null || key.isEmpty || _plainLabels.contains(key)) return null;
  return _aliases[key];
}

/// How many real parses ran; lets tests prove rebuilds reuse tokens.
@visibleForTesting
int debugCodeHighlightParseCount = 0;

/// Splits [code] into scoped tokens for [language], or returns null to mean
/// "render plain": unknown or unlabeled language, oversized input, or a
/// grammar that fails on this source. The tokens' text joins back to [code]
/// exactly.
List<CodeToken>? highlightCode(String code, String? language) {
  final grammar = codeHighlightLanguage(language);
  if (grammar == null || code.isEmpty) return null;
  if (code.length > kCodeHighlightMaxChars) return null;
  debugCodeHighlightParseCount++;
  final List<Node>? nodes;
  try {
    nodes = _highlighter.parse(code, language: grammar).nodes;
  } catch (_) {
    return null;
  }
  if (nodes == null) return null;

  final tokens = <CodeToken>[];
  void walk(List<Node> nodes, List<String> scopes) {
    for (final node in nodes) {
      final className = node.className;
      final inner = className == null || className.isEmpty
          ? scopes
          : [...scopes, className];
      final value = node.value;
      if (value != null && value.isNotEmpty) {
        final last = tokens.isEmpty ? null : tokens.last;
        if (last != null && listEquals(last.scopes, inner)) {
          tokens[tokens.length - 1] = CodeToken(last.text + value, inner);
        } else {
          tokens.add(CodeToken(value, inner));
        }
      }
      final children = node.children;
      if (children != null) walk(children, inner);
    }
  }

  walk(nodes, const []);
  // A grammar must never drop or invent characters; if it did, plain text
  // is the only safe rendering.
  if (tokens.map((t) => t.text).join() != code) return null;
  return tokens;
}
