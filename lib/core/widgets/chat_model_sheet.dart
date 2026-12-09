import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../models/gemini_routes.dart';
import '../models/context_window.dart';
import '../utils/model_picker_filter.dart';
import '../utils/model_routes.dart';
import 'context_window_ring.dart';
import 'measure_size.dart';
import 'route_labels.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// What the model sheet returns on Apply.
@immutable
class ChatModelSelection {
  const ChatModelSelection({
    required this.choice,
    required this.reasoningEffort,
  });

  final ModelChoice choice;
  final String reasoningEffort;
}

/// Short label for one reasoning effort level.
String reasoningEffortShortLabel(BuildContext context, String effort) {
  final l10n = context.l10n;
  return switch (effort) {
    'none' => l10n.reasoning_off,
    'minimal' => l10n.reasoning_minimal,
    'low' => l10n.reasoning_low,
    'medium' => l10n.reasoning_medium,
    'high' => l10n.reasoning_high,
    'xhigh' => l10n.extra_high,
    'max' => l10n.reasoning_max,
    'ultra' => l10n.reasoning_ultra,
    _ => effort,
  };
}

/// The per-chat model and thinking-effort sheet.
///
/// One scroll: the title, the chat's remaining context (a chip, only once
/// Hermes reports it) and the profile default scroll away; the search bar
/// and provider filter chips with counts pin above the model list, whose
/// sticky provider headers stack under them. The action bar holds the
/// thinking-effort menu, Cancel and Apply. All filter and grouping rules
/// live in [buildModelPickerView].
class ChatModelSheet extends StatefulWidget {
  const ChatModelSheet({
    required this.choices,
    required this.effortOptions,
    required this.initialEffort,
    this.initialChoice,
    this.defaultChoice,
    this.profileDefaultModel,
    this.profileDefaultProvider,
    this.providerChoiceRequired = false,
    this.recents = const [],
    this.contextWindow,
    this.routes = const {},
    super.key,
  });

  final List<ModelChoice> choices;
  final List<String> effortOptions;
  final String initialEffort;
  final ModelChoice? initialChoice;

  /// The profile default; badged in the list.
  final ModelChoice? defaultChoice;

  /// The profile's default model, shown on one line as "Default: …" under
  /// the title. Null: no line.
  final String? profileDefaultModel;

  /// The profile default's provider. When given, tapping the default line
  /// toggles "· via `provider`".
  final String? profileDefaultProvider;

  /// The current model id exists under several providers and no provider is
  /// known: Apply stays disabled until a row is tapped.
  final bool providerChoiceRequired;

  /// Recently used models, when the app tracks them. Empty: no pinned group.
  final List<ModelChoice> recents;

  /// The chat's remaining model-window space, shown as a chip on the title
  /// row once the gateway reports it. Null or unreported: no chip.
  final ValueListenable<ContextWindowView>? contextWindow;

  /// Route facts per provider slug: billing labels on the group header and
  /// a metered route's budget line under it (gemini-chat-routes).
  final Map<String, ModelRouteInfo> routes;

  static const searchFieldKey = Key('model-sheet-search');

  /// The thinking-effort menu button in the action bar.
  static const effortGroupKey = Key('model-sheet-effort-group');
  static const clearFiltersKey = Key('model-sheet-clear-filters');
  static const applyKey = Key('model-sheet-apply');
  static const profileDefaultKey = Key('model-sheet-profile-default');

  static Future<ChatModelSelection?> show(
    BuildContext context, {
    required WidgetBuilder builder,
  }) {
    final navigator = Navigator.of(context);
    final l10n = MaterialLocalizations.of(context);
    return navigator.push(
      _ChatModelSheetRoute(
        builder: builder,
        capturedThemes: InheritedTheme.capture(
          from: context,
          to: navigator.context,
        ),
        barrierLabel: l10n.scrimLabel,
        barrierOnTapHint: l10n.scrimOnTapHint(l10n.bottomSheetLabel),
        modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
      ),
    );
  }

