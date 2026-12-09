import 'dart:math' as math;

import 'package:a2ui_core/a2ui_core.dart' show ComponentNode, ResolvedBinding;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/legacy_material.dart';
import '../../theme/hermes_theme.dart';
import '../../widgets/back_gesture_inset.dart';
import 'hermes_charts.dart';
import 'hermes_choice_components.dart';
import 'hermes_content_components.dart';
import 'hermes_data_components.dart';
import 'hermes_diagram.dart';
import 'hermes_image.dart';
import 'hermes_provenance.dart';
import 'hermes_sequence.dart';
import 'hermes_support.dart';
import 'hermes_surface_scope.dart';
import '../../expressive/loading.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Widget builders for the Hermes catalog, by component name.
///
/// The basic catalog's builders are used as they are, apart from those that
/// are restyled once for a chat column: `Card`, `Text` and `List`, and the
/// inputs whose accessibility or motion needed work (`Slider`,
/// `ChoicePicker`, `Tabs`, `TextField`, `Button`, `Row`, `Image`). The Hermes
/// additions (`Metric`, `StatusRow`, `Progress`) are built here. Colours come
/// only from the theme: a payload cannot set one.
final Map<String, ComponentWidgetBuilder> hermesComponentBuilders =
    Map.unmodifiable(_leavingOutIncomplete(_builders));

/// Wraps every builder so that a component whose single child has not
/// arrived yet (a surface still streaming in) is left out, instead of being
/// drawn empty: a button with no label, a card with nothing in it.
Map<String, ComponentWidgetBuilder> _leavingOutIncomplete(
  Map<String, ComponentWidgetBuilder> builders,
) => {
  for (final entry in builders.entries)
    entry.key: (context, node, props, buildChild) {
      for (final key in const ['child', 'trigger', 'content']) {
        if (props.child(key)?.isPlaceholder ?? false) {
          return const SizedBox.shrink();
        }
      }
      return entry.value(context, node, props, buildChild);
    },
};

final Map<String, ComponentWidgetBuilder> _builders = ({
  for (final component in BasicComponents.all)
    // Video and AudioPlayer are not part of the Hermes catalog.
    if (component.name != 'Video' && component.name != 'AudioPlayer')
      component.name: component.builder,
  'Card': _buildCard,
  'Button': _buildButton,
  'Row': _buildRow,
  'Image': buildHermesImage,
  'TextField': _buildTextField,
  'CheckBox': _readOnlyAware('CheckBox'),
  'DateTimeInput': _readOnly(_buildDateTimeInput),
  'ChoicePicker': _readOnly(_buildChoicePicker),
  'Slider': _readOnly(_buildSlider),
  'Tabs': _buildTabs,
  'Text': _buildText,
  'List': _buildList,
  'Metric': _buildMetric,
  'StatusRow': _buildStatusRow,
  'Progress': _buildProgress,
  'Badge': buildHermesBadge,
  'Table': buildHermesTable,
  'BarList': buildHermesBarList,
  'Sparkline': buildHermesSparkline,
  'Chart': buildHermesChart,
  'Diagram': buildHermesDiagram,
  'Sequence': buildHermesSequence,
  'OptionCompare': buildHermesOptionCompare,
  'DecisionCard': buildHermesDecisionCard,
  'CodeBlock': buildHermesCodeBlock,
  'FileRef': buildHermesFileRef,
  'Toggle': buildHermesToggle,
});

/// Basic `Card`. The outermost card of a surface drawn in the chat adds
/// nothing: the chat card around it is the container and has the padding. A
/// card further in is a tonal panel with 12dp padding.
Widget _buildCard(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final child = props.child('child');
  final built = child == null ? const SizedBox.shrink() : buildChild(child);
  final scope = HermesSurfaceScope.maybeOf(context);
  if ((scope?.framed ?? false) && !_InnerCard.isWithin(context)) {
    return _InnerCard(child: built);
  }
  if (scope?.framed ?? false) {
    final theme = Theme.of(context);
    return _InnerCard(
      child: Container(
        padding: const EdgeInsets.all(HermesSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(HermesRadius.md),
        ),
        child: built,
      ),
    );
  }
  return Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: built,
    ),
  );
}

