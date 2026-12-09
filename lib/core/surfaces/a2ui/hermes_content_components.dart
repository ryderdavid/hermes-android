import 'package:a2ui_core/a2ui_core.dart' show ComponentNode, ResolvedBinding;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../widgets/markdown_code_block.dart';
import 'hermes_data_components.dart' show HermesLimits;
import 'hermes_support.dart';
import 'hermes_surface_scope.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// A small tag. Its tone is a mark and a tint; the words stay in the
/// surface's text colour, so they read in every theme.
Widget buildHermesBadge(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final label = props.string('label') ?? '';
  final tone = HermesTone.parse(props.string('tone'));
  final toneWord = switch (tone) {
    HermesTone.neutral => null,
    HermesTone.ok => context.l10n.surface_a11y_status_ok,
    HermesTone.warn => context.l10n.surface_a11y_status_warning,
    HermesTone.bad => context.l10n.surface_a11y_status_error,
    HermesTone.info => context.l10n.surface_a11y_status_info,
  };
  return Align(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: 1,
    heightFactor: 1,
    child: Semantics(
      container: true,
      label: [label, ?toneWord].join(', '),
      child: ExcludeSemantics(
        child: Container(
          key: const Key('surface-badge'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: tone.fill(context),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (tone != HermesTone.neutral)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: tone.accent(context),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Code, a command or log lines: the chat's own code block, with its copy
/// and wrap controls at full touch size. The text is shown, never run.
Widget buildHermesCodeBlock(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  var code = props.string('code') ?? '';
  if (code.length > HermesLimits.codeCharacters) {
    code = code.substring(0, HermesLimits.codeCharacters);
  }
  final language = props.string('language');
  return MarkdownCodeBlock(
    code: code,
    language: language == null || language.isEmpty ? null : language,
    initialWrap: props.boolean('wrap') ?? false,
    wrapToggle: true,
    controlSize: 48,
  );
}

/// A reference to a file, an image or an artifact. Where the chat can open
/// it, the chat's own file card is used; otherwise it is a label with the
/// path, which opens nothing.
Widget buildHermesFileRef(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final path = props.string('path') ?? '';
  final kind = props.string('kind') ?? 'file';
  final label = hermesText(props['label']);
  final opened = HermesSurfaceScope.maybeOf(
    context,
  )?.fileRefBuilder?.call(context, path, kind, label);
  if (opened != null) return opened;

  final name = label ?? path.split(RegExp(r'[/\\]')).last;
  final icon = switch (kind) {
    'image' => HermesIcons.image,
    'artifact' => HermesIcons.widgets,
    _ => HermesIcons.insertDriveFile,
  };
  return Semantics(
    container: true,
    label: [
      switch (kind) {
        'image' => context.l10n.surface_a11y_file_image,
        'artifact' => context.l10n.surface_a11y_file_artifact,
        _ => context.l10n.surface_a11y_file,
      },
      name,
      if (name != path) path,
    ].join(', '),
    child: ExcludeSemantics(
      child: Container(
        key: const Key('surface-file-ref'),
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: HermesSpacing.md,
          vertical: HermesSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(HermesRadius.md),
        ),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: HermesSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (name != path)
                    Text(
                      path,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// An on/off switch bound two ways to a boolean in the data model. Its
/// optional action runs after each change, with the new value already
/// written. The whole row is the touch target.
Widget buildHermesToggle(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final label = props.string('label') ?? '';
  final detail = hermesText(props['detail']);
  final iconName = props.string('icon');
  final value = props.boolean('value') ?? false;
  final binding = props.writable('value');
  final action = props.action('action');
  final scope = HermesSurfaceScope.maybeOf(context);
  // A card still streaming takes no input either (surface-streaming SS8).
  final readOnly = (scope?.readOnly ?? false) || (scope?.inert ?? false);
  final still = hermesReducedMotion(context);
  final ValueChanged<bool>? onChanged = binding == null || readOnly
      ? null
      : (next) {
          try {
            binding.set(next);
          } catch (_) {
            return;
          }
          // Only while the card can send: the switch itself always works.
          if (action != null && (scope?.actionsEnabled ?? true)) action();
        };
  final tile = SwitchListTile(
    key: const Key('surface-toggle'),
    contentPadding: EdgeInsets.zero,
    value: value,
    onChanged: onChanged,
    title: Text(label),
    subtitle: detail == null ? null : Text(detail),
    secondary: iconName == null
        ? null
        : ExcludeSemantics(
            child: BasicComponents.icon.builder(
              context,
              node,
              ComponentProps({'name': ResolvedBinding<Object?>(iconName)}),
              buildChild,
            ),
          ),
    splashRadius: still ? 0 : null,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    activeThumbColor: theme.colorScheme.onPrimary,
  );
  // Reduced motion: a switch built anew for each value starts at that
  // value, so its thumb does not slide.
  return still ? KeyedSubtree(key: ValueKey<bool>(value), child: tile) : tile;
}
