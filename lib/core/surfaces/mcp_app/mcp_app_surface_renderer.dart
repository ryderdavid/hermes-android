import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../services/app_notices.dart';
import '../../theme/hermes_theme.dart';
import '../surface_renderer.dart';
import '../surface_wire.dart';
import 'mcp_app_binding.dart';
import 'mcp_app_preference.dart';
import 'mcp_app_view_backend.dart';
import 'mcp_app_wire.dart';
import 'mcp_app_workspace_view.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Draws renderer `mcp_app` surfaces (openspec `mcp-apps-host`, tasks 3.1
/// to 3.3), trust tier T3.
///
/// In the transcript: the tool's full text result, never a live WebView
/// (placement rule W1), with "Open on the Mac" as a secondary action below
/// it while `Hermes.app` is attached. In the workspace, and only for a
/// server the owner opted in on this phone: the view itself
/// ([McpAppWorkspaceView]), in a fresh WebView.
///
/// It is registered whether or not any server is opted in, so a surface the
/// gateway stored for the Mac still draws its text and "Open on the Mac"
/// here; the renderer is advertised only with an opt-in.
class McpAppSurfaceRenderer
    implements SurfaceRenderer, SurfaceWorkspaceRenderer, SurfaceWorkspaceGate {
  McpAppSurfaceRenderer({this.newBackend});

  /// Makes the native view; tests pass a fake.
  final McpAppViewBackend Function()? newBackend;

  @override
  String get id => McpAppRenderer.id;

  @override
  bool supportsVersion(String version) =>
      McpAppRenderer.versions.contains(version);

  /// Expand (the live view) is offered only for an opted-in server.
  @override
  bool offersWorkspace(SurfaceEnvelope envelope) {
    final record = McpAppRecord.parse(envelope.payload);
    return record != null && mcpAppOptedIn(record.server);
  }

  @override
  Widget build(BuildContext context, SurfaceRenderRequest request) {
    final record = McpAppRecord.parse(request.envelope.payload);
    if (record == null) {
      request.onFailure('mcp_app_payload');
      return const SizedBox.shrink();
    }
    return McpAppCard(
      key: ValueKey<String>('mcp-app:${request.envelope.surfaceId}'),
      surfaceId: request.envelope.surfaceId,
      fallbackText: request.envelope.fallbackText,
    );
  }

  @override
  Widget buildWorkspace(BuildContext context, SurfaceRenderRequest request) {
    final record = McpAppRecord.parse(request.envelope.payload);
    if (record == null) {
      request.onFailure('mcp_app_payload');
      return const SizedBox.shrink();
    }
    return McpAppWorkspaceView(
      key: ValueKey<String>('mcp-app-live:${request.envelope.surfaceId}'),
      envelope: request.envelope,
      record: record,
      newBackend: newBackend,
    );
  }
}

/// The transcript body of an app surface: the full text result first, and
/// "Open on the Mac" below it only while a desktop host is attached (spec
/// "On the phone the text result is primary").
class McpAppCard extends StatefulWidget {
  const McpAppCard({
    required this.surfaceId,
    required this.fallbackText,
    super.key,
  });

  final String surfaceId;
  final String fallbackText;

  static const openOnMacKey = Key('mcp-app-open-on-mac');
  static const textKey = Key('mcp-app-text');

  @override
  State<McpAppCard> createState() => _McpAppCardState();
}

class _McpAppCardState extends State<McpAppCard> {
  bool _sending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Whether the Mac is attached is asked again when an old answer is shown.
    final binding = McpAppScope.maybeOf(context);
    if (binding != null) {
      scheduleMicrotask(() => unawaited(binding.refreshDesktop()));
    }
  }

  Future<void> _openOnMac(ChatMcpAppBinding binding) async {
    if (_sending) return;
    setState(() => _sending = true);
    final outcome = await binding.openOnDesktop(widget.surfaceId);
    if (!mounted) return;
    setState(() => _sending = false);
    final l10n = context.l10n;
    switch (outcome) {
      case McpOpenOnDesktopOutcome.sent:
        appNotices.success(l10n.mcp_app_open_on_mac_sent);
      case McpOpenOnDesktopOutcome.noDesktop:
        appNotices.error(l10n.mcp_app_open_on_mac_detached);
      case McpOpenOnDesktopOutcome.failed:
        appNotices.error(l10n.mcp_app_open_on_mac_failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final binding = McpAppScope.maybeOf(context);
    final attached = binding?.desktopAttached ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The text in full: never cut, never hidden behind the action.
        Text(widget.fallbackText, key: McpAppCard.textKey),
        if (attached && binding != null)
          Padding(
            padding: const EdgeInsets.only(top: HermesSpacing.sm),
            // A secondary M3 text button below the text (design
            // "Material Expressive conformance").
            child: TextButton.icon(
              key: McpAppCard.openOnMacKey,
              onPressed: _sending ? null : () => _openOnMac(binding),
              icon: const Icon(HermesIcons.laptopMac),
              label: Text(context.l10n.mcp_app_open_on_mac),
            ),
          ),
      ],
    );
  }
}