  static Key rowKey(ModelChoice choice) =>
      ValueKey<String>('model-row-${choice.key}');
  static Key chipKey(String? provider) =>
      ValueKey<String>('model-chip-${provider ?? '__all__'}');
  static Key headerKey(String groupId) =>
      ValueKey<String>('model-group-$groupId');

  /// The budget line under a metered provider's header.
  static Key budgetLineKey(String groupId) =>
      ValueKey<String>('model-group-budget-$groupId');

  /// One level in the thinking-effort menu.
  static Key effortKey(String effort) =>
      ValueKey<String>('model-sheet-effort-$effort');

  @override
  State<ChatModelSheet> createState() => _ChatModelSheetState();
}

class _ChatModelSheetRoute extends ModalBottomSheetRoute<ChatModelSelection> {
  _ChatModelSheetRoute({
    required super.builder,
    super.capturedThemes,
    super.barrierLabel,
    super.barrierOnTapHint,
    super.modalBarrierColor,
  }) : super(isScrollControlled: true, showDragHandle: true, useSafeArea: true);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    // Pad the route, not the child of BottomSheet: its Material and drag
    // handle must stay below the top safe area, and the scrim stays edge to edge.
    return Padding(
      padding: EdgeInsets.only(
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: super.buildPage(context, animation, secondaryAnimation),
    );
  }
}

class _ChatModelSheetState extends State<ChatModelSheet> {
  final _query = TextEditingController();
  final _searchFocus = FocusNode();
  final _listController = ScrollController();
  final _titleKey = GlobalKey();
  // Keeps the search field's state (focus, IME) when it moves between the
  // pinned and the scrolling sliver.
  final _searchKey = GlobalKey();

  late ModelChoice? _selected = widget.initialChoice;
  late String _effort = widget.initialEffort;
  String? _provider;
  bool _showDefaultRoute = false;

  // Laid-out heights of the title block and the search header, reported
  // after each frame they change.
  double _titleExtent = 0;
  double? _searchExtent;

