/// The Hermes Android navigation shell.
///
/// Replaces drawer-hidden navigation with the validated top-level structure
/// Home / Projects / Activity / More, so every capability is one tap away.
/// Adapts to a bottom bar on phones and a side rail on tablets/foldables.
/// See `docs/ANDROID_DAILY_DRIVER_ROADMAP.md`.
library;

import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

import 'package:hermes_android/core/l10n/l10n.dart';

import '../theme/hermes_icons.dart';
import '../theme/hermes_theme.dart';

/// A top-level destination of the Hermes app.
enum HermesDestination {
  /// Attention-first dashboard: what needs you, what is running.
  home,

  /// Every conversation, with recent, unassigned, archived, and search views.
  chats,

  /// Server-owned Projects and their chats, files, assets, and activity.
  projects,

  /// Global operational timeline: running, blocked, completed, failed.
  activity,

  /// Everything else: files, assets, search, cron, skills, settings.
  more;

  String label(AppLocalizations l10n) {
    return switch (this) {
      HermesDestination.home => l10n.nav_home,
      HermesDestination.chats => l10n.chats,
      HermesDestination.projects => l10n.nav_projects,
      HermesDestination.activity => l10n.nav_activity,
      HermesDestination.more => l10n.nav_more,
    };
  }

  /// Unselected glyph: Phosphor regular (openspec `phosphor-icons` D5).
  IconData get icon {
    return switch (this) {
      HermesDestination.home => HermesIcons.home,
      HermesDestination.chats => HermesIcons.chatBubble,
      HermesDestination.projects => HermesIcons.folder,
      HermesDestination.activity => HermesIcons.bolt,
      HermesDestination.more => HermesIcons.moreHoriz,
    };
  }

  /// Selected glyph: the same shape in Phosphor fill. The M3E navigation bar
  /// and rail swap to it with their own selection animation.
  IconData get selectedIcon {
    return switch (this) {
      HermesDestination.home => HermesIcons.homeFill,
      HermesDestination.chats => HermesIcons.chatBubbleFill,
      HermesDestination.projects => HermesIcons.folderFill,
      HermesDestination.activity => HermesIcons.boltFill,
      HermesDestination.more => HermesIcons.moreHorizFill,
    };
  }
}

/// Builds the pane for one destination.
typedef HermesPaneBuilder = Widget Function(
  BuildContext context,
  HermesDestination destination,
);

/// Exposes whether the pane it wraps is the visible destination.
///
/// Panes live in an [IndexedStack] and stay mounted when another tab is
/// selected, so widgets that poll (e.g. the session-list refresh) need this
/// to stop while hidden. Standalone hosts without a shell see `true`.
class HermesPaneVisibility extends InheritedWidget {
  const HermesPaneVisibility({
    required this.active,
    required super.child,
    super.key,
  });

  /// Whether this pane is the selected destination.
  final bool active;

  /// True when the calling pane is the selected destination.
  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<HermesPaneVisibility>()
          ?.active ??
      true;

  @override
  bool updateShouldNotify(HermesPaneVisibility oldWidget) =>
      oldWidget.active != active;
}

/// The adaptive navigation shell.
///
/// [badges] drives attention counts (for example pending approvals on
/// Activity); a zero or negative count renders nothing so the bar stays calm
/// when there is nothing to report.
class HermesShell extends StatefulWidget {
  /// Below this width the shell uses a bottom bar; at or above it, a rail.
  static const double railBreakpoint = 720;

  static const int maxBadgeCount = 99;

  final HermesPaneBuilder builder;
  final HermesDestination initialDestination;
  final Map<HermesDestination, int> badges;
  final ValueChanged<HermesDestination>? onDestinationChanged;

  /// The shell's floating action button.
  ///
  /// Owned here rather than by a host Scaffold: the shell draws the bottom
  /// bar, so a FAB placed above it would float over the last destination and
  /// swallow its taps.
  final Widget? floatingActionButton;

  const HermesShell({
    required this.builder,
    this.initialDestination = HermesDestination.home,
    this.badges = const {},
    this.onDestinationChanged,
    this.floatingActionButton,
    super.key,
  });