/// Marks the subtree of a surface's outermost `Card`.
class _InnerCard extends InheritedWidget {
  const _InnerCard({required super.child});

  static bool isWithin(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_InnerCard>() != null;

  @override
  bool updateShouldNotify(_InnerCard oldWidget) => false;
}

/// Basic `Row`, except a row made only of `Metric`s (they sit side by side
/// at equal widths and wrap onto further lines when the card is narrow) or
/// only of `Badge`s (they wrap at their own widths).
Widget _buildRow(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final children = props
      .children('children')
      .where((child) => !child.isPlaceholder)
      .toList();
  // Badges keep their own width and wrap; an equal share each would cut
  // their words short.
  if (children.isNotEmpty && children.every((child) => child.type == 'Badge')) {
    return Wrap(
      spacing: HermesSpacing.sm,
      runSpacing: HermesSpacing.sm,
      children: [
        for (final child in children)
          KeyedSubtree(
            key: NodeKey(child.instanceId),
            child: buildChild(child),
          ),
      ],
    );
  }
  if (children.length < 2 || children.any((child) => child.type != 'Metric')) {
    return BasicComponents.row.builder(context, node, props, buildChild);
  }
  return LayoutBuilder(
    builder: (context, constraints) {
      const gap = HermesSpacing.sm;
      const minTile = 132.0;
      if (!constraints.hasBoundedWidth) {
        return BasicComponents.row.builder(context, node, props, buildChild);
      }
      final width = constraints.maxWidth;
      final fit = ((width + gap) / (minTile + gap)).floor().clamp(
        1,
        children.length,
      );
      // Fill whole lines: four tiles in a three-wide card read better 2 + 2.
      final lines = (children.length / fit).ceil();
      final perLine = (children.length / lines).ceil();
      final tile = (width - gap * (perLine - 1)) / perLine;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children)
            KeyedSubtree(
              key: NodeKey(child.instanceId),
              child: SizedBox(
                width: tile.floorToDouble(),
                child: buildChild(child),
              ),
            ),
        ],
      );
    },
  );
}

/// A basic input that takes no touch or focus on a read-only surface (an
/// answered or closed form), and shows the value it holds.
/// Basic `DateTimeInput`, announced as a button: the field opens a picker
/// and is not typed into, so a screen reader reads its label, the date and
/// time it shows, and a double tap that opens the picker. Read-only (an
/// answered or closed form) it is plain text with no action.
Widget _buildDateTimeInput(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final built = BasicComponents.all
      .firstWhere((component) => component.name == 'DateTimeInput')
      .builder(context, node, props, buildChild);
  if (HermesSurfaceScope.readOnlyOf(context)) return built;
  return Semantics(button: true, child: built);
}

ComponentWidgetBuilder _readOnlyAware(String name) => _readOnly(
  BasicComponents.all.firstWhere((component) => component.name == name).builder,
);

ComponentWidgetBuilder _readOnly(ComponentWidgetBuilder builder) =>
    (context, node, props, buildChild) {
      final built = builder(context, node, props, buildChild);
      if (HermesSurfaceScope.inertOf(context)) return _inertControl(built);
      return HermesSurfaceScope.readOnlyOf(context)
          ? IgnorePointer(child: ExcludeFocus(child: built))
          : built;
    };

/// A basic input on a surface that is still streaming (surface-streaming
/// SS8): it takes no touch or focus, is announced as disabled, and is drawn
/// at the M3 disabled content opacity, 38% (m3.material.io, "States":
/// disabled content `onSurface` at 0.38). The basic catalog builds these
/// inputs without an `enabled` switch, so the opacity stands in for it.
Widget _inertControl(Widget child) => Semantics(
  enabled: false,
  child: IgnorePointer(
    child: ExcludeFocus(child: Opacity(opacity: 0.38, child: child)),
  ),
);

