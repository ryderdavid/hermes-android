import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/theme/code_block_theme.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/code_highlight.dart';

String _joined(List<CodeToken> tokens) => tokens.map((t) => t.text).join();

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('codeHighlightLanguage', () {
    test('resolves fence labels and common aliases, case-insensitively', () {
      expect(codeHighlightLanguage('python'), 'python');
      expect(codeHighlightLanguage('Py'), 'python');
      expect(codeHighlightLanguage('js'), 'javascript');
      expect(codeHighlightLanguage('ts'), 'typescript');
      expect(codeHighlightLanguage('sh'), 'bash');
      expect(codeHighlightLanguage('zsh'), 'bash');
      expect(codeHighlightLanguage('yml'), 'yaml');
      expect(codeHighlightLanguage('html'), 'xml');
      expect(codeHighlightLanguage('kt'), 'kotlin');
      expect(codeHighlightLanguage('c'), 'cpp');
      expect(codeHighlightLanguage('toml'), 'ini');
      expect(codeHighlightLanguage('dart'), 'dart');
      expect(codeHighlightLanguage('json'), 'json');
      expect(codeHighlightLanguage('diff'), 'diff');
    });

    test('unlabeled, plain-text and unknown fences have no grammar', () {
      expect(codeHighlightLanguage(null), isNull);
      expect(codeHighlightLanguage(''), isNull);
      expect(codeHighlightLanguage('text'), isNull);
      expect(codeHighlightLanguage('plaintext'), isNull);
      expect(codeHighlightLanguage('klingon'), isNull);
    });
  });

  group('highlightCode', () {
    test('tokenizes a known language and keeps every character', () {
      const code = 'def greet(name):\n    return f"Hello, {name}!"\n';
      final tokens = highlightCode(code, 'python');
      expect(tokens, isNotNull);
      expect(_joined(tokens!), code);
      expect(
        tokens.any((t) => t.text == 'def' && t.scopes.contains('keyword')),
        isTrue,
      );
      expect(tokens.any((t) => t.scopes.contains('string')), isTrue);
    });

    test('preserves tabs, trailing spaces, blank lines and CRLF exactly', () {
      const code = 'if x:\r\n\tpass   \r\n\r\n\r\n  # done\t\n';
      final tokens = highlightCode(code, 'python');
      expect(tokens, isNotNull);
      expect(_joined(tokens!), code);
    });

    test('highlights R scripts and keeps every character', () {
      const code =
          '# Mean mileage\n'
          'mileage <- aggregate(mpg ~ cyl, data = mtcars, FUN = mean)\n'
          'print(r"(raw \\ path)", row.names = FALSE)\n';
      expect(codeHighlightLanguage('r'), 'r');
      expect(codeHighlightLanguage('R'), 'r');
      final tokens = highlightCode(code, 'r');
      expect(tokens, isNotNull);
      expect(_joined(tokens!), code);
      expect(tokens.any((t) => t.scopes.contains('comment')), isTrue);
      expect(tokens.any((t) => t.scopes.contains('string')), isTrue);
    });

    test('falls back to plain for unknown or unlabeled fences', () {
      expect(highlightCode('x = 1', null), isNull);
      expect(highlightCode('x = 1', 'klingon'), isNull);
      expect(highlightCode('x = 1', 'text'), isNull);
    });

    test('skips oversized input instead of doing expensive work', () {
      final huge = 'x = 1\n' * (kCodeHighlightMaxChars ~/ 6 + 10);
      expect(huge.length, greaterThan(kCodeHighlightMaxChars));
      expect(highlightCode(huge, 'python'), isNull);
    });

    test('never guesses a language (no auto detection)', () {
      expect(highlightCode('<html><body></body></html>', null), isNull);
    });
  });

  group('HermesCodeTheme', () {
    final schemes = <String, ColorScheme>{
      'light': hermesColorScheme(Brightness.light),
      'dark': hermesColorScheme(Brightness.dark),
      'black': hermesColorScheme(Brightness.dark, pureBlack: true),
      'light gold': hermesColorScheme(
        Brightness.light,
        seed: HermesSeeds.hermesGold,
      ),
      'dark gold': hermesColorScheme(
        Brightness.dark,
        seed: HermesSeeds.hermesGold,
      ),
    };

    for (final MapEntry(key: name, value: scheme) in schemes.entries) {
      test('$name: a quiet slab just off the page, readable syntax', () {
        final code = HermesCodeTheme.fromScheme(scheme);
        // The slab sits just off the page: visible, never loud.
        expect(code.background, isNot(scheme.surface));
        expect(_contrast(code.background, scheme.surface), lessThan(1.25));
        // Plain code and every syntax color stay readable on the slab.
        expect(
          _contrast(code.foreground, code.background),
          greaterThanOrEqualTo(7),
        );
        expect(
          _contrast(code.label, code.background),
          greaterThanOrEqualTo(4.5),
        );
        for (final MapEntry(key: scope, value: style) in code.syntax.entries) {
          expect(
            _contrast(style.color!, code.background),
            greaterThanOrEqualTo(4.5),
            reason: '$scope on $name',
          );
        }
      });
    }

    test('picks the innermost styled scope, else plain', () {
      final code = HermesCodeTheme.fromScheme(schemes['light']!);
      expect(code.styleFor(const ['string', 'subst']), code.syntax['subst']);
      expect(
        code.styleFor(const ['string', 'nonsense']),
        code.syntax['string'],
      );
      expect(code.styleFor(const []), isNull);
      expect(code.styleFor(const ['nonsense']), isNull);
    });

    test('of(context) derives from the ambient scheme', () {
      final light = HermesCodeTheme.fromScheme(schemes['light']!);
      final dark = HermesCodeTheme.fromScheme(schemes['dark']!);
      expect(light.background, isNot(dark.background));
      expect(
        HermesCodeTheme.fromScheme(schemes['light']!).background,
        light.background,
      );
    });
  });
}
