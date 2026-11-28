import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../surfaces/surface_wire.dart';
import '../theme/hermes_theme.dart';

/// What the inspector shows about one surface.
class SurfaceInspection {
  const SurfaceInspection({
    required this.surfaceId,
    required this.title,
    required this.fallbackText,
    required this.status,
    this.envelope,
    this.fallbackReason,
    this.failureCode,
  });

  final String surfaceId;
  final String title;
  final String fallbackText;
  final SurfaceStatus status;

  /// The envelope held, with or without its payload.
  final SurfaceEnvelope? envelope;

  /// Why the card shows its fallback text, as a short code, or `null` when
  /// the surface is drawn.
  final String? fallbackReason;

  /// The renderer's reason code for refusing the payload, when it did.
  final String? failureCode;

  /// The payload as indented JSON, or `null` when none is held.
  String? get payloadJson {
    final payload = envelope?.payload;
    if (payload == null) return null;
    try {
      return const JsonEncoder.withIndent('  ').convert(payload);
    } catch (_) {
      return null;
    }
  }
}

/// Opens the inspector for one surface: its identity, revision, validation
/// state, payload and fallback text, with a copy action. A developer tool,
/// reached by long-pressing a card while the developer setting is on.
Future<void> showSurfaceInspector(
  BuildContext context,
  SurfaceInspection inspection,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (context) => SurfaceInspectorSheet(inspection: inspection),
);

class SurfaceInspectorSheet extends StatefulWidget {
  const SurfaceInspectorSheet({required this.inspection, super.key});

  final SurfaceInspection inspection;

  @override
  State<SurfaceInspectorSheet> createState() => _SurfaceInspectorSheetState();
}

class _SurfaceInspectorSheetState extends State<SurfaceInspectorSheet> {
  bool _showFallback = false;

  Future<void> _copy(String json) async {
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.surface_inspector_copied),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final inspection = widget.inspection;
    final envelope = inspection.envelope;
    final json = inspection.payloadJson;
    final reason = inspection.fallbackReason;
    final validation = reason == null
        ? l10n.surface_inspector_valid
        : l10n.surface_inspector_fallback(
            [reason, ?inspection.failureCode].join(': '),
          );
    final rows = <(String, String)>[
      (l10n.surface_inspector_id, inspection.surfaceId),
      (l10n.surface_inspector_name, envelope?.name ?? ''),
      (
        l10n.surface_inspector_renderer,
        envelope == null
            ? ''
            : '${envelope.renderer} ${envelope.rendererVersion}',
      ),
      (l10n.surface_inspector_catalog, envelope?.catalogId ?? ''),
      (l10n.surface_inspector_revision, '${envelope?.revision ?? ''}'),
      (
        l10n.surface_inspector_status,
        inspection.status == SurfaceStatus.unknown
            ? '?'
            : inspection.status.wire,
      ),
      (l10n.surface_inspector_validation, validation),
    ];
    final mono = theme.textTheme.bodySmall?.copyWith(
      fontFamily: 'monospace',
      height: 1.4,
    );
    return Padding(
      key: const Key('surface-inspector'),
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        0,
        HermesSpacing.lg,
        HermesSpacing.lg,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.surface_inspector_title,
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (inspection.title.trim().isNotEmpty)
              Text(
                inspection.title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: HermesSpacing.md),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (label, value) in rows)
                      if (value.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: MergeSemantics(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 104,
                                  child: Text(
                                    label,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ),
                                Expanded(
                                  child: SelectableText(value, style: mono),
                                ),
                              ],
                            ),
                          ),
                        ),
                    const SizedBox(height: HermesSpacing.md),
                    Text(
                      l10n.surface_inspector_payload,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      key: const Key('surface-inspector-payload'),
                      width: double.infinity,
                      constraints: const BoxConstraints(maxHeight: 280),
                      padding: const EdgeInsets.all(HermesSpacing.md),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(HermesRadius.md),
                      ),
                      child: json == null
                          ? Text(
                              l10n.surface_inspector_no_payload,
                              style: theme.textTheme.bodySmall,
                            )
                          : SingleChildScrollView(
                              child: SelectableText(json, style: mono),
                            ),
                    ),
                    if (_showFallback) ...[
                      const SizedBox(height: HermesSpacing.md),
                      Text(
                        l10n.surface_inspector_fallback_text,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        inspection.fallbackText,
                        key: const Key('surface-inspector-fallback'),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: HermesSpacing.md),
            Wrap(
              spacing: HermesSpacing.sm,
              runSpacing: HermesSpacing.sm,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton(
                  key: const Key('surface-inspector-toggle-fallback'),
                  onPressed: () =>
                      setState(() => _showFallback = !_showFallback),
                  child: Text(
                    _showFallback
                        ? l10n.surface_inspector_hide_fallback
                        : l10n.surface_inspector_show_fallback,
                  ),
                ),
                FilledButton.icon(
                  key: const Key('surface-inspector-copy'),
                  onPressed: json == null ? null : () => unawaited(_copy(json)),
                  icon: const Icon(Icons.copy, size: 18),
                  label: Text(l10n.surface_inspector_copy),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