/// Basic `ChoicePicker`, drawn by the basic catalog, inside a group that a
/// screen reader announces by the picker's label: the options are read as
/// the group's members instead of the label floating loose in the card.
Widget _buildChoicePicker(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final label = _nonEmpty(props.string('label'));
  if (label == null) {
    return BasicComponents.choicePicker.builder(
      context,
      node,
      props,
      buildChild,
    );
  }
  final picker = BasicComponents.choicePicker.builder(
    context,
    node,
    ComponentProps({...props, 'label': const ResolvedBinding<Object?>(null)}),
    buildChild,
  );
  return Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The same heading the basic catalog draws; the group carries it.
        ExcludeSemantics(
          child: Text(label, style: Theme.of(context).textTheme.titleSmall),
        ),
        picker,
      ],
    ),
  );
}

/// Basic `Slider` as the basic catalog lays it out (label and value above
/// the track, then a check's message), except that a screen reader hears
/// the slider by its label with the value it shows, not a percentage of
/// the range under the value as its name. The track has no value bubble:
/// the value is always written beside the label.
Widget _buildSlider(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final min = hermesSafeNumber(props.number('min')) ?? 0;
  final max = math.max(min, hermesSafeNumber(props.number('max')) ?? 100);
  final range = max - min;
  final steps = switch (props.number('steps')) {
    final double n when n.isFinite && n >= 1 && range > 0 => n.floor(),
    _ => null,
  };
  final divisions =
      steps ??
      (range > 1 && range <= 1000 && (range - range.round()).abs() < 1e-9
          ? range.round()
          : null);
  final raw = props.number('value') ?? min;
  final value = raw.isFinite ? raw.clamp(min, max).toDouble() : min;
  String text(double of) => ComponentProps.asString(of)!;
  double snap(double moved) {
    final stepped = steps != null
        ? min + range * ((moved - min) / range * steps).round() / steps
        : divisions != null
        ? min + (moved - min).round()
        : moved;
    return stepped.clamp(min, max).toDouble();
  }

  final binding = props.writable('value');
  final error = props.validationErrors.firstOrNull;
  final hint = [
    for (final result in props.validationResults)
      if (result.severity == 'warning' || result.severity == 'info')
        ?result.message,
  ].firstOrNull;
  final label = props.string('label') ?? '';
  return LimitedBox(
    maxWidth: MediaQuery.maybeSizeOf(context)?.width ?? 400,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
              Text(text(value), style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        MergeSemantics(
          child: Semantics(
            label: label,
            // A swipe in from the screen edge stays the back gesture (G4).
            child: BackGestureInset(
              child: Slider(
                key: const Key('surface-slider'),
                value: value,
                min: min,
                max: max,
                divisions: divisions,
                semanticFormatterCallback: (moved) => text(snap(moved)),
                onChanged: binding == null || range <= 0
                    ? null
                    : (moved) {
                        final snapped = snap(moved);
                        try {
                          binding.set(
                            snapped == snapped.roundToDouble() &&
                                    snapped.abs() < _twoTo53
                                ? snapped.toInt()
                                : snapped,
                          );
                        } catch (_) {
                          // The data model refused it: the slider stays put.
                        }
                      },
              ),
            ),
          ),
        ),
        if (error != null)
          Text(
            error,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          )
        else if (hint != null)
          Text(hint, style: theme.textTheme.bodySmall),
      ],
    ),
  );
}

/// 2^53, above which a double does not hold every whole number.
const double _twoTo53 = 9007199254740992;