  // Whether the last layout pinned the search header.
  bool _pinSearch = true;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _revealSelectedRow();
    });
  }

  @override
  void dispose() {
    _searchFocus.removeListener(_onFocusChange);
    _searchFocus.dispose();
    _query.dispose();
    _listController.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {});
    if (!_searchFocus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _revealSearch();
    });
  }

  bool get _searching => _searchFocus.hasFocus || _query.text.isNotEmpty;

  double _rowExtent(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return math.max(64, 24 + scaler.scale(22) + scaler.scale(18));
  }

  double _headerExtent(BuildContext context) =>
      math.max(40, 20 + MediaQuery.textScalerOf(context).scale(20));

  /// The budget line a metered group's header adds under its title.
  double _budgetLineExtent(BuildContext context) =>
      4 + MediaQuery.textScalerOf(context).scale(16);

  ModelRouteInfo? _routeOf(ModelGroup group) =>
      group.provider == null ? null : widget.routes[group.provider];

  double _groupHeaderExtent(BuildContext context, ModelGroup group) =>
      _headerExtent(context) +
      (_routeOf(group)?.budget == null ? 0 : _budgetLineExtent(context));

  double _searchBarHeight(BuildContext context) =>
      math.max(48, 16 + MediaQuery.textScalerOf(context).scale(24));

  /// The search header's height before its first layout: padding, the
  /// search bar and one row of chips at the current text scale.
  double _estimatedSearchExtent(BuildContext context) =>
      14 +
      _searchBarHeight(context) +
      math.max(48, 16 + MediaQuery.textScalerOf(context).scale(20));

  /// The laid-out height of [key]'s box, or 0 before layout.
  double _extentOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size.height : 0;
  }

  /// Scrolls the list so the selected row sits just under its pinned
  /// header. Rows and headers have fixed extents, so the offset is exact
  /// even for rows the lazy list has not built yet.
  void _revealSelectedRow() {
    final selected = _selected;
    if (selected == null || !_listController.hasClients) return;
    final view = _view(context);
    final row = _rowExtent(context);
    final title = _extentOf(_titleKey);
    final search = _extentOf(_searchKey);
    var offset = 0.0;
    for (final group in view.groups) {
      final header = _groupHeaderExtent(context, group);
      final index = group.items.indexWhere(selected.sameAs);
      if (index >= 0) {
        final target = offset + index * row;
        final position = _listController.position;
        if (title + search + target + header + row >
            position.viewportDimension) {
          // The title scrolls away; so does the search header when it
          // does not pin.
          final skipped = title + (_pinSearch ? 0 : search);
          _listController.jumpTo(
            math.min(skipped + target, position.maxScrollExtent),
          );
        }
        return;
      }
      offset += header + group.items.length * row;
    }
  }

  /// Brings the search header to the top of the sheet (the title scrolls
  /// away) when the field takes focus. Further down the list it stays put.
  void _revealSearch() {
    if (!_listController.hasClients) return;
    final position = _listController.position;
    final target = math.min(_extentOf(_titleKey), position.maxScrollExtent);
    if (position.pixels >= target) return;
    _listController.animateTo(
      target,
      duration: HermesSprings.shapeDuration,
      curve: HermesSprings.shape,
    );
  }

  ModelPickerView _view(BuildContext context) => buildModelPickerView(
    choices: widget.choices,
    query: _query.text,
    provider: _provider,
    defaultChoice: widget.defaultChoice,
    recents: widget.recents,
    allLabel: context.l10n.filter_all,
    pinnedLabel: context.l10n.recent_and_default,
  );

  /// New results start at the top, right under the search header: never
  /// scroll past it, and don't bring the title back if it is already gone.
  void _resetListScroll() {
    if (!_listController.hasClients) return;
    _listController.jumpTo(
      math.min(_extentOf(_titleKey), math.max(0, _listController.offset)),
    );
  }

  void _setQuery(String value) {
    setState(() {});
    _resetListScroll();
  }

  void _clearQuery() {
    _query.clear();
    setState(() {});
    _resetListScroll();
  }

  void _clearFilters() {
    _query.clear();
    setState(() => _provider = null);
    _resetListScroll();
  }

  void _setProvider(String? provider) {
    setState(() => _provider = provider);
    _resetListScroll();
  }

  void _onTitleSize(Size size) {
    if ((size.height - _titleExtent).abs() < 0.5) return;
    setState(() => _titleExtent = size.height);
  }

  void _onSearchSize(Size size) {
    final current = _searchExtent;
    if (current != null && (size.height - current).abs() < 0.5) return;
    setState(() => _searchExtent = size.height);
  }

  bool _dismissKeyboardOnDrag(ScrollUpdateNotification notification) {
    if (_pinSearch &&
        notification.dragDetails != null &&
        _searchFocus.hasFocus) {
      _searchFocus.unfocus();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final view = _view(context);
    // Keep the surface behind the navigation area, but keep actions above it.
    // The route already reserves the keyboard inset: don't add it here again.
    final bottom = media.viewInsets.bottom > 0
        ? 0.0
        : math.max(media.padding.bottom, media.systemGestureInsets.bottom);
    final searchExtent = _searchExtent ?? _estimatedSearchExtent(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Pin search and chips while a provider header and a full row
              // still fit under them. On short or enlarged-text layouts (or
              // with the keyboard up) they scroll with the list instead.
              final pinned =
                  searchExtent + _headerExtent(context) + _rowExtent(context) <=
                  constraints.maxHeight;
              _pinSearch = pinned;
              final search = KeyedSubtree(
                key: _searchKey,
                child: MeasureSize(
                  onChange: _onSearchSize,
                  child: _buildSearchHeader(context, view, pinned: pinned),
                ),
              );
              // Dismiss the keyboard on drag only while search is pinned.
              // Handled here, not with keyboardDismissBehavior: ScrollView
              // builds a different tree for onDrag, so flipping it rebuilds
              // the Scrollable and briefly attaches the controller twice.
              return NotificationListener<ScrollUpdateNotification>(
                onNotification: _dismissKeyboardOnDrag,
                child: CustomScrollView(
                  controller: _listController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.manual,
                  slivers: [
                    SliverToBoxAdapter(
                      child: KeyedSubtree(
                        key: _titleKey,
                        child: MeasureSize(
                          onChange: _onTitleSize,
                          child: _buildTitle(context),
                        ),
                      ),
                    ),
                    if (pinned)
                      PinnedHeaderSliver(child: search)
                    else
                      SliverToBoxAdapter(child: search),
                    if (view.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildEmpty(context),
                      )
                    else
                      ..._buildModelSlivers(context, view),
                    _buildScrollRoom(),
                  ],
                ),
              );
            },
          ),
        ),
        const Divider(height: 1),
        _buildActions(context, bottom),
      ],
    );
  }

  /// Trailing space. While searching it keeps enough scroll room for the
  /// title to stay scrolled away, so a short result list doesn't pull the
  /// search field back down under the user's thumb.
  Widget _buildScrollRoom() => SliverLayoutBuilder(
    builder: (context, constraints) {
      final room = _searching
          ? constraints.viewportMainAxisExtent +
                _titleExtent -
                constraints.precedingScrollExtent
          : 0.0;
      return SliverToBoxAdapter(child: SizedBox(height: math.max(8, room)));
    },
  );

  Widget _buildTitle(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final contextWindow = widget.contextWindow;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.model_for_this_chat,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                // The chip keeps its natural width (capped) so the title
                // gets the rest of the row.
                if (contextWindow != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.45,
                    ),
                    child: ValueListenableBuilder<ContextWindowView>(
                      valueListenable: contextWindow,
                      builder: (context, view, _) => Padding(
                        padding: view.status == ContextWindowStatus.unavailable
                            ? EdgeInsets.zero
                            : const EdgeInsetsDirectional.only(start: 12),
                        child: ContextWindowChip(view: view),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (widget.profileDefaultModel != null) _buildProfileDefault(context),
          if (widget.providerChoiceRequired) ...[
            const SizedBox(height: 8),
            const Text(
              'This model is available from multiple providers. Choose a provider to continue.',
            ),
          ],
        ],
      ),
    );
  }

  /// "Default: `model`" on one line; when the provider is known, a tap
  /// toggles the full route ("· via `provider`").
  Widget _buildProfileDefault(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final provider = widget.profileDefaultProvider?.trim() ?? '';
    final expanded = _showDefaultRoute && provider.isNotEmpty;
    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: l10n.model_sheet_default(widget.profileDefaultModel!)),
          if (expanded)
            TextSpan(text: ' · ${l10n.model_sheet_default_via(provider)}'),
        ],
      ),
      maxLines: expanded ? null : 1,
      overflow: expanded ? null : TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    );
    if (provider.isEmpty) {
      return Padding(padding: const EdgeInsets.only(top: 2), child: text);
    }
    return Semantics(
      button: true,
      expanded: expanded,
      child: InkWell(
        key: ChatModelSheet.profileDefaultKey,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        onTap: () => setState(() => _showDefaultRoute = !_showDefaultRoute),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Flexible(child: text),
              const SizedBox(width: 4),
              Icon(
                expanded ? HermesIcons.expandLess : HermesIcons.chevronRight,
                size: 18,
                color: scheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The search bar and provider chips. Pinned, it shows a hairline once
  /// the title has scrolled away under it.
  Widget _buildSearchHeader(
    BuildContext context,
    ModelPickerView view, {
    required bool pinned,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final searchHeight = _searchBarHeight(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: SearchBar(
            key: ChatModelSheet.searchFieldKey,
            controller: _query,
            focusNode: _searchFocus,
            constraints: BoxConstraints(
              minHeight: searchHeight,
              maxHeight: searchHeight,
            ),
            hintText: l10n.search_models_count(view.totalCount),
            leading: Icon(HermesIcons.search, color: scheme.onSurfaceVariant),
            trailing: [
              if (_query.text.isNotEmpty)
                IconButton(
                  tooltip: l10n.clear_search,
                  icon: const Icon(HermesIcons.close),
                  onPressed: _clearQuery,
                ),
            ],
            onChanged: _setQuery,
            textInputAction: TextInputAction.search,
            // No top padding: revealing the caret must not scroll the title
            // back out from under the pinned header.
            scrollPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          ),
        ),
        _buildChips(context, view),
        const SizedBox(height: 4),
      ],
    );
    return ListenableBuilder(
      listenable: _listController,
      builder: (context, child) {
        final stuck =
            pinned &&
            _titleExtent > 0 &&
            // While a rebuilt list attaches, the controller can briefly
            // hold two positions: read the newest one, never `offset`.
            _listController.hasClients &&
            _listController.positions.last.pixels >= _titleExtent - 0.5;
        return Container(
          color: scheme.surfaceContainerLow,
          foregroundDecoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: stuck ? scheme.outlineVariant : Colors.transparent,
              ),
            ),
          ),
          child: child,
        );
      },
      child: content,
    );
  }

  Widget _buildActions(BuildContext context, double bottom) {
    final l10n = context.l10n;
    final selected = _selected;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 8, 12, 8 + bottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Cancel and Apply keep their natural width (capped for large
          // text); the effort menu takes what is left.
          final buttonMax = constraints.maxWidth * 0.35;
          return Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: widget.effortOptions.isEmpty
                      ? null
                      : _buildEffortMenu(context),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: buttonMax),
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    l10n.cancel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: buttonMax),
                child: FilledButton(
                  key: ChatModelSheet.applyKey,
                  // Read the selection at tap time, not build time: a
                  // row tap followed at once by Apply must apply the
                  // row even before the sheet rebuilds.
                  onPressed: selected == null
                      ? null
                      : () => Navigator.pop(
                          context,
                          ChatModelSelection(
                            choice: _selected ?? selected,
                            reasoningEffort: _effort,
                          ),
                        ),
                  child: Text(
                    l10n.model_sheet_apply,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// "Thinking  `level` ▾": an outlined pill that opens the effort levels
  /// as a radio menu.
  Widget _buildEffortMenu(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final value = reasoningEffortShortLabel(context, _effort);
    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerHigh),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(3),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(ExpressiveMenuSurface.radius),
            ),
          ),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: 12),
        ),
      ),
      menuChildren: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Semantics(
            header: true,
            child: Text(
              l10n.thinking_effort,
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        for (final effort in widget.effortOptions)
          RadioMenuButton<String>(
            key: ChatModelSheet.effortKey(effort),
            value: effort,
            groupValue: _effort,
            onChanged: (value) {
              if (value != null) setState(() => _effort = value);
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 24),
              child: Text(reasoningEffortShortLabel(context, effort)),
            ),
          ),
      ],
      builder: (context, controller, _) {
        final open = controller.isOpen;
        return OutlinedButton(
          key: ChatModelSheet.effortGroupKey,
          onPressed: () => open ? controller.close() : controller.open(),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
            foregroundColor: scheme.onSurface,
            backgroundColor: open ? scheme.primaryContainer : null,
            side: BorderSide(
              color: open ? Colors.transparent : scheme.outlineVariant,
            ),
            shape: const StadiumBorder(),
          ),
          child: Semantics(
            label: '${l10n.thinking_effort}: $value',
            expanded: open,
            child: ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final labelStyle = theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w400,
                  );
                  final valueStyle = theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  );
                  // When space is short the level wins: drop the
                  // "Thinking" label rather than truncate both.
                  final painter = TextPainter(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: l10n.model_sheet_thinking,
                          style: labelStyle,
                        ),
                        TextSpan(text: value, style: valueStyle),
                      ],
                    ),
                    textScaler: MediaQuery.textScalerOf(context),
                    textDirection: Directionality.of(context),
                    maxLines: 1,
                  )..layout();
                  final showLabel =
                      painter.width + 6 + 20 <= constraints.maxWidth;
                  painter.dispose();
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showLabel) ...[
                        Text(l10n.model_sheet_thinking, style: labelStyle),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: valueStyle,
                        ),
                      ),
                      Icon(
                        open
                            ? HermesIcons.arrowDropUp
                            : HermesIcons.arrowDropDown,
                        size: 20,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChips(BuildContext context, ModelPickerView view) {
    final theme = Theme.of(context);
    // A handful of providers: a plain scrolling row (not a lazy list) so
    // every chip exists and can be scrolled to.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final filter in view.filters) ...[
            if (!filter.isAll) const SizedBox(width: 8),
            _buildChip(theme, filter),
          ],
        ],
      ),
    );
  }

  Widget _buildChip(ThemeData theme, ModelProviderFilter filter) {
    final selected = filter.provider == _provider;
    // A chip with no matches stays visible (so the row of providers does
    // not jump while typing) but cannot be chosen.
    final enabled = filter.count > 0;
    return FilterChip(
      key: ChatModelSheet.chipKey(filter.provider),
      selected: selected,
      showCheckmark: true,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(filter.label),
          const SizedBox(width: 6),
          Text(
            '${filter.count}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      onSelected: enabled ? (_) => _setProvider(filter.provider) : null,
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final query = _query.text.trim();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              HermesIcons.searchOff,
              size: 32,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              query.isEmpty
                  ? l10n.no_models_match_filters
                  : l10n.no_models_match_query(query),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: ChatModelSheet.clearFiltersKey,
              onPressed: _clearFilters,
              child: Text(l10n.clear_filters),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildModelSlivers(BuildContext context, ModelPickerView view) {
    final rowExtent = _rowExtent(context);
    final l10n = context.l10n;
    return [
      for (final group in view.groups)
        SliverMainAxisGroup(
          key: ValueKey<String>('model-group-sliver-${group.id}'),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _GroupHeaderDelegate(
                key: ChatModelSheet.headerKey(group.id),
                title: group.title,
                subtitle:
                    group.provider != null && group.title != group.provider
                    ? group.provider
                    : null,
                count: group.items.length,
                extent: _groupHeaderExtent(context, group),
                background: Theme.of(context).colorScheme.surfaceContainerLow,
                labels: _routeOf(group)?.labels ?? const [],
                budgetKey: ChatModelSheet.budgetLineKey(group.id),
                budgetLine: switch (_routeOf(group)?.budget) {
                  null => null,
                  final budget when budget.stopped =>
                    l10n.gemini_budget_reached,
                  final budget => l10n.model_sheet_budget_line(
                    formatUsd(context, budget.spentUsd),
                    formatUsd(context, budget.monthlyUsd),
                  ),
                },
                budgetReached: _routeOf(group)?.budget?.stopped ?? false,
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              sliver: SliverFixedExtentList.builder(
                itemExtent: rowExtent,
                itemCount: group.items.length,
                itemBuilder: (context, index) =>
                    _buildRow(context, group.items[index], group.pinned),
              ),
            ),
          ],
        ),
    ];
  }

  Widget _buildRow(BuildContext context, ModelChoice choice, bool pinned) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final selected = choice.sameAs(_selected);
    final isDefault = choice.sameAs(widget.defaultChoice);
    final available = choice.available;
    // A row that cannot be used yet reads quieter but keeps text roles (no
    // alpha blend), so its reason still meets 4.5:1.
    final fg = selected
        ? scheme.onPrimaryContainer
        : available
        ? scheme.onSurface
        : scheme.onSurfaceVariant;
    final muted = selected
        ? scheme.onPrimaryContainer.withValues(alpha: 0.8)
        : scheme.onSurfaceVariant;
    final reason = choice.unavailableReason?.trim() ?? '';
    final subtitleParts = <String>[
      if (!available && reason.isNotEmpty)
        localizedRouteReason(l10n, reason)
      else ...[
        if (choice.title != choice.model) choice.model,
        if (pinned) choice.providerTitle,
      ],
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        key: ChatModelSheet.rowKey(choice),
        color: selected ? scheme.primaryContainer : Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // A row that cannot be used yet is not selectable.
          onTap: available ? () => setState(() => _selected = choice) : null,
          child: Semantics(
            selected: selected,
            enabled: available,
            inMutuallyExclusiveGroup: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  _ProviderAvatar(provider: choice.provider),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          choice.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (subtitleParts.isNotEmpty || isDefault)
                          Row(
                            children: [
                              if (subtitleParts.isNotEmpty)
                                Flexible(
                                  child: Text(
                                    subtitleParts.join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: muted,
                                    ),
                                  ),
                                ),
                              if (isDefault) ...[
                                if (subtitleParts.isNotEmpty)
                                  const SizedBox(width: 6),
                                _Badge(label: l10n.model_default_badge),
                              ],
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (selected)
                    Icon(HermesIcons.check, color: scheme.primary)
                  else if (!available)
                    Icon(HermesIcons.block, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupHeaderDelegate extends SliverPersistentHeaderDelegate {
  _GroupHeaderDelegate({
    required this.key,
    required this.title,
    required this.count,
    required this.extent,
    required this.background,
    this.subtitle,
    this.labels = const [],
    this.budgetLine,
    this.budgetKey,
    this.budgetReached = false,
  });

  final Key key;
  final String title;
  final String? subtitle;
  final int count;
  final double extent;
  final Color background;

  /// The route's billing labels, as text pills after the title.
  final List<RouteLabel> labels;

  /// This month's estimate against the budget (or "Budget reached"), one
  /// line under the title.
  final String? budgetLine;
  final Key? budgetKey;
  final bool budgetReached;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.labelMedium?.copyWith(
      color: scheme.primary,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.3,
    );
    return Container(
      key: key,
      color: background,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      alignment: Alignment.bottomLeft,
      child: Semantics(
        header: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          subtitle == null
                              ? title.toUpperCase()
                              : '${title.toUpperCase()} · $subtitle',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style,
                        ),
                      ),
                      for (final label in labels) ...[
                        const SizedBox(width: 6),
                        RouteLabelChip(label: label, dense: true),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$count',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (budgetLine != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  budgetLine!,
                  key: budgetKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: budgetReached
                        ? scheme.error
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_GroupHeaderDelegate oldDelegate) =>
      oldDelegate.title != title ||
      oldDelegate.subtitle != subtitle ||
      oldDelegate.count != count ||
      oldDelegate.extent != extent ||
      oldDelegate.background != background ||
      oldDelegate.key != key ||
      !listEquals(oldDelegate.labels, labels) ||
      oldDelegate.budgetLine != budgetLine ||
      oldDelegate.budgetReached != budgetReached;
}

/// A rounded-square provider monogram; tone picked from the scheme by slug
/// so each provider keeps one color.
class _ProviderAvatar extends StatelessWidget {
  const _ProviderAvatar({required this.provider});

  final String provider;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tones = <(Color, Color)>[
      (scheme.secondaryContainer, scheme.onSecondaryContainer),
      (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    ];
    final hash = provider.codeUnits.fold<int>(
      0,
      (a, b) => (a * 31 + b) & 0xFFFF,
    );
    final (bg, fg) = tones[hash % tones.length];
    final letters = provider
        .split(RegExp(r'[^A-Za-z0-9]+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          letters.isEmpty ? '?' : letters,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: fg,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
