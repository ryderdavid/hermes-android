import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/utils/approval_code_detect.dart';
import 'package:hermes_android/core/utils/approval_code_reflow.dart';

import 'support/approval_code_corpus.dart';

const _py = ApprovalScriptLanguage.python;
const _r = ApprovalScriptLanguage.r;

String? _reflow(String source, ApprovalScriptLanguage language, [int w = 40]) =>
    reflowApprovalScript(source, language, width: w);

/// Every line of [formatted] that is not in [original] must come from a
/// split, and every string literal of the original survives whole.
void _expectStringsWhole(String original, String formatted, RegExp strings) {
  for (final match in strings.allMatches(original)) {
    expect(formatted, contains(match[0]), reason: 'split string ${match[0]}');
  }
}

void main() {
  group('approved mock corpus', () {
    test('Python mock reproduces the approved formatted lines', () {
      expect(_reflow(pythonMockOriginal, _py), pythonMockFormatted);
    });

    test('R mock reproduces the approved formatted lines', () {
      expect(_reflow(rMockOriginal, _r), rMockFormatted);
    });

    test('the formatted mocks verify against their originals', () {
      expect(
        verifyApprovalReflow(pythonMockOriginal, pythonMockFormatted, _py),
        isTrue,
      );
      expect(verifyApprovalReflow(rMockOriginal, rMockFormatted, _r), isTrue);
    });

    test('a wide screen leaves fitting scripts untouched', () {
      expect(_reflow(pythonMockOriginal, _py, 100), pythonMockOriginal);
      expect(_reflow(rMockOriginal, _r, 100), rMockOriginal);
    });

    test('every width from 20 to 100 terminates and verifies', () {
      // Includes R's trailing `, ]` index, which once recursed forever.
      for (var w = 20; w <= 100; w++) {
        expect(_reflow(pythonMockOriginal, _py, w), isNotNull, reason: '$w');
        expect(_reflow(rMockOriginal, _r, w), isNotNull, reason: '$w');
      }
    });

    test('reflow is stable: formatting the result changes nothing', () {
      expect(_reflow(pythonMockFormatted, _py), pythonMockFormatted);
      expect(_reflow(rMockFormatted, _r), rMockFormatted);
    });
  });

  group('Python strings are never split', () {
    const source =
        'result = combine(r"C:\\raw, path", f"{name}, {count:>4}", '
        'b"bytes, here", """triple, quoted""", \'single, quoted\')\n';

    test('raw, f-, bytes, triple and single-quoted strings stay whole', () {
      final formatted = _reflow(source, _py);
      expect(formatted, isNotNull);
      expect(formatted, isNot(source));
      _expectStringsWhole(
        source,
        formatted!,
        RegExp(r'''[rbf]?("""[^"]*"""|"[^"]*"|'[^']*')'''),
      );
      expect(formatted.split('\n').first, 'result = combine(');
    });

    test('a multi-line triple-quoted string blocks shifting around it', () {
      const text =
          'value = wrap(alpha, """line one\n'
          'line two, still the same string""", beta, gamma, delta)\n';
      expect(_reflow(text, _py), text);
    });

    test('an f-string reusing its quote inside braces is refused', () {
      const text =
          'print(f"{data["key, other"]}", aaaaaaaaaa, bbbbbbbbbbbbbbbb)\n';
      expect(_reflow(text, _py), isNull);
    });

    test('nested other-quote f-string expressions are fine', () {
      const text =
          "print(f\"{data['key']}, {count}\", aaaaaaaaaa, bbbbbbbbbbbbbb)\n";
      final formatted = _reflow(text, _py);
      expect(formatted, isNotNull);
      expect(formatted, contains("f\"{data['key']}, {count}\""));
    });
  });

  group('R strings are never split', () {
    test('raw strings and escaped quotes stay whole', () {
      const source =
          'files <- c(r"(C:\\raw, dir)", r"---[a ]] b, c]---", '
          '"esc \\" quote, x", \'single, q\')\n';
      final formatted = _reflow(source, _r);
      expect(formatted, isNotNull);
      expect(formatted, isNot(source));
      for (final literal in [
        r'r"(C:\raw, dir)"',
        'r"---[a ]] b, c]---"',
        r'"esc \" quote, x"',
        "'single, q'",
      ]) {
        expect(formatted, contains(literal));
      }
    });
  });

  group('comments and directives', () {
    test('Python directives are kept verbatim', () {
      for (final line in [
        '#!/usr/bin/env python3 -- a shebang that is quite a long line',
        '# -*- coding: utf-8 -*- with an extra long trailing explanation',
        '# type: ignore[attr-defined] because the stub is wrong somewhere',
        '# noqa: E501 this line is long on purpose and must stay as it is',
        '# pylint: disable=too-many-arguments,too-many-locals,no-member',
      ]) {
        final source = '$line\nx = 1\n';
        expect(_reflow(source, _py), source, reason: line);
      }
    });

    test('a trailing directive comment stays on its line', () {
      const source =
          'value = compute(alpha, beta, gamma, delta)  # noqa: E501\n'
          'other = compute(alpha, beta, gamma, delta)  # type: ignore\n';
      expect(_reflow(source, _py), source);
    });

    test('R roxygen and shebang comments are kept', () {
      const source =
          "#' Compute the mean mileage for every cylinder count in the data\n"
          '#!/usr/bin/env Rscript --vanilla and some long trailing words\n'
          'x <- 1\n';
      expect(_reflow(source, _r), source);
    });

    test('prose comments rewrap with the same marker and indent', () {
      const source =
          'def f():\n'
          '    # This comment explains a lot of things in a long sentence.\n'
          '    return 1\n';
      final formatted = _reflow(source, _py)!;
      final comments = formatted
          .split('\n')
          .where((l) => l.trimLeft().startsWith('#'))
          .toList();
      expect(comments.length, greaterThan(1));
      for (final line in comments) {
        expect(line, startsWith('    # '));
        expect(line.length, lessThanOrEqualTo(40));
      }
    });

    test('comments with double spaces are not rewrapped', () {
      const source = '# Keep  this  spacing exactly as it is written here ok\n';
      expect(_reflow(source, _py), source);
    });
  });

  group('fallbacks', () {
    test('backslash continuations fall back', () {
      const source =
          'total = first_value + second_value + \\\n    third_value\n';
      expect(_reflow(source, _py), isNull);
    });

    test('tabs fall back', () {
      expect(_reflow('def f():\n\treturn call(a, b)\n', _py), isNull);
      expect(_reflow('f <- function() {\n\tcall(a, b)\n}\n', _r), isNull);
    });

    test('carriage returns fall back', () {
      expect(_reflow('x = 1\r\ny = 2\r\n', _py), isNull);
    });

    test('unknown characters and unbalanced brackets fall back', () {
      expect(_reflow(r'echo $HOME && ls', _py), isNull);
      expect(_reflow('print((1)\n', _py), isNull);
      expect(_reflow('x <- c(1, 2]\n', _r), isNull);
    });

    test('an unbreakable long line stays intact', () {
      const source =
          'message = "a very long string literal that cannot be split at all"\n';
      expect(_reflow(source, _py), source);
      const rSource =
          'message <- "a very long string literal that cannot be split at all"\n';
      expect(_reflow(rSource, _r), rSource);
    });

    test('decorators are never split', () {
      const source =
          '@app.route("/inventory", methods=["GET", "POST"], strict=True)\n'
          'def handler():\n'
          '    return 1\n';
      expect(_reflow(source, _py), source);
    });

    test('hanging indents are left alone', () {
      const source =
          'result = some_function(first_argument,\n'
          '                       second_argument_that_is_long, third)\n';
      expect(_reflow(source, _py), source);
    });

    test('any injected verification failure yields Original only', () {
      String? withChange(String Function(String) change) =>
          reflowApprovalScript(
            pythonMockOriginal,
            _py,
            width: 40,
            debugTransform: change,
          );
      // A changed string, a changed indent, a joined statement, a dropped
      // token: each must be caught.
      expect(
        withChange((s) => s.replaceFirst('"outbox"', '"outbox2"')),
        isNull,
      );
      expect(
        withChange((s) => s.replaceFirst('    return counts', 'return counts')),
        isNull,
      );
      expect(
        withChange((s) => s.replaceFirst('import csv\n', 'import csv; ')),
        isNull,
      );
      expect(withChange((s) => s.replaceFirst('+= 1', '+=')), isNull);
      expect(
        reflowApprovalScript(
          rMockOriginal,
          _r,
          width: 40,
          debugTransform: (s) => s.replaceFirst('{\n', '{ '),
        ),
        isNull,
        reason: 'joining R statements inside braces changes the program',
      );
    });

    test('a newline inside R braces is never introduced', () {
      // Splitting `{ a; b }` would add a statement break: not allowed.
      const source =
          'run <- function() { first_step_value; second_step_value_long }\n';
      expect(_reflow(source, _r), source);
    });

    test('oversized sources are not reflowed', () {
      final huge = 'x = call(a, b)\n' * 2000;
      expect(_reflow(huge, _py), isNull);
    });
  });
}
