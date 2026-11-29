import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/utils/html_artifact_preview.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:html/parser.dart' as html_parser;

void main() {
  group('isPreviewableHtmlRef', () {
    test('html and htm are previewable, case-insensitive', () {
      expect(
        isPreviewableHtmlRef(const MediaTagRef(path: '/a/b.html')),
        isTrue,
      );
      expect(isPreviewableHtmlRef(const MediaTagRef(path: '/a/b.htm')), isTrue);
      expect(
        isPreviewableHtmlRef(const MediaTagRef(path: '/a/b.HTML')),
        isTrue,
      );
    });

    test('other extensions are not previewable', () {
      for (final p in ['/a/b.png', '/a/b.svg', '/a/b.pdf', '/a/b.md']) {
        expect(isPreviewableHtmlRef(MediaTagRef(path: p)), isFalse, reason: p);
      }
    });
  });

  group('shouldMountPreview', () {
    test('requires a final message', () {
      expect(shouldMountPreview(isFinal: false, byteLength: 10), isFalse);
    });

    test('requires a known size', () {
      expect(shouldMountPreview(isFinal: true, byteLength: null), isFalse);
    });

    test('size cap is enforced inclusively', () {
      expect(
        shouldMountPreview(isFinal: true, byteLength: kMaxPreviewBytes),
        isTrue,
      );
      expect(
        shouldMountPreview(isFinal: true, byteLength: kMaxPreviewBytes + 1),
        isFalse,
      );
    });
  });

  group('injectArtifactCsp', () {
    test('injects into an existing <head> as its first child', () {
      final out = injectArtifactCsp(
        '<html><head><title>t</title></head><body>x</body></html>',
      );
      expect(
        out.indexOf('http-equiv="Content-Security-Policy"'),
        lessThan(out.indexOf('<title>')),
      );
      expect(out, contains(kArtifactPreviewCsp));
    });

    test('falls back to after <html> when there is no <head>', () {
      final out = injectArtifactCsp('<html><body>x</body></html>');
      expect(
        out.indexOf('<html>'),
        lessThan(out.indexOf('Content-Security-Policy')),
      );
    });

    test('prepends to a fragment document', () {
      final out = injectArtifactCsp('<p>hi</p>');
      expect(
        out.startsWith('<meta http-equiv="Content-Security-Policy"'),
        isTrue,
      );
    });

    test('is idempotent and replaces an existing CSP meta', () {
      const doc =
          '<html><head><meta http-equiv="Content-Security-Policy" content="default-src \'self\'"><title>t</title></head></html>';
      final once = injectArtifactCsp(doc);
      final twice = injectArtifactCsp(once);
      expect(twice, equals(once));
      expect(
        RegExp(
          'http-equiv="Content-Security-Policy"',
          caseSensitive: false,
        ).allMatches(twice).length,
        1,
      );
      expect(twice, isNot(contains("default-src 'self'")));
    });

    test('CSP policy matches the designed sandbox', () {
      expect(kArtifactPreviewCsp, contains("default-src 'none'"));
      expect(
        kArtifactPreviewCsp,
        contains("script-src 'unsafe-inline' https:"),
      );
      expect(kArtifactPreviewCsp, contains("connect-src https:"));
      expect(kArtifactPreviewCsp, contains("form-action 'none'"));
      expect(kArtifactPreviewCsp, contains("object-src 'none'"));
    });
  });

  group('artifact color scheme', () {
    test('maps the active theme brightness to a literal', () {
      expect(
        ArtifactColorScheme.fromBrightness(Brightness.dark),
        ArtifactColorScheme.dark,
      );
      expect(
        ArtifactColorScheme.fromBrightness(Brightness.light),
        ArtifactColorScheme.light,
      );
    });

    const meta = '<meta name="hermes-color-scheme" content="adaptive">';

    /// Stamps [html] the way the preview does, or returns null when the
    /// document did not opt in.
    String? stamp(String html, ArtifactColorScheme scheme) {
      final target = findArtifactColorSchemeTarget(html);
      return target == null
          ? null
          : applyArtifactColorScheme(html, target, scheme);
    }

    /// The parsed tree and rendering mode, minus the host attribute, so a
    /// stamp can be checked to change nothing else structurally.
    (String, String) structure(String html) {
      final parser = html_parser.HtmlParser(
        html.startsWith('\uFEFF') ? html.substring(1) : html,
      );
      final document = parser.parse();
      document.documentElement!.attributes.remove(
        kArtifactColorSchemeAttribute,
      );
      return (document.outerHtml, parser.compatMode);
    }

    String? rootScheme(String html) => html_parser
        .parse(html.startsWith('\uFEFF') ? html.substring(1) : html)
        .documentElement!
        .attributes[kArtifactColorSchemeAttribute];

    test('opts in only with the adaptive meta in the parsed head', () {
      for (final doc in [
        '<head>$meta</head>',
        "<head><META CONTENT='adaptive' NAME='HERMES-color-scheme' /></head>",
        '<meta name=hermes-color-scheme content=adaptive>',
        '<!doctype html><title>t</title>\r\n$meta<p>x',
        '<!-- note --><!doctype html><html><head>$meta</head></html>',
      ]) {
        expect(artifactOptsIntoHostColorScheme(doc), isTrue, reason: doc);
      }
      for (final doc in [
        '<meta name="color-scheme" content="light dark">',
        '<meta name="hermes-color-scheme" content="light">',
        '<meta name="hermes-color-scheme-x" content="adaptive">',
        '<meta name="x-hermes-color-scheme" content="adaptive">',
        '<meta name="x" content="adaptive">',
        '<style>:root[data-hermes-color-scheme="dark"]{}</style>',
        '<p>name="hermes-color-scheme" content="adaptive"</p>',
        // Markup that only looks like the opt-in.
        '<head><!-- $meta --></head>',
        '<head><script>const m = \'$meta\';</script></head>',
        '<head><title>$meta</title></head>',
        '<body><textarea>$meta</textarea></body>',
        '<head><style>/* $meta */</style></head>',
        '<head><noscript>$meta</noscript></head>',
        '<head><template>$meta</template></head>',
        '<div title=\'$meta\'></div>',
        '<head><meta data-name="hermes-color-scheme" content="adaptive">'
            '</head>',
        '<head><meta name="hermes-color-scheme" data-content="adaptive">'
            '</head>',
        '<meta-x name="hermes-color-scheme" content="adaptive"></meta-x>',
        '<svg><meta name="hermes-color-scheme" content="adaptive"></svg>',
        // In the body, not the head.
        '<head></head><body>$meta</body>',
        '<p>x</p>$meta',
      ]) {
        expect(artifactOptsIntoHostColorScheme(doc), isFalse, reason: doc);
      }
    });

    test('stamps the attribute first in the real <html> start tag', () {
      expect(
        stamp(
          '<!doctype html><html lang="en" data-hermes-color-scheme="light">'
          '<head>$meta</head>',
          ArtifactColorScheme.dark,
        ),
        '<!doctype html><html data-hermes-color-scheme="dark" lang="en" '
        'data-hermes-color-scheme="light"><head>$meta</head>',
      );
      expect(
        stamp('<HTML>$meta', ArtifactColorScheme.light),
        '<HTML data-hermes-color-scheme="light">$meta',
      );
    });

    test('skips look-alike root tags before the real root', () {
      for (final (doc, expected) in [
        (
          '<!-- <html lang="x"> --><!doctype html>\n<html lang="en">$meta',
          '<!-- <html lang="x"> --><!doctype html>\n'
              '<html data-hermes-color-scheme="dark" lang="en">$meta',
        ),
        (
          '<!doctype html><!--<html>-->$meta<html-x></html-x><html>',
          '<!doctype html><!--<html>--><html data-hermes-color-scheme="dark">'
              '$meta<html-x></html-x><html>',
        ),
        (
          '<head>$meta<script>"<html>"</script></head>',
          '<html data-hermes-color-scheme="dark"><head>$meta'
              '<script>"<html>"</script></head>',
        ),
      ]) {
        final out = stamp(doc, ArtifactColorScheme.dark);
        expect(out, expected, reason: doc);
        expect(rootScheme(out!), 'dark', reason: doc);
        expect(structure(out), structure(doc), reason: doc);
      }
    });

    test('inserts an implied root after a doctype preceded by a comment', () {
      const doc = '<!-- built by agent -->\n<!DOCTYPE html>$meta<p>hi</p>';
      final out = stamp(doc, ArtifactColorScheme.dark)!;
      expect(
        out,
        '<!-- built by agent -->\n<!DOCTYPE html>'
        '<html data-hermes-color-scheme="dark">$meta<p>hi</p>',
      );
      expect(structure(out), structure(doc));
      expect(structure(out).$2, 'no quirks');
      expect(rootScheme(out), 'dark');

      // CSP still lands inside the stamped root, after the doctype.
      final csp = injectArtifactCsp(out);
      expect(
        csp,
        startsWith(
          '<!-- built by agent -->\n<!DOCTYPE html>'
          '<html data-hermes-color-scheme="dark"><meta http-equiv=',
        ),
      );
      expect(csp, contains(kArtifactPreviewCsp));
    });

    test('implied and explicit roots keep the parsed tree and mode', () {
      for (final doc in [
        '$meta<p>hi</p>',
        '  \n$meta',
        '<!DOCTYPE html><head>$meta</head>',
        '<!doctype html></p>\n<html lang="en">$meta',
        '<!doctype html>$meta<p>x</p><html data-late="1">',
        '<!doctype html><!doctype html><html>$meta',
        '<?xml version="1.0"?><html>$meta',
        '<?xml version="1.0"?>$meta',
        '<!x></ x>\n$meta',
        '\uFEFF<!doctype html>$meta',
        '<!doctype html>\r\n<!-- a\r\nb -->\r\n<HTML\r\nlang=en>$meta',
        '<!doctype html>\r\n<!-- a\r\nb -->\r\n$meta',
      ]) {
        for (final scheme in ArtifactColorScheme.values) {
          final out = stamp(doc, scheme);
          expect(out, isNotNull, reason: doc);
          expect(rootScheme(out!), scheme.name, reason: doc);
          expect(structure(out), structure(doc), reason: doc);
        }
      }
      // CRLF and a BOM do not shift the insertion point.
      expect(
        stamp(
          '\uFEFF<!doctype html>\r\n<!-- a\r\nb -->\r\n<HTML\r\nlang=en>$meta',
          ArtifactColorScheme.light,
        ),
        '\uFEFF<!doctype html>\r\n<!-- a\r\nb -->\r\n'
        '<HTML data-hermes-color-scheme="light"\r\nlang=en>$meta',
      );
      expect(
        stamp('\uFEFF$meta', ArtifactColorScheme.light),
        '\uFEFF<html data-hermes-color-scheme="light">$meta',
      );
    });

    test('open comments neither opt in nor misplace the root', () {
      // A comment left open at the end sits after the root: no effect.
      expect(
        stamp('<head>$meta</head><!--', ArtifactColorScheme.dark),
        '<html data-hermes-color-scheme="dark"><head>$meta</head><!--',
      );
      // One left open before the root swallows the meta with it.
      expect(findArtifactColorSchemeTarget('<!-- open $meta'), isNull);
    });

    test('the live update script carries only the enum literal', () {
      expect(
        artifactColorSchemeScript(ArtifactColorScheme.dark),
        "document.documentElement&&document.documentElement.setAttribute("
        "'data-hermes-color-scheme','dark');",
      );
      expect(
        artifactColorSchemeScript(ArtifactColorScheme.light),
        endsWith("'data-hermes-color-scheme','light');"),
      );
    });
  });

  group('decodeArtifactHtml', () {
    test('decodes utf-8 and tolerates malformed bytes', () {
      expect(
        decodeArtifactHtml(Uint8List.fromList(utf8.encode('<p>é</p>'))),
        '<p>é</p>',
      );
      expect(
        decodeArtifactHtml(Uint8List.fromList([0x3c, 0xff, 0x3e])),
        isNotEmpty,
      );
    });
  });
}
