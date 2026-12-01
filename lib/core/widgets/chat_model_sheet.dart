import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../models/context_window.dart';
import '../utils/model_picker_filter.dart';
import 'context_window_ring.dart';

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
/// Top to bottom: title and profile default; the chat's remaining context
/// when [contextWindow] is given; a "Thinking effort" section
/// title over a connected button group (hidden while the search field is
/// focused or holds a query, so the list gets the room); a search bar;
/// provider filter chips with counts; the model list under sticky provider
/// headers; Cancel / Apply. All filter and grouping rules live in
/// [buildModelPickerView].
class ChatModelSheet extends StatefulWidget {
  const ChatModelSheet({
    required this.choices,
    required this.effortOptions,
    required this.initialEffort,
    this.initialChoice,
    this.defaultChoice,
    this.profileDefaultText,
    this.providerChoiceRequired = false,
    this.recents = const [],
    this.contextWindow,
    super.key,
  });

  final List<ModelChoice> choices;
  final List<String> effortOptions;
  final String initialEffort;
  final ModelChoice? initialChoice;

  /// The profile default; badged in the list.
  final ModelChoice? defaultChoice;

  /// "Profile default: …" subtitle under the title.
  final String? profileDefaultText;

  /// The current model id exists under several providers and no provider is
  /// known: Apply stays disabled until a row is tapped.
  final bool providerChoiceRequired;

  /// Recently used models, when the app tracks them. Empty: no pinned group.
  final List<ModelChoice> recents;

  /// The chat's remaining model-window space, shown as a Context row above
  /// the effort control (and, like it, hidden while searching). Null: no
  /// row.
  final ValueListenable<ContextWindowView>? contextWindow;

  /// Height the Context row takes from the controls.
  static const double contextRowHeight = 64;

  static const searchFieldKey = Key('model-sheet-search');
  static const effortGroupKey = Key('model-sheet-effort-group');
  static const clearFiltersKey = Key('model-sheet-clear-filters');
  static const applyKey = Key('model-sheet-apply');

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
  final _effortScroll = ScrollController();
  final _controlsKey = GlobalKey();
  final _effortKeys = <String, GlobalKey>{};

