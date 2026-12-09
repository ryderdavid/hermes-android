/// The Hermes Android navigation shell.
///
/// Replaces drawer-hidden navigation with the validated top-level structure
/// Home / Projects / Activity / More, so every capability is one tap away.
/// Adapts to a bottom bar on phones and a side rail on tablets/foldables.
/// See `docs/ANDROID_DAILY_DRIVER_ROADMAP.md`.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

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

  /// Selected glyph: the same shape in Phosphor fill. NavigationBar and
  /// NavigationRail swap to it with their own selection animation.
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
typedef HermesPaneBuilder =
    Widget Function(BuildContext context, HermesDestination destination);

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

  /// Counts selection changes; the selected icon springs only after the
  /// first one, and the count keys the spring so it restarts every time.
  int _selections = 0;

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
      _selections++;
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

  Widget? _badge(HermesDestination destination) {
    final count = widget.badges[destination] ?? 0;
    if (count <= 0) return null;
    final text = count > HermesShell.maxBadgeCount
        ? '${HermesShell.maxBadgeCount}+'
        : '$count';
    return Badge(label: Text(text));
  }

  Widget _icon(HermesDestination destination, {required bool selected}) {
    Widget icon = Icon(selected ? destination.selectedIcon : destination.icon);
    if (selected && _selections > 0) {
      icon = HermesSelectionSpring(
        key: ValueKey('spring-${destination.name}-$_selections'),
        child: icon,
      );
    }
    final badge = _badge(destination);
    if (badge == null) return icon;
    return Badge(label: (badge as Badge).label, child: icon);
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
            NavigationRail(
              selectedIndex: _current.index,
              onDestinationSelected: (index) =>
                  _select(HermesDestination.values[index]),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final destination in HermesDestination.values)
                  NavigationRailDestination(
                    icon: _icon(destination, selected: false),
                    selectedIcon: _icon(destination, selected: true),
                    label: Text(destination.label(context.l10n)),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: tokens.border),
            Expanded(child: pane),
          ],
        ),
      );
    }

    final screenWidth = MediaQuery.sizeOf(context).width;
    final labelSize = screenWidth < 360 ? 9.0 : 10.0;
    TextStyle labelStyle(Set<WidgetState> states) {
      final base = Theme.of(
        context,
      ).navigationBarTheme.labelTextStyle?.resolve(states);
      return (base ?? const TextStyle()).copyWith(fontSize: labelSize);
    }

    final labelWidth = _barLabelWidth(
      context,
      labelStyle(const {}),
      screenWidth / HermesDestination.values.length,
    );

    return Scaffold(
      backgroundColor: tokens.surface,
      body: pane,
      floatingActionButton: widget.floatingActionButton,
      // Label sizes are the worst-case bases: the NavigationBar clamps its
      // label text scaling at 1.3x internally (Flutter keeps the visual
      // hierarchy), so 9sp fits every shipped label on a 320dp phone even at
      // the clamp, and 10sp covers 360dp and wider. The app's 1.15x/1.30x
      // text-size preference still scales the labels within that clamp.
      bottomNavigationBar: NavigationBarTheme(
        // Merge into the app's bar theme: a bare NavigationBarThemeData here
        // would drop its indicator, icon and colour settings.
        data: Theme.of(context).navigationBarTheme.copyWith(
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => _withLabelWidth(labelStyle(states), labelWidth),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _current.index,
          onDestinationSelected: (index) =>
              _select(HermesDestination.values[index]),
          destinations: [
            for (final destination in HermesDestination.values)
              NavigationDestination(
                icon: _icon(destination, selected: false),
                selectedIcon: _icon(destination, selected: true),
                label: destination.label(context.l10n),
              ),
          ],
        ),
      ),
    );
  }
}

/// The NavigationBar's own cap on label text scaling.
const double _barLabelMaxScale = 1.3;

/// The `wdth` axis value (100 = normal) that lets every bar label fit
/// [slot] at [style], or 100 when they already fit.
///
/// Google Sans Flex runs wider than Roboto, so a long translation can wrap
/// at large text sizes on a narrow phone. Rather than shrink the text, the
/// labels narrow along the font's width axis, only as far as needed and
/// never past 75.
double _barLabelWidth(BuildContext context, TextStyle style, double slot) {
  final labels = [
    for (final destination in HermesDestination.values)
      destination.label(context.l10n),
  ];
  final scaler = MediaQuery.textScalerOf(
    context,
  ).clamp(maxScaleFactor: _barLabelMaxScale);
  bool fits(double width) {
    final narrowed = _withLabelWidth(style, width);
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

/// [style] at the `wdth` axis value [width]. The weight goes in as `wght`
/// too, because an explicit variation list replaces Flutter's FontWeight
/// mapping onto the variable font.
TextStyle _withLabelWidth(TextStyle style, double width) {
  if (width == 100) return style;
  final weight = (style.fontWeight ?? FontWeight.w400).value.toDouble();
  return style.copyWith(
    fontVariations: [
      FontVariation('wght', weight),
      FontVariation('wdth', width),
    ],
  );
}

/// The tap response on a newly selected navigation destination: its icon
/// springs from [from] to full size with a small overshoot, on the M3E fast
/// spatial spring (damping ratio 0.6, stiffness 800). It plays once when
/// first built, and not at all when the platform asks to reduce animations.
class HermesSelectionSpring extends StatefulWidget {
  static const double from = 0.85;
  static final SpringDescription spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 800,
    ratio: 0.6,
  );

  final Widget child;

  const HermesSelectionSpring({required this.child, super.key});

  @override
  State<HermesSelectionSpring> createState() => _HermesSelectionSpringState();
}

class _HermesSelectionSpringState extends State<HermesSelectionSpring>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _controller.value = HermesSelectionSpring.from;
    _controller.animateWith(
      SpringSimulation(
        HermesSelectionSpring.spring,
        HermesSelectionSpring.from,
        1,
        0,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) =>
          Transform.scale(scale: _controller.value, child: child),
      child: widget.child,
    );
  }
}
