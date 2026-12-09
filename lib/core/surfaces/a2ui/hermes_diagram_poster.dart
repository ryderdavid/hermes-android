import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../services/app_notices.dart';
import '../../theme/hermes_theme.dart';
import '../canvas/canvas_binding.dart';
import '../canvas/canvas_wire.dart';
import '../canvas/diagram_canvas.dart';
import 'hermes_diagram.dart';
import 'hermes_surface_scope.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// What stands in the card for a `Diagram` over 40 nodes (design C3-D8):
/// the node count, the summary and "Open in canvas", which opens the
/// diagram as a linked canvas, created the first time and the same one
/// after that. When some edges do not fit in a canvas, it says how many
/// are left out.
///
/// M3 filled `Card` with a filled tonal button (`FilledButton.tonalIcon`) (proposal "Material 3
/// Expressive components and tokens"); colours, type and shape come from
/// the theme. Conformance is recorded in catalog v1.1 design.md.
class HermesDiagramPoster extends StatefulWidget {
  const HermesDiagramPoster({
    required this.componentId,
    required this.nodes,
    required this.edges,
    required this.groups,
    required this.summary,
    this.down,
    super.key,
  });

  final String componentId;
  final List<HermesDiagramNode> nodes;
  final List<HermesDiagramEdge> edges;
  final List<HermesDiagramGroup> groups;
  final String summary;
  final bool? down;

  @override
  State<HermesDiagramPoster> createState() => _HermesDiagramPosterState();
}

class _HermesDiagramPosterState extends State<HermesDiagramPoster> {
  bool _opening = false;

  /// The diagram's edges the canvas cannot hold.
  late int _edgesLeftOut = _countLeftOut();

  int _countLeftOut() => DiagramCanvasFill.of(
    nodes: widget.nodes,
    edges: widget.edges,
    groups: widget.groups,
    down: widget.down,
  ).edgesLeftOut;

  @override
  void didUpdateWidget(HermesDiagramPoster oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.nodes, widget.nodes) ||
        !identical(oldWidget.edges, widget.edges) ||
        !identical(oldWidget.groups, widget.groups)) {
      _edgesLeftOut = _countLeftOut();
    }
  }

  DiagramCanvasSource? _source(ChatCanvasBinding binding) {
    final surfaceId = HermesSurfaceScope.maybeOf(context)?.surfaceId;
    if (surfaceId == null) return null;
    final named = binding.store.envelope(surfaceId)?.title.trim() ?? '';
    final title = [
      named,
      widget.summary.trim(),
      context.l10n.surface_diagram_poster_nodes(widget.nodes.length),
    ].firstWhere((text) => text.isNotEmpty);
    return DiagramCanvasSource(
      surfaceId: surfaceId,
      componentId: widget.componentId,
      title: title.runes.length > CanvasCreateWire.maxTitleChars
          ? String.fromCharCodes(
              title.runes.take(CanvasCreateWire.maxTitleChars),
            )
          : title,
      nodes: widget.nodes,
      edges: widget.edges,
      groups: widget.groups,
      down: widget.down,
    );
  }

  Future<void> _open(
    ChatCanvasBinding binding,
    DiagramCanvasSource source,
  ) async {
    setState(() => _opening = true);
    final opened = await binding.openDiagram(source);
    if (!mounted) return;
    setState(() => _opening = false);
    if (!opened) appNotices.error(context.l10n.surface_diagram_canvas_failed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final binding = CanvasScope.maybeOf(context);
    final scope = HermesSurfaceScope.maybeOf(context);
    final inert = scope?.inert ?? false;
    Widget button(bool available) {
      final source = available ? _source(binding!) : null;
      return FilledButton.tonalIcon(
        key: const Key('diagram-poster-open'),
        onPressed: source == null || _opening || inert
            ? null
            : () => _open(binding!, source),
        icon: const Icon(HermesIcons.openInNew),
        label: Text(l10n.surface_diagram_open_in_canvas),
      );
    }

    return Card.filled(
      key: const Key('diagram-poster'),
      // M3 filled card container (FilledCardTokens.ContainerColor). Said
      // here because the theme's card colour, which the surface card around
      // it uses, would otherwise win and the poster would not show.
      color: scheme.surfaceContainerHighest,
      margin: EdgeInsets.zero,
      child: Padding(
        // M3 Cards: 16dp content padding.
        padding: const EdgeInsets.all(HermesSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(HermesIcons.accountTree, color: scheme.onSurfaceVariant),
                const SizedBox(width: HermesSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.surface_diagram_poster_nodes(widget.nodes.length),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            if (widget.summary.trim().isNotEmpty) ...[
              const SizedBox(height: HermesSpacing.sm),
              Text(
                widget.summary.trim(),
                style: theme.textTheme.bodyMedium,
                // Inline the card keeps one height (placement rule P5).
                maxLines: (scope?.expanded ?? false) ? null : 3,
                overflow: (scope?.expanded ?? false)
                    ? null
                    : TextOverflow.ellipsis,
              ),
            ],
            if (_edgesLeftOut > 0) ...[
              const SizedBox(height: HermesSpacing.sm),
              Text(
                l10n.surface_diagram_edges_left_out(_edgesLeftOut),
                key: const Key('diagram-poster-edges-left-out'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: HermesSpacing.lg),
            if (binding == null)
              _Unavailable(button: button(false))
            else
              ListenableBuilder(
                // Whether the gateway serves `ui.canvas.create` can change
                // with the connection.
                listenable: binding,
                builder: (context, _) => binding.canCreate
                    ? button(true)
                    : _Unavailable(button: button(false)),
              ),
          ],
        ),
      ),
    );
  }
}

/// The button, disabled, with the reason under it.
class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.button});
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: HermesSpacing.xs),
        Text(
          context.l10n.surface_diagram_canvas_unavailable,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
