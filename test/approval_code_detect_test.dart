import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/utils/approval_code_detect.dart';

void _expectSplit(ApprovalScript? script, String command) {
  expect(script, isNotNull, reason: command);
  expect('${script!.prefix}${script.body}${script.suffix}', command);
}

void main() {
  group('quoted heredocs', () {
    test('python3 with a single-quoted heredoc keeps the wrapper verbatim', () {
      const command =
          'cd /tmp && python3 - <<\'PY\'\nimport csv\nprint("hi")\nPY\necho done\n';
      final script = detectApprovalScript(command);
      _expectSplit(script, command);
      expect(script!.language, ApprovalScriptLanguage.python);
      expect(script.prefix, "cd /tmp && python3 - <<'PY'\n");
      expect(script.body, 'import csv\nprint("hi")\n');
      expect(script.suffix, 'PY\necho done\n');
    });

    test('Rscript and R with a double-quoted heredoc', () {
      for (final opener in [
        'Rscript - <<"EOF"',
        'R --vanilla --quiet <<"EOF"',
        'R --no-save <<  "EOF"',
      ]) {
        final command = '$opener\nx <- 1\nprint(x)\nEOF';
        final script = detectApprovalScript(command);
        _expectSplit(script, command);
        expect(script!.language, ApprovalScriptLanguage.r, reason: opener);
        expect(script.body, 'x <- 1\nprint(x)\n');
      }
    });

    test('cat heredoc piped to the interpreter', () {
      const command = "cat <<'EOF' | python3 -u\nprint(1)\nEOF\n";
      final script = detectApprovalScript(command);
      _expectSplit(script, command);
      expect(script!.language, ApprovalScriptLanguage.python);
      expect(script.body, 'print(1)\n');
    });

    test('unquoted heredocs are refused (the shell expands them)', () {
      expect(
        detectApprovalScript('python3 - <<EOF\nprint("\$HOME")\nEOF\n'),
        isNull,
      );
      expect(detectApprovalScript('Rscript - <<EOF\nx <- 1\nEOF'), isNull);
    });

    test('mixed, unknown or ambiguous commands are refused', () {
      for (final command in [
        // Two heredocs: mixed.
        "python3 - <<'A'\nprint(1)\nA\nRscript - <<'B'\nx <- 1\nB\n",
        // Unknown interpreter.
        "node - <<'EOF'\nconsole.log(1)\nEOF\n",
        "ruby <<'EOF'\nputs 1\nEOF\n",
        // Interpreter as an argument, not the command.
        "echo python3 <<'EOF'\nprint(1)\nEOF\n",
        "sudo python3 <<'EOF'\nprint(1)\nEOF\n",
        // Continued line: the interpreter could be an argument.
        "echo \\\npython3 <<'EOF'\nprint(1)\nEOF\n",
        // Flags that take an argument.
        "python3 -m <<'EOF'\nprint(1)\nEOF\n",
        "R -f <<'EOF'\nx <- 1\nEOF\n",
        // Tab-stripping heredoc and unterminated heredoc.
        "python3 <<-'EOF'\nprint(1)\nEOF\n",
        "python3 <<'EOF'\nprint(1)\n",
        // Substitution in the lead.
        "x=\$(python3 <<'EOF'\nprint(1)\nEOF\n)",
        // Output redirection after the heredoc.
        "python3 - <<'EOF' > out.txt\nprint(1)\nEOF\n",
        // CRLF.
        "python3 - <<'EOF'\r\nprint(1)\r\nEOF\r\n",
      ]) {
        expect(detectApprovalScript(command), isNull, reason: command);
      }
    });
  });

  group('single-quoted -c / -e', () {
    test('python -c and Rscript -e with single quotes', () {
      const py = "python3 -c 'import sys; print(sys.version)'\n";
      final pyScript = detectApprovalScript(py);
      _expectSplit(pyScript, py);
      expect(pyScript!.language, ApprovalScriptLanguage.python);
      expect(pyScript.body, 'import sys; print(sys.version)');
      expect(pyScript.prefix, "python3 -c '");
      expect(pyScript.suffix, "'\n");

      const r = "Rscript -e 'print(summary(mtcars))'";
      final rScript = detectApprovalScript(r);
      _expectSplit(rScript, r);
      expect(rScript!.language, ApprovalScriptLanguage.r);
    });

    test('expansion, concatenation or wrong option are refused', () {
      for (final command in [
        'python3 -c "print(\'\$HOME\')"',
        "python3 -c 'print(1)'\"\$x\"",
        "python3 -c 'a' 'b'",
        "Rscript -e 'x <- 1' -e 'print(x)'",
        "python3 -e 'print(1)'",
        "Rscript -c 'print(1)'",
        "node -e 'console.log(1)'",
        "python3 -c 'print(1)' | tee log",
      ]) {
        expect(detectApprovalScript(command), isNull, reason: command);
      }
    });
  });

  group('whole-command scripts', () {
    test('a language hint makes the whole command the script', () {
      const command = '  import os\nprint(os.getcwd())\n';
      final script = detectApprovalScript(command, languageHint: 'python');
      _expectSplit(script, command);
      expect(script!.prefix, isEmpty);
      expect(script.body, command);
      expect(
        detectApprovalScript('x <- 1', languageHint: 'R')!.language,
        ApprovalScriptLanguage.r,
      );
    });

    test('no hint or an unknown hint leaves a plain command alone', () {
      expect(detectApprovalScript('print(1)'), isNull);
      expect(detectApprovalScript('ls -la', languageHint: 'terminal'), isNull);
      expect(detectApprovalScript('', languageHint: 'python'), isNull);
    });
  });
}
