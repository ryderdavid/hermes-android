import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';

/// Google Sans Flex as bundled: the variable font from google/fonts
/// `ofl/googlesansflex` at fa826bb2a3e26df8c1bee99351fc0d039aeed7d2
/// (upstream googlefonts/googlesans-flex v5.000).
const _fontPath = 'assets/fonts/GoogleSansFlex-Variable.ttf';
const _licensePath = 'assets/fonts/GoogleSansFlex-OFL.txt';
const _fontSha256 =
    'a9ac770798857d5e8ac593ced42b22e40a7c08cec98319f92b0eccc2783a77ba';

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

/// Loads the bundled face under its real family name and the platform
/// fallback (Roboto), which the test host does not have by default.
Future<void> _loadRealFonts() async {
  await _loadFont(HermesTypography.uiFamily, _fontPath);
  final root = Platform.environment['FLUTTER_ROOT'];
  final roboto = '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf';
  if (root == null || !File(roboto).existsSync()) {
    fail('FLUTTER_ROOT Roboto is needed for the fallback check');
  }
  await _loadFont('Roboto', roboto);
}

TextPainter _layout(String text, TextStyle style) => TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
)..layout();

/// Renders [text] black on white and returns per-pixel darkness, row-major.
Future<({int width, int height, List<int> dark})> _render(
  String text,
  TextStyle style,
) async {
  final painter = _layout(text, style.copyWith(color: const Color(0xFF000000)));
  final width = painter.width.ceil() + 8;
  final height = painter.height.ceil();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
  painter.paint(canvas, const Offset(4, 0));
  final image = await recorder.endRecording().toImage(width, height);
  final bytes = (await image.toByteData())!;
  image.dispose();
  return (
    width: width,
    height: height,
    dark: [
      for (var i = 0; i < bytes.lengthInBytes; i += 4) 255 - bytes.getUint8(i),
    ],
  );
}

int _ink(List<int> dark) => dark.fold(0, (a, b) => a + b);

/// Ink-weighted mean x of the rows in [from, to).
double _centroidX(
  ({int width, int height, List<int> dark}) r,
  int from,
  int to,
) {
  var sum = 0.0;
  var weight = 0;
  for (var y = from; y < to; y++) {
    for (var x = 0; x < r.width; x++) {
      final d = r.dark[y * r.width + x];
      sum += x * d;
      weight += d;
    }
  }
  return sum / weight;
}

