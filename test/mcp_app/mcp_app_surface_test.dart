// MCP App surfaces on the phone (openspec mcp-apps-host, tasks 3.1 and
// 3.3): the text result is primary and drawn in full, no WebView in the
// transcript, "Open on the Mac" only while a desktop host is attached, and
// a fresh view in the workspace only for an opted-in server.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/app_notices.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_binding.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_preference.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_relay.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_view_backend.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_wire.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_workspace_view.dart';
import 'package:hermes_android/core/surfaces/surface_renderers.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/trusted_host/trust_tier.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import '../support/fake_mcp_apps.dart';
import '../support/fake_platform_views.dart';
import '../support/l10n_test_utils.dart';

Widget _card(
  ChatMcpAppBinding binding,
  SurfaceEnvelope envelope, {
  VoidCallback? onExpand,
}) => testAppWithL10n(
  Scaffold(
    body: McpAppScope(
      binding: binding,
      child: ListView(
        children: [
          SurfaceCard(
            surfaceId: envelope.surfaceId,
            title: envelope.title,
            fallbackText: envelope.fallbackText,
            status: envelope.status,
            registry: defaultSurfaceRenderers(),
            envelope: envelope,
            onExpand: onExpand ?? () {},
          ),
        ],
      ),
    ),
  ),
);