/// Basic `Tabs` as the basic catalog draws it (a scrollable header above
/// the selected tab's child, the first until another is chosen), except
/// that under reduced motion the indicator jumps to the chosen tab instead
/// of sliding there: the tab controller is given no animation time.
Widget _buildTabs(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final tabs = [
    for (final item in props.list('tabs'))
      if (item is Map<String, Object?>)
        (
          title: ComponentProps.asString(item['title']) ?? '',
          child: switch (item['child']) {
            final ComponentNode<ComponentImplementation> child => child,
            _ => null,
          },
        ),
  ];
  if (tabs.isEmpty) return const SizedBox.shrink();
  return DefaultTabController(
    length: tabs.length,
    animationDuration: hermesReducedMotion(context) ? Duration.zero : null,
    child: Builder(
      builder: (context) {
        final controller = DefaultTabController.of(context);
        final selected = ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final child = tabs[controller.index].child;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: child == null ? null : buildChild(child),
            );
          },
        );
        return LayoutBuilder(
          builder: (context, constraints) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: constraints.hasBoundedWidth
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.start,
            spacing: 8,
            children: [
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [for (final tab in tabs) Tab(text: tab.title)],
              ),
              Flexible(
                flex: constraints.hasBoundedHeight ? 1 : 0,
                fit: FlexFit.tight,
                child: selected,
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Basic `TextField` with its label above the field instead of floating on
/// the field's top edge, and room above and below so neighbouring fields do
/// not touch. The field itself takes the app's input decoration theme. On a
/// read-only surface it shows its value and takes no input.
Widget _buildTextField(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final label = _nonEmpty(props.string('label'));
  final readOnly = HermesSurfaceScope.readOnlyOf(context);
  final inert = HermesSurfaceScope.inertOf(context);
  final field = BasicComponents.textField.builder(
    context,
    node,
    label == null
        ? props
        : ComponentProps({
            ...props,
            'label': const ResolvedBinding<Object?>(null),
          }),
    buildChild,
  );
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: HermesSpacing.xs),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        Semantics(
          label: label,
          readOnly: readOnly && !inert ? true : null,
          child: inert
              ? _inertControl(field)
              : readOnly
              ? IgnorePointer(child: ExcludeFocus(child: field))
              : field,
        ),
      ],
    ),
  );
}

/// Basic `Button`, except that one whose action goes to the gateway is
/// disabled while the card says actions cannot be sent: another action is on
/// its way, Hermes has not replied to the last one, or the surface is closed.
/// A button that only runs a function on the device stays as it is.
Widget _buildButton(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  // surface-streaming SS8: on a card still streaming every button is
  // disabled, including one that only runs a function on the device.
  if (!HermesSurfaceScope.inertOf(context) &&
      (HermesSurfaceScope.actionsEnabledOf(context) ||
          !hermesIsEventAction(node, 'action'))) {
    return BasicComponents.button.builder(context, node, props, buildChild);
  }
  final child = props.child('child');
  final label = child == null ? const SizedBox.shrink() : buildChild(child);
  return switch (props.string('variant')) {
    'primary' => FilledButton(onPressed: null, child: label),
    'borderless' => TextButton(onPressed: null, child: label),
    _ => OutlinedButton(onPressed: null, child: label),
  };
}

/// Whether the payload gave [node]'s property [key] an action that is sent
/// to the gateway (an `event`), not a function run on the device.
bool hermesIsEventAction(
  ComponentNode<ComponentImplementation> node,
  String key,
) {
  final raw = node.context?.componentModel.properties[key];
  if (raw is! Map) return false;
  return raw['event'] is Map || raw['name'] is String;
}

/// Basic `Text` with headings stepped down for a chat column: the stock
/// builder maps `#` to headlineLarge, which shouts next to body text.
Widget _buildText(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final text = theme.textTheme;
  final tuned = text.copyWith(
    headlineLarge: text.titleLarge,
    headlineMedium: text.titleLarge,
    headlineSmall: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    titleLarge: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    titleMedium: text.titleSmall,
  );
  return Theme(
    data: theme.copyWith(textTheme: tuned),
    // a2ui's Text reads the bundled Material theme: carry the tuning over.
    child: LegacyMaterialBridge(
      localizations: false,
      child: Builder(
        builder: (inner) =>
            BasicComponents.text.builder(inner, node, props, buildChild),
      ),
    ),
  );
}

