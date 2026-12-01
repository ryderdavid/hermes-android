import 'package:flutter/foundation.dart';

/// The languages an approval card can show in a formatted view.
enum ApprovalScriptLanguage { python, r }

/// A script found inside an approval command, split so that
/// `prefix + body + suffix` is exactly the received command.
///
/// [prefix] and [suffix] are the shell wrapper and are always shown
/// verbatim; only [body] may be reflowed.
@immutable
class ApprovalScript {
  const ApprovalScript({
    required this.language,
    required this.prefix,
    required this.body,
    required this.suffix,
  });

  final ApprovalScriptLanguage language;
  final String prefix;
  final String body;
  final String suffix;

  @override
  String toString() =>
      'ApprovalScript(${language.name}, prefix: ${prefix.length}, '
      'body: ${body.length}, suffix: ${suffix.length})';
}

/// Finds a Python or R script in [command] without running anything.
///
/// Only unambiguous forms are recognised:
/// - the whole command is the script, when [languageHint] (a tool name or the
///   gateway's language hint) names Python or R;
/// - a quoted heredoc (`<<'EOF'` or `<<"EOF"`) fed to `python`, `python3`,
///   `Rscript` or `R`, directly or through `cat <<'EOF' | python3`;
/// - a single-quoted `-c` (Python) or `-e` (R) argument, which the shell
///   cannot expand.
///
/// Anything else (unquoted heredocs, double-quoted or concatenated
/// arguments, several heredocs, unknown interpreters) returns null so the
/// card offers only the original text.
ApprovalScript? detectApprovalScript(String command, {String? languageHint}) {
  if (command.isEmpty || command.contains('\r')) return null;
  return _heredoc(command) ??
      _inlineArgument(command) ??
      _wholeCommand(command, languageHint);
}

/// The language a tool name or gateway hint names, if it is one we format.
ApprovalScriptLanguage? approvalLanguageForHint(String? hint) {
  switch (hint?.trim().toLowerCase()) {
    case 'python' || 'python3' || 'py':
      return ApprovalScriptLanguage.python;
    case 'r' || 'rscript':
      return ApprovalScriptLanguage.r;
  }
  return null;
}

ApprovalScript? _wholeCommand(String command, String? hint) {
  final language = approvalLanguageForHint(hint);
  if (language == null) return null;
  return ApprovalScript(
    language: language,
    prefix: '',
    body: command,
    suffix: '',
  );
}

// A simple command may follow `&&` or `;` on the same line; the lead text
// before it must hold no quoting, substitution, redirection or escapes so
// the interpreter is certainly the command word.
const String _lead = r'''(?:[^'"`$()<>|\\\n]*?(?:&&|;)[ \t]*)?''';
const String _interp = r'(python3?(?:\.\d+)?|Rscript|R)';
const String _flags = r'((?:[ \t]+-[A-Za-z0-9_.=-]*)*)';

final RegExp _heredocDirect = RegExp(
  '^[ \\t]*$_lead$_interp$_flags'
  r'''[ \t]+<<[ \t]*(['"])([A-Za-z_][A-Za-z0-9_]*)\3[ \t]*$''',
);

final RegExp _heredocCat = RegExp(
  '^[ \\t]*${_lead}cat'
  r'''[ \t]+<<[ \t]*(['"])([A-Za-z_][A-Za-z0-9_]*)\1[ \t]*\|[ \t]*'''
  '$_interp$_flags'
  r'[ \t]*$',
);

final RegExp _inline = RegExp(
  '^(\\s*$_lead$_interp$_flags'
  r"[ \t]+(-c|-e)[ \t]+')([^']*)('[ \t\n]*)$",
);

ApprovalScriptLanguage? _language(String interpreter) =>
    interpreter.startsWith('python')
    ? ApprovalScriptLanguage.python
    : ApprovalScriptLanguage.r;

/// Flags that never take the next word as their argument, so the heredoc or
/// the single `-c`/`-e` stays the script.
bool _safeFlags(ApprovalScriptLanguage language, String flags) {
  for (final flag in flags.trim().split(RegExp(r'[ \t]+'))) {
    if (flag.isEmpty || flag == '-') continue;
    final ok = switch (language) {
      ApprovalScriptLanguage.python => RegExp(
        r'^-[uBEIsSOqbP]+$',
      ).hasMatch(flag),
      ApprovalScriptLanguage.r => const {
        '--vanilla',
        '--no-save',
        '--no-restore',
        '--no-environ',
        '--no-site-file',
        '--no-init-file',
        '--quiet',
        '--silent',
        '--slave',
        '--no-echo',
        '-q',
        '-s',
      }.contains(flag),
    };
    if (!ok) return false;
  }
  return true;
}

ApprovalScript? _heredoc(String command) {
  final lines = <({int start, int end, String text})>[];
  var start = 0;
  while (start <= command.length) {
    final newline = command.indexOf('\n', start);
    final end = newline < 0 ? command.length : newline;
    lines.add((start: start, end: end, text: command.substring(start, end)));
    if (newline < 0) break;
    start = newline + 1;
  }

  final opener = lines.indexWhere((line) => line.text.contains('<<'));
  if (opener < 0) return null;
  // The opener must be a command of its own, not the tail of a continued
  // line where the interpreter could be an argument.
  if (opener > 0 && lines[opener - 1].text.endsWith(r'\')) return null;
  if (lines[opener].text.indexOf('<<') !=
      lines[opener].text.lastIndexOf('<<')) {
    return null;
  }

  final text = lines[opener].text;
  String interpreter;
  String flags;
  String delimiter;
  final direct = _heredocDirect.firstMatch(text);
  final cat = direct == null ? _heredocCat.firstMatch(text) : null;
  if (direct != null) {
    interpreter = direct.group(1)!;
    flags = direct.group(2)!;
    delimiter = direct.group(4)!;
  } else if (cat != null) {
    delimiter = cat.group(2)!;
    interpreter = cat.group(3)!;
    flags = cat.group(4)!;
  } else {
    return null;
  }
  final language = _language(interpreter)!;
  if (!_safeFlags(language, flags)) return null;

  final terminator = lines.indexWhere(
    (line) => line.text == delimiter,
    opener + 1,
  );
  if (terminator < 0) return null;
  final bodyStart = lines[opener].end + 1;
  final bodyEnd = lines[terminator].start;
  final suffix = command.substring(bodyEnd);
  // A second heredoc after the script makes the command mixed.
  if (suffix.contains('<<')) return null;
  final body = command.substring(bodyStart, bodyEnd);
  if (body.trim().isEmpty) return null;
  return ApprovalScript(
    language: language,
    prefix: command.substring(0, bodyStart),
    body: body,
    suffix: suffix,
  );
}

ApprovalScript? _inlineArgument(String command) {
  final match = _inline.firstMatch(command);
  if (match == null) return null;
  final language = _language(match.group(2)!)!;
  final option = match.group(4)!;
  if (language == ApprovalScriptLanguage.python && option != '-c') return null;
  if (language == ApprovalScriptLanguage.r && option != '-e') return null;
  if (!_safeFlags(language, match.group(3)!)) return null;
  final body = match.group(5)!;
  if (body.trim().isEmpty) return null;
  return ApprovalScript(
    language: language,
    prefix: match.group(1)!,
    body: body,
    suffix: match.group(6)!,
  );
}