void main() {
  late FakeMcpAppsGateway gateway;
  late ChatMcpAppBinding binding;

  setUp(() {
    mcpAppServers.value = const {};
    gateway = FakeMcpAppsGateway();
    binding = ChatMcpAppBinding()..gateway = gateway;
  });
  tearDown(() {
    binding.dispose();
    mcpAppServers.value = const {};
    debugDefaultTargetPlatformOverride = null;
  });

  test('mcp_app is a T3 renderer, registered and drawn at version 1', () {
    final registry = defaultSurfaceRenderers();
    expect(registry.tierOf('mcp_app'), TrustTier.t3);
    expect(registry.lookup('mcp_app', '1'), isA<McpAppSurfaceRenderer>());
    expect(registry.lookup('mcp_app', '2'), isNull);
    expect(PlatformMcpAppViewBackend.tier, TrustTier.t3);
  });

  test('the replay record is read from the payload', () {
    final record = McpAppRecord.parse(mcpAppEnvelope().payload)!;
    expect(record.server, 'weather');
    expect(record.tool, 'forecast');
    expect(record.resourceUri, 'ui://weather/forecast.html');
    expect(McpAppRecord.parse({'server': 'x', 'tool': 't'}), isNull);
  });

  group('in the transcript', () {
    testWidgets('a server not opted in shows the full text and no WebView', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final views = FakeAndroidPlatformViews(
        tester,
        viewType: PlatformMcpAppViewBackend.viewType,
      );
      final envelope = mcpAppEnvelope();
      await tester.pumpWidget(_card(binding, envelope));
      await tester.pumpAndSettle();

      expect(find.text(envelope.fallbackText), findsOneWidget);
      expect(find.byKey(McpAppCard.textKey), findsOneWidget);
      // Not opted in: no Expand into a live view.
      expect(find.byKey(const Key('surface-card-expand')), findsNothing);
      // No platform view of any kind (placement rule W1, task 3.1).
      expect(views.created, isEmpty);
      expect(find.byType(AndroidView), findsNothing);
      // No desktop host: no "Open on the Mac".
      expect(find.byKey(McpAppCard.openOnMacKey), findsNothing);
      // Not the "cannot be displayed" note an unknown renderer gets.
      expect(find.byKey(const Key('surface-card-status')), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('an opted-in server offers Expand but still no WebView', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final views = FakeAndroidPlatformViews(
        tester,
        viewType: PlatformMcpAppViewBackend.viewType,
      );
      mcpAppServers.value = const {'weather'};
      var expanded = 0;
      await tester.pumpWidget(
        _card(binding, mcpAppEnvelope(), onExpand: () => expanded++),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('surface-card-expand')), findsOneWidget);
      expect(views.created, isEmpty);
      await tester.tap(find.byKey(const Key('surface-card-expand')));
      expect(expanded, 1);

      // Revoked: Expand goes.
      mcpAppServers.value = const {};
      await tester.pumpWidget(_card(binding, mcpAppEnvelope()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('surface-card-expand')), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets(
      'with the Mac attached, the text comes first, then the action',
      (tester) async {
        gateway.attached = true;
        await binding.refreshDesktop(force: true);
        final envelope = mcpAppEnvelope();
        await tester.pumpWidget(_card(binding, envelope));
        await tester.pumpAndSettle();

        final text = find.text(envelope.fallbackText);
        final action = find.byKey(McpAppCard.openOnMacKey);
        expect(text, findsOneWidget);
        expect(action, findsOneWidget);
        expect(find.text('Open on the Mac'), findsOneWidget);
        expect(
          tester.getBottomLeft(text).dy,
          lessThanOrEqualTo(tester.getTopLeft(action).dy),
        );
        // A secondary text button.
        expect(
          find.ancestor(
            of: find.text('Open on the Mac'),
            matching: find.byType(TextButton),
          ),
          findsOneWidget,
        );

        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(gateway.opened, [envelope.surfaceId]);
        expect(appNotices.toast?.message, 'Sent to the Mac.');
      appNotices.dismiss();
      },
    );

    testWidgets('a Mac that detached in between: short error, text stays', (
      tester,
    ) async {
      gateway
        ..attached = true
        ..openError = FakeMcpAppsGateway.noDesktop();
      await binding.refreshDesktop(force: true);
      final envelope = mcpAppEnvelope();
      await tester.pumpWidget(_card(binding, envelope));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(McpAppCard.openOnMacKey));
      await tester.pumpAndSettle();
      expect(
        appNotices.toast?.message,
        'The Mac is no longer attached. The result stays here.',
      );
      appNotices.dismiss();
      expect(find.text(envelope.fallbackText), findsOneWidget);
      expect(find.byKey(McpAppCard.openOnMacKey), findsNothing);
    });

    testWidgets('a gateway without MCP Apps never offers the Mac', (
      tester,
    ) async {
      gateway = FakeMcpAppsGateway(attached: true)..supported = false;
      binding.gateway = gateway;
      await binding.refreshDesktop(force: true);
      await tester.pumpWidget(_card(binding, mcpAppEnvelope()));
      await tester.pumpAndSettle();
      expect(find.byKey(McpAppCard.openOnMacKey), findsNothing);
      expect(gateway.hostsCalls, 0);
    });
  });

  group('the context sent with a message', () {
    test('lists the views on screen, at most 8, newest kept', () {
      for (var i = 0; i < 10; i++) {
        binding.noteDisplayed('s$i');
      }
      binding.noteHidden('s9');
      expect(binding.contextSurfaceIds(), [
        's1',
        's2',
        's3',
        's4',
        's5',
        's6',
        's7',
        's8',
      ]);
    });
  });

  group('in the workspace', () {
    Future<FakeMcpAppViewBackend?> pumpWorkspace(
      WidgetTester tester, {
      List<FakeMcpAppViewBackend>? made,
      List<Uri>? opened,
      SurfaceEnvelope? envelope,
    }) async {
      final backends = made ?? [];
      final env = envelope ?? mcpAppEnvelope();
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: McpAppScope(
              binding: binding,
              child: McpAppWorkspaceView(
                envelope: env,
                record: McpAppRecord.parse(env.payload)!,
                newBackend: () {
                  final backend = FakeMcpAppViewBackend();
                  backends.add(backend);
                  return backend;
                },
                openLink: (url) async => opened?.add(url),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return backends.lastOrNull;
    }

    testWidgets('an opted-in server gets a fresh view with the gateway CSP', (
      tester,
    ) async {
      mcpAppServers.value = const {'weather'};
      final backend = await pumpWorkspace(tester);
      expect(gateway.resourceCalls, [mcpAppEnvelope().surfaceId]);
      expect(backend, isNotNull);
      expect(backend!.loadedHtml, '<!doctype html><p>view</p>');
      expect(backend.loadedCsp!.connectDomains, [
        'https://api.weather.example',
      ]);
      expect(find.byKey(McpAppWorkspaceView.viewKey), findsOneWidget);
      expect(McpAppWorkspaceView.debugLiveCount, 1);
      expect(binding.displayedSurfaceIds, [mcpAppEnvelope().surfaceId]);

      // A view message goes to the mediator; its reply comes back.
      gateway.decide = (m) => McpViewDecision.parse({
        'decision': 'allowed',
        'reply': {'jsonrpc': '2.0', 'id': 1, 'result': {}},
      });
      backend.emit(
        McpFrameMessage(
          fromView: true,
          text: jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': 'ping'}),
        ),
      );
      await tester.pumpAndSettle();
      expect(gateway.messages.single['method'], 'ping');
      expect(backend.posted, ['{"jsonrpc":"2.0","id":1,"result":{}}']);

      // Closing the workspace destroys the view.
      await tester.pumpWidget(const SizedBox());
      expect(backend.disposed, isTrue);
      expect(McpAppWorkspaceView.debugLiveCount, 0);
      expect(binding.displayedSurfaceIds, isEmpty);
    });

    testWidgets('a server not opted in shows the text, with no view', (
      tester,
    ) async {
      final made = <FakeMcpAppViewBackend>[];
      await pumpWorkspace(tester, made: made);
      expect(made, isEmpty);
      expect(gateway.resourceCalls, isEmpty);
      expect(find.byKey(McpAppWorkspaceView.fallbackKey), findsOneWidget);
      expect(find.text(mcpAppEnvelope().fallbackText), findsOneWidget);
      expect(
        find.text('MCP Apps are off for weather on this phone.'),
        findsOneWidget,
      );
    });

    testWidgets('turning the server off closes the open view at once', (
      tester,
    ) async {
      mcpAppServers.value = const {'weather'};
      final backend = await pumpWorkspace(tester);
      mcpAppServers.value = const {};
      await tester.pumpAndSettle();
      expect(backend!.disposed, isTrue);
      expect(find.byKey(McpAppWorkspaceView.fallbackKey), findsOneWidget);
    });

    testWidgets('a resource that cannot be hosted degrades to the text', (
      tester,
    ) async {
      mcpAppServers.value = const {'weather'};
      gateway.resourceResult = McpResourceResult.parse({
        'surface_id': 's',
        'uri': 'ui://weather/forecast.html',
        'status': 'updated_since',
        'fallback_text': 'stored text',
        'note': 'The app was updated since this result.',
      });
      final made = <FakeMcpAppViewBackend>[];
      await pumpWorkspace(tester, made: made);
      expect(made, isEmpty);
      expect(
        find.text('The app was updated since this result.'),
        findsOneWidget,
      );
      expect(find.text(mcpAppEnvelope().fallbackText), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('an allowed link is opened as the mediator gave it', (
      tester,
    ) async {
      mcpAppServers.value = const {'weather'};
      final opened = <Uri>[];
      final backend = await pumpWorkspace(tester, opened: opened);
      gateway.decide = (m) => McpViewDecision.parse({
        'decision': 'allowed',
        'reply': {'jsonrpc': '2.0', 'id': 2, 'result': {}},
        'apply': {'kind': 'open_link', 'url': 'https://example.com/x'},
      });
      backend!.emit(
        McpFrameMessage(
          fromView: true,
          gestureAgeMs: 300,
          text: jsonEncode({
            'jsonrpc': '2.0',
            'id': 2,
            'method': 'ui/open-link',
            'params': {'url': 'https://example.com/x'},
          }),
        ),
      );
      await tester.pumpAndSettle();
      expect(backend.posted.single, contains('"id":2'));
      expect(opened, [Uri.parse('https://example.com/x')]);
      expect(gateway.gestureAges.single, 300);
    });
  });
}