/// Basic `List`. A vertical list is laid out like a `Column`, so a surface
/// never has a vertical scroll area inside the transcript; a horizontal one
/// keeps the stock sideways scroll.
///
/// A list bound to data can be any length, so its children are not all
/// built at once: the first [HermesLimits.listPage] are, a "Show more"
/// control builds the next page, and nothing past
/// [HermesLimits.listItems] is ever built.
Widget _buildList(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final children = props.children('children');
  if (children.length <= HermesLimits.listPage) {
    return _listOf(props, context, node, buildChild);
  }
  return _PagedList(
    key: NodeKey(node.instanceId),
    node: node,
    props: props,
    buildChild: buildChild,
  );
}

Widget _listOf(
  ComponentProps props,
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ChildWidgetBuilder buildChild,
) => props.string('direction') == 'horizontal'
    ? BasicComponents.list.builder(context, node, props, buildChild)
    : BasicComponents.column.builder(context, node, props, buildChild);

class _PagedList extends StatefulWidget {
  const _PagedList({
    required this.node,
    required this.props,
    required this.buildChild,
    super.key,
  });

  final ComponentNode<ComponentImplementation> node;
  final ComponentProps props;
  final ChildWidgetBuilder buildChild;

  @override
  State<_PagedList> createState() => _PagedListState();
}

class _PagedListState extends State<_PagedList> {
  int _shown = HermesLimits.listPage;

  @override
  Widget build(BuildContext context) {
    final all = widget.props.children('children');
    final most = all.length > HermesLimits.listItems
        ? HermesLimits.listItems
        : all.length;
    final shown = _shown > most ? most : _shown;
    final list = _listOf(
      ComponentProps({...widget.props, 'children': all.sublist(0, shown)}),
      context,
      widget.node,
      widget.buildChild,
    );
    if (shown >= most) return list;
    final next = most - shown < HermesLimits.listPage
        ? most - shown
        : HermesLimits.listPage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        list,
        TextButton(
          key: const Key('surface-list-more'),
          onPressed: () => setState(() => _shown = shown + next),
          child: Text(context.l10n.surface_list_more(next)),
        ),
      ],
    );
  }
}

/// One headline number with its label: label, value, optional delta with a
/// direction arrow, optional caption, and the source chip (catalog 1.1).
Widget _buildMetric(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final tokens = HermesTokens.of(context);
  final l10n = context.l10n;
  final label = props.string('label') ?? '';
  final value = props.string('value') ?? '';
  final delta = _nonEmpty(props.string('delta'));
  final caption = _nonEmpty(props.string('caption'));
  final (IconData? arrow, String? trendWord) = switch (props.string('trend')) {
    'up' => (HermesIcons.arrowUpward, l10n.surface_a11y_trend_up),
    'down' => (HermesIcons.arrowDownward, l10n.surface_a11y_trend_down),
    'flat' => (HermesIcons.arrowForward, l10n.surface_a11y_trend_flat),
    _ => (null, null),
  };
  final note = HermesSourceNote.of(props);
  final spoken = [
    '$label: $value',
    if (delta != null || trendWord != null) [?delta, ?trendWord].join(' '),
    ?caption,
    note.spokenLabel(context),
  ].join(', ');
  return Semantics(
    container: true,
    label: spoken,
    child: ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(HermesSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(HermesRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: tokens.muted),
            ),
            const SizedBox(height: HermesSpacing.xs),
            Text(value, style: theme.textTheme.titleLarge),
            if (delta != null || arrow != null) ...[
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (arrow != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Icon(
                        arrow,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (delta != null)
                    Flexible(
                      child: Text(
                        delta,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ],
            if (caption != null) ...[
              const SizedBox(height: 2),
              Text(
                caption,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: tokens.muted,
                ),
              ),
            ],
            const SizedBox(height: HermesSpacing.sm),
            HermesSourceChip(note),
          ],
        ),
      ),
    ),
  );
}

