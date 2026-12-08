import 'package:flutter/material.dart';

import '../../expressive/buttons.dart';
import '../../expressive/spring_widgets.dart';
import '../../expressive/springs.dart';
import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'mock_wire.dart';

/// The platform names the Studio shows for each pack.
const Map<String, String> mockPackLabels = {
  'android-m3e': 'Android',
  'ios-26': 'iOS',
  'macos-26': 'macOS',
  'web-saas': 'Web',
};

/// The Studio's native controls above the mock (design MS4, MS4a, MS7, the
/// Material Expressive conformance table): platform, width and state
/// switchers, the Comment toggle, the revision chip and, when an attempt was
/// refused, the lint findings. They wrap onto more rows when narrow (360dp
/// with 200% text).
class MockStudioChrome extends StatelessWidget {
  const MockStudioChrome({
    required this.platforms,
    required this.view,
    required this.onView,
    required this.commentMode,
    required this.onCommentMode,
    required this.revision,
    required this.patchBytes,
    required this.onInspect,
    this.platformMenu,
    this.onAddPlatform,
    this.onKeepPlatforms,
    this.findings = 0,
    super.key,
  });

  /// The packs offered: the mock's targets and any the owner added.
  final List<String> platforms;
  final MockView view;
  final ValueChanged<MockView> onView;
  final bool commentMode;
  final ValueChanged<bool> onCommentMode;
  final int revision;
  final int patchBytes;

  /// Opens the inspector (lint findings, waived rules).
  final VoidCallback onInspect;

  /// The packs the "More platforms" menu can add; `null` offers no menu.
  final List<String>? platformMenu;
  final ValueChanged<String>? onAddPlatform;

  /// Stores the added platforms on the mock; `null` when none were added.
  final VoidCallback? onKeepPlatforms;