  late ModelChoice? _selected = widget.initialChoice;
  late String _effort = widget.initialEffort;
  String? _provider;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _revealSelectedEffort(animate: false);
      _revealSelectedRow();
    });
  }

  @override
  void dispose() {
    _searchFocus.removeListener(_onFocusChange);
    _searchFocus.dispose();
    _query.dispose();
    _listController.dispose();
    _effortScroll.dispose();
    super.dispose();
  }

  void _onFocusChange() => setState(() {});

  bool get _searching => _searchFocus.hasFocus || _query.text.isNotEmpty;

  GlobalKey _effortKey(String effort) =>
      _effortKeys.putIfAbsent(effort, () => GlobalKey(debugLabel: effort));

  void _revealSelectedEffort({bool animate = true}) {
    final target = _effortKeys[_effort]?.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      alignment: 0.5,
      duration: animate ? HermesSprings.shapeDuration : Duration.zero,
      curve: HermesSprings.shape,
    );
  }

  double _rowExtent(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return math.max(64, 24 + scaler.scale(22) + scaler.scale(18));
  }

  double _headerExtent(BuildContext context) =>
      math.max(40, 20 + MediaQuery.textScalerOf(context).scale(20));

  /// Scrolls the list so the selected row sits just under its pinned
  /// header. Rows and headers have fixed extents, so the offset is exact
  /// even for rows the lazy list has not built yet.
  void _revealSelectedRow() {
    final selected = _selected;
    if (selected == null || !_listController.hasClients || _controlsScroll) {
      return;
    }
    final view = _view(context);
    final row = _rowExtent(context);
    final header = _headerExtent(context);
    var offset = 0.0;
    for (final group in view.groups) {
      final index = group.items.indexWhere(selected.sameAs);
      if (index >= 0) {
        final target = offset + index * row;
        final position = _listController.position;
        if (target + header + row > position.viewportDimension) {
          _listController.jumpTo(math.min(target, position.maxScrollExtent));
        }
        return;
      }
      offset += header + group.items.length * row;
    }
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

  // The same controls and scroll view survive resizing. In compact mode
  // don't scroll the search field away (or jump back to the title) on input.
  bool _controlsScroll = false;

  void _resetListScroll() {
    if (!_listController.hasClients) return;
    final controlsExtent = _controlsScroll
        ? (_controlsKey.currentContext?.size?.height ?? 0)
        : 0.0;
    _listController.jumpTo(
      math.min(controlsExtent, math.max(0, _listController.offset)),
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

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final view = _view(context);
    // Keep the surface behind the navigation area, but keep actions above it.
    // The route already reserves the keyboard inset: don't add it here again.
    final bottom = media.viewInsets.bottom > 0
        ? 0.0
        : math.max(media.padding.bottom, media.systemGestureInsets.bottom);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Leave ~100dp for results after the controls. On short or
              // enlarged-text layouts they scroll with the list instead.
              final compact =
                  constraints.maxHeight <
                  390 +
                      (widget.contextWindow == null
                          ? 0
                          : ChatModelSheet.contextRowHeight) +
                      4 * (media.textScaler.scale(24) - 24);
              _controlsScroll = compact;
              final controls = KeyedSubtree(
                key: _controlsKey,
                child: _buildControls(context, view),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!compact) controls,
                  Expanded(
                    child: CustomScrollView(
                      controller: _listController,
                      keyboardDismissBehavior: compact
                          ? ScrollViewKeyboardDismissBehavior.manual
                          : ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        if (compact) SliverToBoxAdapter(child: controls),
                        if (view.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _buildEmpty(context),
                          )
                        else
                          ..._buildModelSlivers(context, view),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const Divider(height: 1),
        _buildActions(context, bottom),
      ],
    );
  }

  Widget _buildControls(BuildContext context, ModelPickerView view) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.model_and_thinking_for_this_chat,
                style: theme.textTheme.titleLarge,
              ),
              if (widget.profileDefaultText != null) ...[
                const SizedBox(height: 2),
                Text(
                  widget.profileDefaultText!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (widget.providerChoiceRequired) ...[
                const SizedBox(height: 8),
                const Text(
                  'This model is available from multiple providers. Choose a provider to continue.',
                ),
              ],
            ],
          ),
        ),
        AnimatedSize(
          duration: HermesSprings.shapeDuration,
          curve: HermesSprings.shape,
          alignment: Alignment.topCenter,
          child: _searching
              ? const SizedBox(width: double.infinity)
              : widget.contextWindow == null
              ? _buildEffortSection(context)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ValueListenableBuilder<ContextWindowView>(
                      valueListenable: widget.contextWindow!,
                      builder: (context, view, _) =>
                          ContextWindowSummary(view: view),
                    ),
                    _buildEffortSection(context),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SearchBar(
            key: ChatModelSheet.searchFieldKey,
            controller: _query,
            focusNode: _searchFocus,
            hintText: l10n.search_models_count(view.totalCount),
            leading: Icon(Icons.search, color: scheme.onSurfaceVariant),
            trailing: [
              if (_query.text.isNotEmpty)
                IconButton(
                  tooltip: l10n.clear_search,
                  icon: const Icon(Icons.close),
                  onPressed: _clearQuery,
                ),
            ],
            onChanged: _setQuery,
            textInputAction: TextInputAction.search,
          ),
        ),
        _buildChips(context, view),
      ],
    );
  }

  Widget _buildActions(BuildContext context, double bottom) {
    final l10n = context.l10n;
    final selected = _selected;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + bottom),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          const SizedBox(width: 8),
          Flexible(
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
                l10n.apply_to_this_chat,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEffortSection(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The section title is the label: no floating label on a filled
        // field (it straddled the border and was clipped).
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: Text(
            context.l10n.thinking_effort,
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SingleChildScrollView(
          controller: _effortScroll,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: ConnectedButtonGroup<String>(
            key: ChatModelSheet.effortGroupKey,
            semanticsLabel: context.l10n.thinking_effort,
            height: 48,
            selected: _effort,
            buttons: [
              for (final effort in widget.effortOptions)
                ConnectedButton(
                  key: _effortKey(effort),
                  value: effort,
                  label: reasoningEffortShortLabel(context, effort),
                ),
            ],
            onSelected: (effort) {
              setState(() => _effort = effort);
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _revealSelectedEffort(),
              );
            },
          ),
        ),
        const Divider(height: 1),
      ],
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
              Icons.search_off,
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
    final headerExtent = _headerExtent(context);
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
                extent: headerExtent,
                background: Theme.of(context).colorScheme.surfaceContainerLow,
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
      const SliverToBoxAdapter(child: SizedBox(height: 8)),
    ];
  }

  Widget _buildRow(BuildContext context, ModelChoice choice, bool pinned) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final selected = choice.sameAs(_selected);
    final isDefault = choice.sameAs(widget.defaultChoice);
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurface;
    final muted = selected
        ? scheme.onPrimaryContainer.withValues(alpha: 0.8)
        : scheme.onSurfaceVariant;
    final subtitleParts = <String>[
      if (choice.title != choice.model) choice.model,
      if (pinned) choice.providerTitle,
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
          onTap: () => setState(() => _selected = choice),
          child: Semantics(
            selected: selected,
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
                  if (selected) Icon(Icons.check, color: scheme.primary),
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
  });

  final Key key;
  final String title;
  final String? subtitle;
  final int count;
  final double extent;
  final Color background;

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
        child: Row(
          children: [
            Expanded(
              child: Text(
                subtitle == null
                    ? title.toUpperCase()
                    : '${title.toUpperCase()} · $subtitle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            Text(
              '$count',
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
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
      oldDelegate.key != key;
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