void main() {
  group('bundled Google Sans Flex', () {
    test('ships the pinned upstream font offline with its OFL license', () {
      final font = File(_fontPath);
      expect(font.existsSync(), isTrue);
      expect(sha256.convert(font.readAsBytesSync()).toString(), _fontSha256);

      final license = File(_licensePath).readAsStringSync();
      expect(license, contains('Google Sans Flex'));
      expect(license, contains('SIL Open Font License, Version 1.1'));

      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- family: Google Sans Flex'));
      expect(pubspec, contains('- asset: $_fontPath'));
      expect(pubspec, contains('- $_licensePath'));
      // The wordmark face is still declared.
      expect(pubspec, contains('- asset: assets/fonts/Cinzel-Variable.ttf'));
    });
  });

  group('theme typography', () {
    for (final brightness in Brightness.values) {
      test('${brightness.name}: every role is Google Sans Flex at the '
          'expected size, weight, line height and tracking', () {
        final m3 = Typography.material2021(
          platform: defaultTargetPlatform,
        ).englishLike;
        // What Theme.of hands widgets: the theme's colored text merged with
        // the M3 geometry.
        final theme = ThemeData.localize(hermesTheme(brightness), m3);
        final roles = {
          'displayLarge': (theme.textTheme.displayLarge, m3.displayLarge),
          'headlineSmall': (theme.textTheme.headlineSmall, m3.headlineSmall),
          'titleLarge': (theme.textTheme.titleLarge, m3.titleLarge),
          'titleMedium': (theme.textTheme.titleMedium, m3.titleMedium),
          'bodyLarge': (
            theme.textTheme.bodyLarge,
            m3.bodyLarge!.copyWith(
              height: HermesTypography.bodyLargeHeight,
              letterSpacing: HermesTypography.bodyLargeLetterSpacing,
            ),
          ),
          'bodyMedium': (
            theme.textTheme.bodyMedium,
            m3.bodyMedium!.copyWith(
              height: HermesTypography.bodyMediumHeight,
              letterSpacing: HermesTypography.bodyMediumLetterSpacing,
            ),
          ),
          'bodySmall': (
            theme.textTheme.bodySmall,
            m3.bodySmall!.copyWith(
              height: HermesTypography.bodySmallHeight,
              letterSpacing: HermesTypography.bodySmallLetterSpacing,
            ),
          ),
          'labelLarge': (theme.textTheme.labelLarge, m3.labelLarge),
          'labelMedium': (theme.textTheme.labelMedium, m3.labelMedium),
          'labelSmall': (theme.textTheme.labelSmall, m3.labelSmall),
          'primary.titleLarge': (
            theme.primaryTextTheme.titleLarge,
            m3.titleLarge,
          ),
        };
        for (final MapEntry(key: name, value: (style, scale))
            in roles.entries) {
          expect(style!.fontFamily, HermesTypography.uiFamily, reason: name);
          expect(style.fontFamilyFallback, ['Roboto'], reason: name);
          expect(style.fontSize, scale!.fontSize, reason: name);
          expect(style.height, scale.height, reason: name);
          expect(style.fontWeight, scale.fontWeight, reason: name);
          expect(style.letterSpacing, scale.letterSpacing, reason: name);
          // An explicit variation list would replace Flutter's FontWeight ->
          // wght mapping and flatten every bold to regular.
          expect(style.fontVariations, isNull, reason: name);
        }
      });
    }

    test(
      'the token ramp uses the UI face; mono and wordmark are unchanged',
      () {
        final ramp = HermesTypography.ramp(Brightness.dark);
        final m3 = Typography.material2021(
          platform: defaultTargetPlatform,
        ).englishLike;
        for (final style in [
          ramp.display,
          ramp.title,
          ramp.section,
          ramp.body,
          ramp.label,
        ]) {
          expect(style.fontFamily, HermesTypography.uiFamily);
          expect(style.fontVariations, isNull);
        }
        expect(ramp.body.fontSize, m3.bodyMedium!.fontSize);
        expect(ramp.body.height, HermesTypography.bodyMediumHeight);
        expect(
          ramp.body.letterSpacing,
          HermesTypography.bodyMediumLetterSpacing,
        );
        expect(ramp.mono.fontFamily, 'monospace');
        expect(ramp.mono.fontFamilyFallback, ['monospace']);
        expect(ramp.mono.fontSize, 13);
        expect(ramp.mono.height, 1.4);
        expect(ramp.mono.letterSpacing, 0.25);
        expect(HermesTypography.wordmarkFamily, 'Cinzel');
      },
    );
  });

  testWidgets('native widgets inherit the UI face; explicit mono and '
      'Cinzel styles keep their own family', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: hermesTheme(Brightness.light),
        home: Scaffold(
          appBar: AppBar(title: const Text('Bar title')),
          body: Column(
            children: [
              const Text('Plain body'),
              const Text('Sized body', style: TextStyle(fontSize: 13)),
              const ListTile(title: Text('Tile title')),
              FilledButton(onPressed: () {}, child: const Text('Button')),
              const Text(
                'code',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: ['monospace'],
                ),
              ),
              const Text(
                'HERMES',
                style: TextStyle(fontFamily: HermesTypography.wordmarkFamily),
              ),
            ],
          ),
        ),
      ),
    );

    TextStyle styleOf(String text) =>
        tester.renderObject<RenderParagraph>(find.text(text)).text.style!;

    for (final text in [
      'Bar title',
      'Plain body',
      'Sized body',
      'Tile title',
      'Button',
    ]) {
      expect(styleOf(text).fontFamily, HermesTypography.uiFamily, reason: text);
    }
    // A widget's own size wins; the theme line height still applies.
    expect(styleOf('Sized body').fontSize, 13);
    expect(styleOf('Sized body').height, HermesTypography.bodyMediumHeight);
    expect(styleOf('code').fontFamily, 'monospace');
    expect(styleOf('HERMES').fontFamily, 'Cinzel');
  });

  testWidgets('weights follow the wght axis, italic slants, and uncovered '
      'scripts fall back to Roboto', (tester) async {
    await tester.runAsync(_loadRealFonts);
    final body = hermesTheme(
      Brightness.light,
    ).textTheme.bodyMedium!.copyWith(fontSize: 24);
    const sample = 'Hermes hamburgefonstiv 0123';

    await tester.runAsync(() async {
      // Regular -> emphasized -> bold get wider and darker: Flutter drives
      // the variable font's wght axis from FontWeight.
      final regular = body.copyWith(fontWeight: FontWeight.w400);
      final emphasized = HermesTypography.emphasized(regular);
      final bold = body.copyWith(fontWeight: FontWeight.w700);
      expect(emphasized.fontWeight, FontWeight.w600);
      final widths = [
        for (final s in [regular, emphasized, bold]) _layout(sample, s).width,
      ];
      final inks = [
        for (final s in [regular, emphasized, bold])
          _ink((await _render(sample, s)).dark),
      ];
      expect(widths[0], lessThan(widths[1]));
      expect(widths[1], lessThan(widths[2]));
      expect(inks[0], lessThan(inks[1]));
      expect(inks[1], lessThan(inks[2]));
      // The real face is in use, not the test font's 1em squares.
      expect(widths[0], lessThan(sample.length * 24 * 0.75));

      // Italic: same advances and similar ink, but the top of the line sits
      // further right than the bottom (synthetic oblique).
      final upright = await _render(sample, regular);
      final italic = await _render(
        sample,
        regular.copyWith(fontStyle: FontStyle.italic),
      );
      double slant(({int width, int height, List<int> dark}) r) =>
          _centroidX(r, 0, r.height ~/ 2) -
          _centroidX(r, r.height ~/ 2, r.height);
      expect(slant(italic) - slant(upright), greaterThan(1.0));
      expect(
        _ink(italic.dark) / _ink(upright.dark),
        allOf(greaterThan(0.95), lessThan(1.05)),
      );

      // Cyrillic and Greek are not in Google Sans Flex: they render from
      // the Roboto fallback, glyph for glyph, rather than as tofu.
      final roboto = TextStyle(
        fontFamily: 'Roboto',
        fontSize: 24,
        letterSpacing: body.letterSpacing,
      );
      for (final text in ['Привет', 'Ελληνικά']) {
        expect(
          _layout(text, body).width,
          closeTo(_layout(text, roboto).width, 0.01),
          reason: text,
        );
      }
    });
  });
}
