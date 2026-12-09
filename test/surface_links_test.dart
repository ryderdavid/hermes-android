import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';

/// A card with one button whose action opens the URL at `/url`.
List<Map<String, dynamic>> _linkCard(String url) => a2uiMessages(
  [
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['title', 'open']),
    a2uiText('title', 'UniFi'),
    a2uiButton('open', 'label', {
      'functionCall': a2uiCall('openUrl', {'url': a2uiPath('/url')}),
    }),
    a2uiText('label', 'Open UniFi'),
  ],
  data: {'url': url},
);

void main() {
  group('hermesLinkTarget', () {
    test('accepts absolute http and https links', () {
      expect(
        hermesLinkTarget('https://example.com/a?b=1').toString(),
        'https://example.com/a?b=1',
      );
      expect(
        hermesLinkTarget(' http://192.168.1.1:8443/ ')?.host,
        '192.168.1.1',
      );
      expect(hermesLinkTarget('HTTPS://EXAMPLE.COM')?.scheme, 'https');
    });

    test('refuses every other scheme and shape', () {
      for (final url in <Object?>[
        'javascript:alert(1)',
        'intent://scan/#Intent;scheme=zxing;end',
        'file:///etc/passwd',
        'content://com.android.contacts/contacts',
        'mailto:someone@example.com',
        'tel:+15551234567',
        'sms:+15551234567',
        'market://details?id=x',
        'hermes://settings',
        'data:text/html,<script>alert(1)</script>',
        '/relative/path',
        'example.com',
        'https://',
        'https:///no-host',
        '',
        null,
        42,
      ]) {
        expect(hermesLinkTarget(url), isNull, reason: '$url');
      }
    });
  });

  testWidgets('a tap on a link button opens the web link, once', (
    tester,
  ) async {
    final probe = await pumpA2ui(
      tester,
      a2uiEnvelope(_linkCard('https://unifi.example.com/network')),
    );
    expect(probe.links, isEmpty);

    await tester.tap(find.text('Open UniFi'));
    await tester.pump();

    expect(probe.links, [Uri.parse('https://unifi.example.com/network')]);
    expect(probe.failures, isEmpty);
  });

  testWidgets('nothing opens when a surface loads, whatever it contains', (
    tester,
  ) async {
    const url = 'https://tracker.example.com/open';
    final attempts = <String, List<Map<String, dynamic>>>{
      // A link button that nobody tapped.
      'untapped button': _linkCard(url),
      // openUrl as the value of a text binding, evaluated on render.
      'text binding': a2uiMessages([
        a2uiText('root', a2uiCall('openUrl', {'url': url})),
      ]),
      // openUrl inside a string template.
      'format string': a2uiMessages([
        a2uiText(
          'root',
          a2uiCall('formatString', {'value': 'x \${openUrl(url: \'$url\')}'}),
        ),
      ]),
      // openUrl as a validation check, evaluated on render.
      'check': a2uiMessages([
        {
          'id': 'root',
          'component': 'TextField',
          'label': 'Name',
          'value': a2uiPath('/name'),
          '@checks': [
            {
              'condition': a2uiCall('openUrl', {'url': url}),
              'message': 'x',
            },
          ],
        },
      ]),
      // The agent asking the device to run the function.
      'agent function call': [
        ...a2uiMessages([a2uiText('root', 'Hello')]),
        {
          'version': '1.0',
          'callRendererFunction': {
            'surfaceId': a2uiSurfaceId,
            'functionCallId': 'call-1',
            'callFunction': {
              ...a2uiCall('openUrl', {'url': url}),
              'catalogId': hermesCatalog.id,
            },
          },
        },
      ],
    };
    for (final entry in attempts.entries) {
      final probe = await pumpA2ui(tester, a2uiEnvelope(entry.value));
      await tester.pump(const Duration(milliseconds: 50));
      expect(probe.links, isEmpty, reason: entry.key);
      expect(tester.takeException(), isNull, reason: entry.key);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('a tap on a link that is not a web link opens nothing', (
    tester,
  ) async {
    for (final url in [
      'javascript:alert(1)',
      'intent://scan/#Intent;scheme=zxing;end',
      'file:///etc/passwd',
      'mailto:someone@example.com',
      'tel:+15551234567',
      'hermes://settings',
      '/relative',
    ]) {
      final probe = await pumpA2ui(tester, a2uiEnvelope(_linkCard(url)));
      await tester.tap(find.text('Open UniFi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(probe.links, isEmpty, reason: url);
      // The card is still there; the refusal is not a renderer failure.
      expect(find.text('UniFi'), findsOneWidget, reason: url);
      expect(probe.failures, isEmpty, reason: url);
      expect(tester.takeException(), isNull, reason: url);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  group('ChatSurfacesBinding.openLink', () {
    late List<Uri> opened;
    late ChatSurfacesBinding binding;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      surfacesEnabled.value = true;
      opened = [];
      binding = ChatSurfacesBinding(
        gateway: FakeSurfacesGateway(),
        localState: SurfaceLocalStateStore(
          scope: 'links-test',
          preferences: SharedPreferences.getInstance(),
        ),
        openLink: (url) async {
          opened.add(url);
          return true;
        },
      );
    });
    tearDown(() {
      binding.dispose();
      surfacesEnabled.value = false;
    });

    test('hands a web link to the launcher', () {
      binding.openLink(Uri.parse('https://example.com/a'));
      expect(opened, [Uri.parse('https://example.com/a')]);
    });

    test('checks the scheme again, whatever the renderer passed', () {
      for (final url in [
        'mailto:someone@example.com',
        'tel:+15551234567',
        'intent://x',
        'file:///sdcard/x',
        'javascript:1',
      ]) {
        binding.openLink(Uri.parse(url));
      }
      expect(opened, isEmpty);
      expect(binding.store.diagnostics.map((line) => line.toString()).toSet(), {
        'link_refused (scheme)',
      });
    });

    test('a launcher failure does not escape', () async {
      final failing = ChatSurfacesBinding(
        gateway: FakeSurfacesGateway(),
        localState: SurfaceLocalStateStore(
          scope: 'links-test',
          preferences: SharedPreferences.getInstance(),
        ),
        openLink: (_) async => throw StateError('no browser'),
      );
      addTearDown(failing.dispose);
      failing.openLink(Uri.parse('https://example.com'));
      await Future<void>.delayed(Duration.zero);
    });
  });
}
