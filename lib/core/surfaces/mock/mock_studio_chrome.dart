import 'package:material_ui/material_ui.dart';

import '../../expressive/buttons.dart';
import '../../expressive/menu.dart';
import '../../expressive/spring_widgets.dart';
import '../../expressive/springs.dart';
import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'mock_fit_group.dart';
import 'mock_wire.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The platform names the Studio shows for each pack.
const Map<String, String> mockPackLabels = {
  'android-m3e': 'Android',
  'ios-26': 'iOS',
  'macos-26': 'macOS',
  'web-saas': 'Web',
};

/// The icons the switchers fall back to when their labels don't fit
/// (hmy-b9hc.4.9; the Material Symbols names are in design.md).
const Map<String, IconData> mockPackIcons = {
  'android-m3e': HermesIcons.android,
  'ios-26': HermesIcons.phoneIphone,
  'macos-26': HermesIcons.laptopMac,
  'web-saas': HermesIcons.language,
};

const Map<MockWidthClass, IconData> mockWidthIcons = {
  MockWidthClass.compact: HermesIcons.smartphone,
  MockWidthClass.medium: HermesIcons.tablet,
  MockWidthClass.expanded: HermesIcons.desktopWindows,
};

const Map<MockState, IconData> mockStateIcons = {
  MockState.populated: HermesIcons.viewAgenda,
  MockState.loading: HermesIcons.hourglassEmpty,
  MockState.empty: HermesIcons.inbox,
  MockState.error: HermesIcons.error,
};

IconData _packIcon(String pack) => mockPackIcons[pack] ?? HermesIcons.devices;

/// The Studio's native controls above the mock (design MS4, MS4a, MS7, the
/// Material Expressive conformance table): platform, width and state
/// switchers, the Comment toggle, the revision chip and, when an attempt was
/// refused, the lint findings. They wrap onto more rows when narrow; a
/// switcher too wide for its row drops its labels, then becomes a menu
/// ([MockFitGroup]).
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
    this.artboard = false,
    this.onArtboard,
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

  /// The Studio shows the artboard (design MS8b): every state is on the
  /// board, so the state switcher is hidden.
  final bool artboard;

  /// Turns the artboard on or off; `null` offers no toggle.
  final ValueChanged<bool>? onArtboard;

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
          MockFitGroup<MockWidthClass>(
            id: 'mock-width-group',
            semanticsLabel: l10n.mock_width_group,
            buttons: [
              for (final (w, label) in [
                (MockWidthClass.compact, l10n.mock_width_compact),
                (MockWidthClass.medium, l10n.mock_width_medium),
                (MockWidthClass.expanded, l10n.mock_width_expanded),
              ])
                ConnectedButton(
                  value: w,
                  label: label,
                  icon: mockWidthIcons[w],
                  key: Key('mock-width-${w.name}'),
                ),
            ],
            selected: view.widthClass,
            onSelected: (w) => onView(view.copyWith(widthClass: w)),
          ),
          if (!artboard)
            MockFitGroup<MockState>(
              id: 'mock-state-group',
              semanticsLabel: l10n.mock_state_group,
              buttons: [
                for (final (st, label) in [
                  (MockState.populated, l10n.mock_state_populated),
                  (MockState.loading, l10n.mock_state_loading),
                  (MockState.empty, l10n.mock_state_empty),
                  (MockState.error, l10n.mock_state_error),
                ])
                  ConnectedButton(
                    value: st,
                    label: label,
                    icon: mockStateIcons[st],
                    key: Key('mock-state-${st.name}'),
                  ),
              ],
              selected: view.state,
              onSelected: (st) => onView(view.copyWith(state: st)),
            ),
          if (onArtboard != null)
            MockArtboardToggle(on: artboard, onChanged: onArtboard!),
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
              icon: Badge.count(
                count: findings,
                child: const Icon(HermesIcons.rule),
              ),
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
      more = ExpressiveMenuAnchor<String>(
        position: M3EMenuAnchorPosition.bottomStart,
        onSelected: (pack) => onAddPlatform?.call(pack),
        entries: (_) => [
          for (final pack in menu)
            M3EMenuEntry(
              value: pack,
              label: mockPackLabels[pack] ?? pack,
              leading: Icon(
                _packIcon(pack),
                key: Key('mock-add-platform-$pack'),
              ),
            ),
        ],
        builder: (context, open, _) => platforms.length == 1
            ? _TargetChip(
                pack: platforms.single,
                tooltip: l10n.mock_more_platforms,
                onPressed: open,
              )
            : IconButton(
                key: const Key('mock-more-platforms'),
                tooltip: l10n.mock_more_platforms,
                icon: const Icon(HermesIcons.moreHoriz),
                onPressed: open,
              ),
      );
    }
    if (platforms.length == 1) {
      return more ?? _TargetChip(pack: platforms.single);
    }
    return MockFitGroup<String>(
      id: 'mock-platform-group',
      semanticsLabel: l10n.mock_platform_group,
      buttons: [
        for (final pack in platforms)
          ConnectedButton(
            key: Key('mock-platform-$pack'),
            value: pack,
            label: mockPackLabels[pack] ?? pack,
            icon: _packIcon(pack),
          ),
      ],
      selected: view.pack,
      onSelected: (pack) => onView(view.copyWith(pack: pack)),
      trailing: more,
    );
  }
}

