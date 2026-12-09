import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../services/app_notices.dart';
import '../../theme/hermes_theme.dart';
import '../../widgets/surface_card.dart' show surfaceCardMaxWidth;
import 'mock_binding.dart';
import 'mock_studio_sheets.dart';
import 'mock_wire.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// A first render the lint rules refused, drawn at its `mock_render` call
/// (design MS3b, "A refused first render"): the mock's title, the failing
/// rules, and "Lint findings", which opens the same inspector the Studio
/// shows, with "Waive for this mock" on each rule. Nothing is drawn once
/// the refusal is settled.
class MockRefusalCard extends StatelessWidget {
  const MockRefusalCard({
    required this.binding,
    required this.refusalKey,
    super.key,
  });

  final ChatMockBinding binding;
  final String refusalKey;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: binding,
      builder: (context, _) {
        final render = binding.refusedRender(refusalKey);
        if (render == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final l10n = context.l10n;
        return Padding(
          key: Key('mock-refusal-${render.toolCallId}'),
          padding: const EdgeInsets.fromLTRB(
            HermesSpacing.lg,
            HermesSpacing.xs,
            HermesSpacing.lg,
            HermesSpacing.sm,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: surfaceCardMaxWidth),
              child: Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(HermesSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        render.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: HermesSpacing.md),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(HermesIcons.error, color: scheme.error),
                          const SizedBox(width: HermesSpacing.sm),
                          Expanded(
                            child: Text(
                              [
                                l10n.mock_findings_title,
                                render.failures.map((f) => f.rule).join(', '),
                              ].join('\n'),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: HermesSpacing.sm),
                      TextButton.icon(
                        key: const Key('mock-refusal-findings'),
                        onPressed: binding.gateway == null
                            ? null
                            : () => _openInspector(context, render),
                        icon: Badge.count(
                          count: render.failures.length,
                          child: const Icon(HermesIcons.rule),
                        ),
                        label: Text(l10n.mock_findings_open),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openInspector(BuildContext context, MockRefusedRender render) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        builder: (sheet) => mockSheetBody(
          sheet,
          ListenableBuilder(
            listenable: binding,
            builder: (context, _) => MockInspector(
              findings: render.failures,
              // No mock holds them yet, so they cannot be removed here.
              waivers: List.of(render.waived),
              onWaive: (finding) => _waive(sheet, render, finding),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _waive(
    BuildContext sheet,
    MockRefusedRender render,
    MockFinding finding,
  ) async {
    final reason = await showMockWaiveDialog(sheet, finding.rule);
    if (reason == null || !sheet.mounted) return;
    final ok = await binding.waiveRefusedRender(render, finding.rule, reason);
    if (!sheet.mounted) return;
    if (!ok) {
      appNotices.error(sheet.l10n.mock_waive_failed);
    } else if (binding.refusedRender(render.key) == null) {
      // Stored: the mock's card now stands in the refusal's place.
      Navigator.of(sheet).pop();
    }
  }
}