  /// How many rules the latest refused attempt failed.
  final int findings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      // Deviation (design.md conformance): 12dp, not the 16dp compact
      // margin, so the four-segment state group fits one row at 412dp.
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.md,
        HermesSpacing.sm,
        HermesSpacing.md,
        HermesSpacing.sm,
      ),
      child: Wrap(
        spacing: HermesSpacing.sm,
        runSpacing: HermesSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _platforms(context),
          if (onKeepPlatforms != null)
            TextButton(
              key: const Key('mock-keep-platforms'),
              onPressed: onKeepPlatforms,
              child: Text(l10n.mock_keep_platforms),
            ),
          _fit(
            ConnectedButtonGroup<MockWidthClass>(
              key: const Key('mock-width-group'),
              semanticsLabel: l10n.mock_width_group,
              buttons: [
                ConnectedButton(
                  value: MockWidthClass.compact,
                  label: l10n.mock_width_compact,
                ),
                ConnectedButton(
                  value: MockWidthClass.medium,
                  label: l10n.mock_width_medium,
                ),
                ConnectedButton(
                  value: MockWidthClass.expanded,
                  label: l10n.mock_width_expanded,
                ),
              ],
              selected: view.widthClass,
              onSelected: (w) => onView(view.copyWith(widthClass: w)),
            ),
          ),
          _fit(
            ConnectedButtonGroup<MockState>(
              key: const Key('mock-state-group'),
              semanticsLabel: l10n.mock_state_group,
              buttons: [
                ConnectedButton(
                  value: MockState.populated,
                  label: l10n.mock_state_populated,
                ),
                ConnectedButton(
                  value: MockState.loading,
                  label: l10n.mock_state_loading,
                ),
                ConnectedButton(
                  value: MockState.empty,
                  label: l10n.mock_state_empty,
                ),
                ConnectedButton(
                  value: MockState.error,
                  label: l10n.mock_state_error,
                ),
              ],
              selected: view.state,
              onSelected: (s) => onView(view.copyWith(state: s)),
            ),
          ),
          MockCommentToggle(on: commentMode, onChanged: onCommentMode),
          // ActionChip is Flutter's M3 assist chip. Deviation (design.md
          // conformance): filled and labelMedium, as the planned table says.
          ActionChip(
            key: const Key('mock-revision-chip'),
            label: Text(
              patchBytes > 0
                  ? l10n.mock_revision_chip(revision, patchBytes)
                  : l10n.mock_revision_chip_first(revision),
              style: Theme.of(context).textTheme.labelMedium,
            ),
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onPressed: onInspect,
          ),
          if (findings > 0)
            IconButton(
              key: const Key('mock-findings'),
              tooltip: l10n.mock_findings_open,
              color: Theme.of(context).colorScheme.error,
              icon: Badge.count(count: findings, child: const Icon(Icons.rule)),
              onPressed: onInspect,
            ),
        ],
      ),
    );
  }

  Widget _platforms(BuildContext context) {
    final l10n = context.l10n;
    final menu = platformMenu;
    Widget? more;
    if (menu != null && menu.isNotEmpty) {
      more = MenuAnchor(
        menuChildren: [
          for (final pack in menu)
            MenuItemButton(
              key: Key('mock-add-platform-$pack'),
              onPressed: () => onAddPlatform?.call(pack),
              child: Text(mockPackLabels[pack] ?? pack),
            ),
        ],
        builder: (context, controller, _) => platforms.length == 1
            ? ActionChip(
                key: const Key('mock-platform-chip'),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      mockPackLabels[platforms.single] ?? platforms.single,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ],
                ),
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHigh,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onPressed: () =>
                    controller.isOpen ? controller.close() : controller.open(),
                tooltip: l10n.mock_more_platforms,
              )
            : IconButton(
                key: const Key('mock-more-platforms'),
                tooltip: l10n.mock_more_platforms,
                icon: const Icon(Icons.more_horiz),
                onPressed: () =>
                    controller.isOpen ? controller.close() : controller.open(),
              ),
      );
    }
    if (platforms.length == 1) {
      return more ??
          ActionChip(
            key: const Key('mock-platform-chip'),
            label: Text(mockPackLabels[platforms.single] ?? platforms.single),
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
            onPressed: null,
          );
    }
    return _fit(
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConnectedButtonGroup<String>(
            key: const Key('mock-platform-group'),
            semanticsLabel: l10n.mock_platform_group,
            buttons: [
              for (final pack in platforms)
                ConnectedButton(
                  key: Key('mock-platform-$pack'),
                  value: pack,
                  label: mockPackLabels[pack] ?? pack,
                ),
            ],
            selected: view.pack,
            onSelected: (pack) => onView(view.copyWith(pack: pack)),
          ),
          ?more,
        ],
      ),
    );
  }

  /// A group wider than the row (360dp at 200% text) scrolls sideways in
  /// its row instead of cutting labels off. Deviation (design.md
  /// conformance): the plan was a menu fallback; hmy-b9hc.4.9.
  static Widget _fit(Widget group) =>
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: group);
}

/// The Comment mode toggle (design MS7): a 48dp toggle icon button, filled
/// in `primary` when on. TalkBack reads "Comment" and whether it is on.
/// Deviation (design.md conformance): standard style when off, filled when
/// on, so the mode that changes what a tap does is seen at a glance.
class MockCommentToggle extends StatelessWidget {
  const MockCommentToggle({
    required this.on,
    required this.onChanged,
    super.key,
  });

  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = context.l10n.mock_comment;
    return Semantics(
      key: const Key('mock-comment-toggle'),
      button: true,
      toggled: on,
      label: label,
      excludeSemantics: true,
      onTap: () => onChanged(!on),
      child: SpringColorBuilder(
        color: on ? scheme.primary : scheme.surface.withValues(alpha: 0),
        spring: HermesSprings.effectsFast,
        builder: (context, fill, child) => IconButton(
          tooltip: label,
          isSelected: on,
          style: IconButton.styleFrom(
            backgroundColor: fill,
            foregroundColor: on ? scheme.onPrimary : scheme.onSurfaceVariant,
            minimumSize: const Size(48, 48),
          ),
          icon: const Icon(Icons.add_comment_outlined),
          selectedIcon: const Icon(Icons.add_comment),
          onPressed: () => onChanged(!on),
        ),
      ),
    );
  }
}