/// One line of state: a status mark, a label and an optional detail.
Widget _buildStatusRow(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final tokens = HermesTokens.of(context);
  final l10n = context.l10n;
  final status = props.string('status') ?? 'pending';
  final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  final (Widget mark, Color textColor, String word) = switch (status) {
    'ok' => (
      Icon(HermesIcons.checkCircleFill, size: 20, color: tokens.success),
      theme.colorScheme.onSurface,
      l10n.surface_a11y_status_ok,
    ),
    'warning' => (
      Icon(HermesIcons.warningAmber, size: 20, color: tokens.warning),
      theme.colorScheme.onSurface,
      l10n.surface_a11y_status_warning,
    ),
    'error' => (
      Icon(HermesIcons.errorFill, size: 20, color: tokens.danger),
      tokens.danger,
      l10n.surface_a11y_status_error,
    ),
    'info' => (
      Icon(HermesIcons.info, size: 20, color: theme.colorScheme.primary),
      theme.colorScheme.onSurface,
      l10n.surface_a11y_status_info,
    ),
    'running' => (
      still
          ? Icon(HermesIcons.sync, size: 20, color: tokens.running)
          : Padding(
              padding: const EdgeInsets.all(3),
              child: ExpressiveLoadingIndicator(
                contained: false,
                color: tokens.running,
              ),
            ),
      theme.colorScheme.onSurface,
      l10n.surface_a11y_status_running,
    ),
    _ => (
      Icon(HermesIcons.radioButtonUnchecked, size: 20, color: tokens.muted),
      tokens.muted,
      l10n.surface_a11y_status_pending,
    ),
  };
  final label = props.string('label') ?? '';
  final detail = _nonEmpty(props.string('detail'));
  return Semantics(
    container: true,
    label: [label, word, ?detail].join(', '),
    child: ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox.square(dimension: 20, child: mark),
            const SizedBox(width: HermesSpacing.md),
            Expanded(
              child: Text(
                label,
                key: const Key('surface-status-row-label'),
                maxLines: HermesSurfaceScope.rowTextLines(context),
                overflow: HermesSurfaceScope.rowTextOverflow(context),
                style: theme.textTheme.bodyMedium?.copyWith(color: textColor),
              ),
            ),
            if (detail != null) ...[
              const SizedBox(width: HermesSpacing.sm),
              Flexible(
                child: Text(
                  detail,
                  textAlign: TextAlign.end,
                  maxLines: HermesSurfaceScope.rowTextLines(context),
                  overflow: HermesSurfaceScope.rowTextOverflow(context),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.muted,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// A progress bar from 0 to `max` (default 100). Without a `value` it shows
/// activity with no known amount.
Widget _buildProgress(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final tokens = HermesTokens.of(context);
  final l10n = context.l10n;
  final max = switch (hermesNumber(props['max'])) {
    final double max when max > 0 => max,
    _ => 100.0,
  };
  final raw = hermesNumber(props['value']);
  final fraction = raw == null ? null : (raw / max).clamp(0.0, 1.0).toDouble();
  final label = _nonEmpty(props.string('label'));
  final percent = fraction == null ? null : '${(fraction * 100).round()}%';
  final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  final muted = theme.textTheme.labelMedium?.copyWith(color: tokens.muted);
  return Semantics(
    container: true,
    label: label,
    value: percent ?? l10n.surface_a11y_progress_unknown,
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null || percent != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label ?? '',
                      maxLines: HermesSurfaceScope.rowTextLines(context),
                      overflow: HermesSurfaceScope.rowTextOverflow(context),
                      style: muted,
                    ),
                  ),
                  if (percent != null) Text(percent, style: muted),
                ],
              ),
            ),
          // With reduced motion an unknown amount is an empty, still bar.
          LinearProgressIndicator(value: fraction ?? (still ? 0 : null)),
        ],
      ),
    ),
  );
}

String? _nonEmpty(String? value) =>
    value == null || value.trim().isEmpty ? null : value;