  @override
  State<HermesShell> createState() => _HermesShellState();
}

class _HermesShellState extends State<HermesShell>
    with SingleTickerProviderStateMixin {
  late HermesDestination _current = widget.initialDestination;
  late final Set<HermesDestination> _visitedDestinations = {
    widget.initialDestination,
  };

  /// Drives the shared-axis X slide between main tabs (app-shell-polish):
  /// the incoming pane comes in from the side of its tab while the outgoing
  /// one leaves the other way, both fading. 260ms, emphasized decelerate.
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  HermesDestination? _leaving;
  int _direction = 1;

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _select(HermesDestination destination) {
    // Re-tapping the active destination is a no-op rather than a rebuild or a
    // duplicate notification: callers use the callback for analytics/state.
    if (destination == _current) return;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    setState(() {
      _direction = destination.index > _current.index ? 1 : -1;
      _leaving = reduceMotion ? null : _current;
      _current = destination;
      _visitedDestinations.add(destination);
    });
    if (_leaving != null) {
      _slide.forward(from: 0).whenComplete(() {
        if (mounted) setState(() => _leaving = null);
      });
    } else {
      _slide.value = 1;
    }
    widget.onDestinationChanged?.call(destination);
  }

  /// One pane slot. Every visited pane keeps the same widget types in the
  /// same order, so its state survives switching; only the active and the
  /// leaving pane are painted, and only they tick.
  Widget _slot(HermesDestination destination, Widget child) {
    final active = destination == _current;
    final leaving = destination == _leaving;
    final visible = active || leaving;
    final curve = CurvedAnimation(parent: _slide, curve: Curves.easeOutCubic);
    final Animation<Offset> offset = active
        ? Tween(
            begin: Offset(0.08 * _direction, 0),
            end: Offset.zero,
          ).animate(curve)
        : leaving
        ? Tween(
            begin: Offset.zero,
            end: Offset(-0.08 * _direction, 0),
          ).animate(curve)
        : const AlwaysStoppedAnimation(Offset.zero);
    final Animation<double> opacity = active
        ? Tween(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: _slide, curve: const Interval(0.15, 1)),
          )
        : leaving
        ? Tween(begin: 1.0, end: 0.0).animate(
            CurvedAnimation(parent: _slide, curve: const Interval(0, 0.5)),
          )
        : const AlwaysStoppedAnimation(1.0);
    return Offstage(
      offstage: !visible,
      child: TickerMode(
        enabled: visible,
        child: IgnorePointer(
          ignoring: !active,
          child: FadeTransition(
            opacity: opacity,
            child: SlideTransition(position: offset, child: child),
          ),
        ),
      ),
    );
  }

  /// The destination's icon with its attention badge, capped at
  /// [HermesShell.maxBadgeCount]. The library's own badge slot caps at 999.
  Widget _icon(HermesDestination destination, {required bool selected}) {
    final Widget icon = Icon(
      selected ? destination.selectedIcon : destination.icon,
    );
    final count = widget.badges[destination] ?? 0;
    if (count <= 0) return icon;
    return M3EBadge(
      count: count,
      maxCount: HermesShell.maxBadgeCount,
      child: icon,
    );
  }

  /// What TalkBack reads for a destination: its name, any attention count,
  /// and its position ("Tab 2 of 5"), as Flutter's own bar announced it.
  String _semanticLabel(BuildContext context, HermesDestination destination) {
    final count = widget.badges[destination] ?? 0;
    return hermesNavigationSemanticLabel(
      context,
      label: destination.label(context.l10n),
      index: destination.index,
      count: HermesDestination.values.length,
      badge: count <= 0
          ? null
          : count > HermesShell.maxBadgeCount
          ? '${HermesShell.maxBadgeCount}+'
          : '$count',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final useRail =
        MediaQuery.sizeOf(context).width >= HermesShell.railBreakpoint;

    // Keep every visited destination mounted so local UI state (search text,
    // selected filters, scroll position) survives switching away and back.
    // Unvisited panes stay as inert placeholders: building all destinations
    // eagerly would start their network reads before the user opens them.
    final pane = Stack(
      fit: StackFit.expand,
      children: [
        for (final destination in HermesDestination.values)
          if (_visitedDestinations.contains(destination))
            KeyedSubtree(
              key: ValueKey(destination),
              child: _slot(
                destination,
                HermesPaneVisibility(
                  active: destination == _current,
                  child: widget.builder(context, destination),
                ),
              ),
            )
          else
            const SizedBox.shrink(),
      ],
    );

    if (useRail) {
      return Scaffold(
        backgroundColor: tokens.surface,
        floatingActionButton: widget.floatingActionButton,
        body: Row(
          children: [
            // Full height at the leading edge; each pane draws its own
            // header beside it (app-shell-polish, "Unfolded layout").
            HermesNavigationTheme(
              child: M3ENavigationRail(
                type: M3ENavigationRailType.alwaysCollapse,
                selectedIndex: _current.index,
                onDestinationSelected: (index) =>
                    _select(HermesDestination.values[index]),
                sections: [
                  M3ENavigationRailSection(
                    destinations: [
                      for (final destination in HermesDestination.values)
                        M3ENavigationRailDestination(
                          icon: _icon(destination, selected: false),
                          selectedIcon: _icon(destination, selected: true),
                          label: destination.label(context.l10n),
                          semanticLabel: _semanticLabel(context, destination),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            VerticalDivider(width: 1, color: tokens.border),
            Expanded(child: pane),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: tokens.surface,
      body: pane,
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: HermesNavigationTheme(
        barLabels: [
          for (final destination in HermesDestination.values)
            destination.label(context.l10n),
        ],
        child: M3ENavigationBar(
          size: M3ENavBarSize.small,
          // Vertical items at every bar width: five horizontal items overflow
          // a 600-719dp bar (the library does not shrink them), and the rail
          // takes over from 720dp.
          autoLayout: false,
          indicatorStyle: M3ENavBarIndicatorStyle.none,
          selectedIndex: _current.index,
          onDestinationSelected: (index) =>
              _select(HermesDestination.values[index]),
          destinations: [
            for (final destination in HermesDestination.values)
              M3ENavigationBarDestination(
                icon: _icon(destination, selected: false),
                selectedIcon: _icon(destination, selected: true),
                label: destination.label(context.l10n),
                semanticLabel: _semanticLabel(context, destination),
              ),
          ],
        ),
      ),
    );
  }
}

/// A navigation destination's spoken label: [label], then [badge] when
/// there is one, then its position ("Tab 2 of 5"). The library announces
/// only the label; Flutter's own bar and rail also gave the position.
String hermesNavigationSemanticLabel(
  BuildContext context, {
  required String label,
  required int index,
  required int count,
  String? badge,
}) {
  final position = MaterialLocalizations.of(context)
      .tabLabel(tabIndex: index + 1, tabCount: count);
  return [label, ?badge, position].join('\n');
}

/// Hermes' selection style on the Material 3 Expressive navigation bar and
/// rail below it (openspec `nav-accent-selection`).
///
/// Owner deviation from M3E: no active indicator. The selected icon (Phosphor
/// fill) and label take `primary`, the label semibold; unselected stays
/// `onSurfaceVariant`. The library's own selection pop on the newly selected
/// icon runs on the M3E fast spatial spring (stiffness 800, damping 0.6), and
/// settles at once when the platform asks to reduce animations.
///
/// For a bar, pass its [barLabels]: they keep one line (see
/// [HermesNavigationTheme.labelWidth]).
class HermesNavigationTheme extends StatelessWidget {
  /// Below this width the bar labels drop from 10sp to 9sp.
  static const double narrowWidth = 360;

  /// The bar's cap on label text scaling, as Flutter's own bar had: the
  /// library scales labels without bound and would wrap them instead.
  static const double barLabelMaxScale = 1.3;

  /// The fast spatial spring of the selection pop.
  static const M3ESpring selectionSpring = M3ESpring(
    stiffness: 800,
    damping: 0.6,
  );

  final Widget child;

  /// The bar's destination labels, or empty for a rail.
  final List<String> barLabels;

  const HermesNavigationTheme({
    required this.child,
    this.barLabels = const [],
    super.key,
  });

  /// The `wdth` axis value (100 = normal) that lets every label in [labels]
  /// fit [slot] at [style] and [scaler], or 100 when they already fit.
  ///
  /// Google Sans Flex runs wider than Roboto, so a long translation would
  /// wrap at large text sizes on a narrow phone. Rather than shrink the
  /// text, the labels narrow along the font's width axis, only as far as
  /// needed and never past 75. The library has no single-line rule of its
  /// own: it wraps long labels onto a second line.
  static double labelWidth(
    List<String> labels,
    TextStyle style,
    TextScaler scaler,
    double slot,
  ) {
    bool fits(double width) {
      final narrowed = _HermesNavigationBarTheme.narrow(style, width);
      for (final label in labels) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: narrowed),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        final overflows = painter.width > slot;
        painter.dispose();
        if (overflows) return false;
      }
      return true;
    }

    for (final width in const [100.0, 95.0, 90.0, 85.0, 80.0]) {
      if (fits(width)) return width;
    }
    return 75;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final scheme = Theme.of(context).colorScheme;
    final none = scheme.surface.withAlpha(0);
    final base = M3ETheme.of(context);
    final rail = base.navigationRailTheme.copyWith(
      containerColor: scheme.surface,
      activeIndicatorColor: none,
      activeIconAndLabel: scheme.primary,
      activeLabelColor: scheme.primary,
      activeLabelWeight: FontWeight.w600,
      // The pop reads its spring from the rail theme, in the bar too.
      iconScaleSpring: reduceMotion
          ? const M3ESpring(stiffness: 1e6, damping: 1)
          : selectionSpring,
    );
    if (barLabels.isEmpty) {
      return M3ETheme(
        data: base.copyWith(navigationRailTheme: rail),
        child: child,
      );
    }
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: barLabelMaxScale,
      child: Builder(
        builder: (context) {
          final width = MediaQuery.sizeOf(context).width;
          final size = width < narrowWidth ? 9.0 : 10.0;
          // Label sizes are the worst-case bases at the 1.3x clamp: 9sp fits
          // every shipped label on a 320dp phone, 10sp covers 360dp and
          // wider. The app's text-size preference scales within the clamp.
          final measure = _HermesNavigationBarTheme(labelFontSize: size);
          final fitted = labelWidth(
            barLabels,
            measure.labelStyle(base.typeScale, selected: true),
            MediaQuery.textScalerOf(context),
            width / barLabels.length,
          );
          return M3ETheme(
            data: base.copyWith(
              navigationRailTheme: rail,
              navigationBarTheme: _HermesNavigationBarTheme(
                labelFontSize: size,
                labelWidth: fitted,
              ),
            ),
            child: child,
          );
        },
      ),
    );
  }
}

/// The library bar theme with Hermes' accent and label rules. The bar reads
/// its selected and container colours from methods rather than fields, so
/// they are set by overriding them.
class _HermesNavigationBarTheme extends M3ENavigationBarTheme {
  const _HermesNavigationBarTheme({
    required super.labelFontSize,
    this.labelWidth = 100,
  }) : super(
         labelLineHeight: labelFontSize * 1.2,
         labelLetterSpacing: 0,
         activeLabelWeight: FontWeight.w600,
       );

  /// The label's `wdth` axis value; 100 is the font's normal width.
  final double labelWidth;

  /// [style] narrowed to `wdth` [width]. Only the width axis is set: the
  /// label's FontWeight still drives the font's `wght` axis.
  static TextStyle narrow(TextStyle style, double width) {
    if (width == 100) return style;
    return style.copyWith(fontVariations: [FontVariation('wdth', width)]);
  }

  @override
  Color containerColor(M3EColorScheme scheme) => scheme.surfaceContainer;

  @override
  Color selectedColor(M3EColorScheme scheme) => scheme.primary;

  @override
  Color activeLabelColor(M3EColorScheme scheme) => scheme.primary;

  @override
  TextStyle labelStyle(M3ETypeScale type, {bool selected = false}) =>
      narrow(super.labelStyle(type, selected: selected), labelWidth);
}