/// The single-target chip (MS4a): the platform's name, and a drop-down
/// icon when it opens the "More platforms" menu. When the name doesn't fit
/// its row it shows the platform's icon instead, the name read by TalkBack
/// and shown on long-press (hmy-b9hc.4.9).
class _TargetChip extends StatelessWidget {
  const _TargetChip({required this.pack, this.tooltip, this.onPressed});

  final String pack;
  final String? tooltip;
  final VoidCallback? onPressed;

  /// The chip around its label at most: 8dp padding and up to 8dp label
  /// padding a side (M3 chip defaults; the label padding shrinks as text
  /// grows), and the 1dp outline. An upper bound, so the icon shows a
  /// little early rather than the name being cut off.
  static const double _chrome = 2 * (8 + 8 + 1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = mockPackLabels[pack] ?? pack;
    final menu = onPressed != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: name, style: theme.textTheme.labelLarge),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final need = painter.maxIntrinsicWidth + (menu ? 18 : 0) + _chrome;
        painter.dispose();
        final fits = need <= constraints.maxWidth;
        final label = fits
            ? Text(name, style: menu ? theme.textTheme.labelLarge : null)
            : Semantics(label: name, child: Icon(_packIcon(pack), size: 18));
        return ActionChip(
          key: const Key('mock-platform-chip'),
          label: menu
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    label,
                    const Icon(HermesIcons.arrowDropDown, size: 18),
                  ],
                )
              : label,
          backgroundColor: theme.colorScheme.surfaceContainerHigh,
          materialTapTargetSize: menu ? MaterialTapTargetSize.padded : null,
          onPressed: onPressed,
          tooltip: fits ? tooltip : name,
        );
      },
    );
  }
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
          icon: const Icon(HermesIcons.addComment),
          selectedIcon: const Icon(HermesIcons.addCommentFill),
          onPressed: () => onChanged(!on),
        ),
      ),
    );
  }
}

/// The artboard toggle (design MS8b): a 48dp standard toggle icon button,
/// the icon `primary` and filled when on. TalkBack reads "Artboard" and
/// whether it is on.
class MockArtboardToggle extends StatelessWidget {
  const MockArtboardToggle({
    required this.on,
    required this.onChanged,
    super.key,
  });

  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = context.l10n.mock_artboard;
    return Semantics(
      key: const Key('mock-artboard-toggle'),
      button: true,
      toggled: on,
      label: label,
      excludeSemantics: true,
      onTap: () => onChanged(!on),
      child: IconButton(
        tooltip: label,
        isSelected: on,
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)).copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
        icon: const Icon(HermesIcons.artboard),
        selectedIcon: const Icon(HermesIcons.artboardFill),
        onPressed: () => onChanged(!on),
      ),
    );
  }
}
