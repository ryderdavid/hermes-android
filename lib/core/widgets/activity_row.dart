import 'package:material_ui/material_ui.dart';

import '../expressive/loading.dart';
import '../l10n/l10n.dart';
import '../models/gateway_activity.dart';
import '../models/gateway_insight.dart';
import '../theme/hermes_theme.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The broad kind of a tool, which picks a row's icon and a group's label.
enum ActivityKind { command, read, edit, search, web, browser, code, other }

ActivityKind activityKindOf(String toolName) {
  final name = toolName.toLowerCase();
  switch (name) {
    case 'terminal':
    case 'shell':
    case 'execute':
      return ActivityKind.command;
    case 'read_file':
    case 'read':
      return ActivityKind.read;
    case 'write_file':
    case 'write':
    case 'patch':
      return ActivityKind.edit;
    case 'search_files':
    case 'search':
    case 'session_search':
      return ActivityKind.search;
    case 'web_search':
    case 'web_extract':
    case 'google_search':
      return ActivityKind.web;
    case 'execute_code':
      return ActivityKind.code;
  }
  if (name.startsWith('browser')) return ActivityKind.browser;
  return ActivityKind.other;
}

/// The leading glyph of a single tool call: its action's icon when the
/// action is known (the gateway's allowlisted category, or a tool whose action
/// is unambiguous), else the tool-class icon of [activityIconFor].
IconData activityIconForCall(GatewayToolActivity activity) =>
    actionCategoryIcon(activity.effectiveActionCategory) ??
    activityIconFor(activity.name);

/// The icon allowlist for gateway action categories. `other` and an absent
/// category have none, so the row keeps its tool-class icon.
IconData? actionCategoryIcon(ToolActionCategory? category) =>
    switch (category) {
      ToolActionCategory.readSkill => HermesIcons.menuBook,
      ToolActionCategory.inspectImage => HermesIcons.imageSearch,
      ToolActionCategory.search => HermesIcons.manageSearch,
      ToolActionCategory.fileBug => HermesIcons.bugReport,
      ToolActionCategory.command => HermesIcons.terminal,
      ToolActionCategory.read => HermesIcons.description,
      ToolActionCategory.edit => HermesIcons.editNote,
      ToolActionCategory.web => HermesIcons.travelExplore,
      ToolActionCategory.browser => HermesIcons.public,
      ToolActionCategory.code => HermesIcons.code,
      ToolActionCategory.other || null => null,
    };

/// A tool's friendly, localized name ("Terminal", "Read skill"), shown in
/// muted parentheses after a call's purpose. Tools without one read as their
/// raw name in words; the exact identifier stays in the detail sheet.
String friendlyToolName(BuildContext context, String toolName) {
  final l10n = context.l10n;
  final name = toolName.toLowerCase();
  if (name.startsWith('browser')) return l10n.tool_name_browser;
  return switch (name) {
    'terminal' || 'shell' || 'execute' => l10n.tool_name_terminal,
    'read_file' || 'read' => l10n.tool_name_read_file,
    'write_file' || 'write' => l10n.tool_name_write_file,
    'patch' => l10n.tool_name_edit_file,
    'search_files' || 'search' => l10n.tool_name_search_files,
    'session_search' => l10n.tool_name_session_search,
    'web_search' || 'google_search' => l10n.tool_name_web_search,
    'web_extract' => l10n.tool_name_web_page,
    'execute_code' => l10n.tool_name_code,
    'skill_view' => l10n.tool_name_read_skill,
    'vision_analyze' => l10n.tool_name_inspect_image,
    _ => GatewayToolActivity.displayNameOf(toolName),
  };
}

/// Tools whose raw name misdescribes the action (`skill_view` opens a saved
/// runbook to read, it does not run or merely "view" a skill), so even a
/// row without a gateway purpose uses the friendly name.
const _renamedTools = {'skill_view', 'vision_analyze'};

/// A call's purpose as the row shows it: the gateway's wording with its first
/// letter capitalized, in the past tense once the call is done (hmy-gz1l.1),
/// or `null` when the gateway sent none.
String? activityPurposeLine(GatewayToolActivity activity) {
  final purpose = activity.rowPurpose;
  if (purpose == null || purpose.isEmpty) return null;
  return purpose[0].toUpperCase() + purpose.substring(1);
}

IconData activityIconFor(String toolName) => switch (activityKindOf(toolName)) {
  ActivityKind.command => HermesIcons.terminal,
  ActivityKind.read => HermesIcons.description,
  ActivityKind.edit => HermesIcons.editNote,
  ActivityKind.search => HermesIcons.manageSearch,
  ActivityKind.web => HermesIcons.travelExplore,
  ActivityKind.browser => HermesIcons.public,
  ActivityKind.code => HermesIcons.code,
  ActivityKind.other => HermesIcons.build,
};

const IconData activityReasoningIcon = HermesIcons.psychology;

/// The leading icon of a gateway notice, shared by its chat row and its
/// detail sheet. A review uses Material's rounded `fact_check` glyph in
/// place of the 💾 the gateway writes into the text (see
/// [GatewayNotice.displayText]).
IconData gatewayNoticeIcon(GatewayNoticeKind kind) => switch (kind) {
  GatewayNoticeKind.review => HermesIcons.factCheck,
  GatewayNoticeKind.background => HermesIcons.taskAlt,
  GatewayNoticeKind.route => HermesIcons.altRoute,
};

/// Tools whose summary is already a sentence about what the call does
/// ("running the test suite"). Every other summary is the thing the call acts
/// on (a path, a query), which only reads as a sentence after the tool name.
const _sentenceSummaryTools = {
  'terminal',
  'execute_code',
  'browser_exec',
  'delegate_task',
  'clarify',
};

/// What a tool call did, in one plain line, without its state, phrased
/// from its arguments: the line of a row whose gateway sent no purpose.
/// [toolName] replaces the raw name in words (see [friendlyToolName]).
String activitySummaryLine(GatewayToolActivity activity, {String? toolName}) {
  final name = toolName ?? activity.displayName;
  final summary = activity.summary;
  if (summary == null || summary.isEmpty) return name;
  if (!_sentenceSummaryTools.contains(activity.name.toLowerCase())) {
    return '$name: $summary';
  }
  return summary[0].toUpperCase() + summary.substring(1);
}

/// The plain line of a single call's row, as a screen reader and the detail
/// sheet read it: `<purpose> (<friendly tool>)` when the gateway sent a
/// purpose, else the argument-phrased [activitySummaryLine].
String activityRowLine(BuildContext context, GatewayToolActivity activity) {
  final friendly = friendlyToolName(context, activity.name);
  final purpose = activityPurposeLine(activity);
  if (purpose != null) {
    return '$purpose ${context.l10n.activity_tool_suffix(friendly)}';
  }
  return activitySummaryLine(
    activity,
    toolName: _renamedTools.contains(activity.name.toLowerCase())
        ? friendly
        : null,
  );
}

/// The label of a row that stands for [count] calls to [toolName].
String activityGroupLabel(BuildContext context, String toolName, int count) {
  final l10n = context.l10n;
  return switch (activityKindOf(toolName)) {
    ActivityKind.command => l10n.activity_group_commands(count),
    ActivityKind.read => l10n.activity_group_files_read(count),
    ActivityKind.edit => l10n.activity_group_files_edited(count),
    ActivityKind.search ||
    ActivityKind.web => l10n.activity_group_searches(count),
    _ => l10n.activity_group_generic(
      GatewayToolActivity.displayNameOf(toolName),
      count,
    ),
  };
}

enum ActivityRowState { running, completed, failed }

const _activityRowPadding = EdgeInsets.fromLTRB(28, 0, 24, 0);

/// A transient status at the end of the chat while Hermes summarizes context.
class CompactionStatusRow extends StatelessWidget {
  const CompactionStatusRow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = context.l10n.summarizing_conversation;
    return Semantics(
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      label: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: ActivityRow.minHeight),
        child: Padding(
          padding: _activityRowPadding,
          child: Row(
            children: [
              if (MediaQuery.disableAnimationsOf(context))
                Icon(
                  HermesIcons.autoStories,
                  size: 20,
                  color: theme.colorScheme.primary,
                )
              else
                const ExpressiveLoadingIndicator(size: 20, contained: false),
              const SizedBox(width: HermesSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One line of agent activity in the chat: a tool call, a block of reasoning,
/// or a run of calls to the same tool.
///
/// The row has a fixed height at the default text size and never expands in
/// place, so adding or updating one does not move the rows above it: 40dp
/// ([toolMinHeight]) for tool calls, groups of calls and Hermes review
/// notices, which sit edge to edge in a turn, and 48dp ([minHeight]) for
/// reasoning, background-task notices and other rows. Each row stays its own full-width tap target, so compact rows
/// abut without overlapping hit regions; a compact row is a deliberate
/// 40dp target, not a 48dp one. Rows grow with larger text. Tapping it
/// calls [onTap], which the chat uses to open the detail sheet.
class ActivityRow extends StatelessWidget {
  /// A row built from explicit parts. Prefer the named constructors.
  const ActivityRow({
    required this.icon,
    required this.label,
    required this.kindLabel,
    this.state = ActivityRowState.completed,
    this.onTap,
    super.key,
  }) : activity = null,
       _groupCount = null,
       _reasoning = false,
       _compactNotice = false;

  /// A single tool call.
  const ActivityRow.tool({
    required GatewayToolActivity this.activity,
    this.onTap,
    super.key,
  }) : _groupCount = null,
       _reasoning = false,
       _compactNotice = false,
       icon = null,
       label = null,
       kindLabel = null,
       state = ActivityRowState.completed;

  /// A block of reasoning. [headline] is its first usable line, or `null` to
  /// show the generic "Thinking".
  const ActivityRow.reasoning({
    String? headline,
    bool running = false,
    this.onTap,
    super.key,
  }) : activity = null,
       _groupCount = null,
       _reasoning = true,
       _compactNotice = false,
       icon = null,
       label = headline,
       kindLabel = null,
       state = running ? ActivityRowState.running : ActivityRowState.completed;

  /// A run of [count] successful calls to the tool named like [first].
  const ActivityRow.group({
    required GatewayToolActivity first,
    required int count,
    this.onTap,
    super.key,
  }) : activity = first,
       _groupCount = count,
       _reasoning = false,
       _compactNotice = false,
       icon = null,
       label = null,
       kindLabel = null,
       state = ActivityRowState.completed;

  /// A gateway notice (Hermes review / background completion) as one line:
  /// title plus the notice's display text, ellipsized. Tapping opens the
  /// detail sheet. A Hermes review (memory or self-improvement) lands among
  /// a turn's tool rows, so it uses their compact 40dp height; a
  /// background-task notice keeps 48dp.
  ActivityRow.notice({required GatewayNotice notice, this.onTap, super.key})
    : activity = null,
      _groupCount = null,
      _reasoning = false,
      _compactNotice = notice.kind == GatewayNoticeKind.review,
      icon = gatewayNoticeIcon(notice.kind),
      // A route note is one line of its own, with no title.
      label = notice.kind == GatewayNoticeKind.route
          ? notice.displayText.replaceAll('\n', ' ')
          : '${notice.title} — ${notice.displayText.replaceAll('\n', ' ')}',
      kindLabel = null,
      state = ActivityRowState.completed;

  /// The minimum height of reasoning, background-notice and other rows.
  static const double minHeight = 48;

  /// The minimum height of a tool-call, tool-group or Hermes review row.
  static const double toolMinHeight = 40;

  /// Whether this is a tool-call or tool-group row.
  bool get isToolRow => activity != null;

  /// Whether this row uses the compact tool-row height: tool calls, groups
  /// of calls and Hermes review notices.
  bool get isCompact => isToolRow || _compactNotice;

  final IconData? icon;
  final String? label;

  /// The kind of activity, announced before the label by a screen reader.
  final String? kindLabel;
  final ActivityRowState state;
  final VoidCallback? onTap;

  /// The call a tool row shows, or the first call of a group row.
  final GatewayToolActivity? activity;
  final int? _groupCount;
  final bool _reasoning;
  final bool _compactNotice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final activity = this.activity;

    final IconData rowIcon;
    final String rowKind;
    final String summary;
    // The muted "(Terminal)" after a gateway purpose, or null.
    String? toolSuffix;
    var rowState = state;
    if (_reasoning) {
      rowIcon = activityReasoningIcon;
      rowKind = l10n.reasoning;
      summary = label ?? l10n.activity_thinking;
    } else if (activity != null && _groupCount != null) {
      rowIcon = activityIconFor(activity.name);
      rowKind = activity.displayName;
      summary = activityGroupLabel(context, activity.name, _groupCount);
    } else if (activity != null) {
      rowIcon = activityIconForCall(activity);
      final friendly = friendlyToolName(context, activity.name);
      final purpose = activityPurposeLine(activity);
      if (purpose != null) {
        rowKind = friendly;
        summary = purpose;
        toolSuffix = l10n.activity_tool_suffix(friendly);
      } else {
        rowKind = _renamedTools.contains(activity.name.toLowerCase())
            ? friendly
            : activity.displayName;
        summary = activityRowLine(context, activity);
      }
      rowState = activity.isFailed
          ? ActivityRowState.failed
          : activity.isTerminal
          ? ActivityRowState.completed
          : ActivityRowState.running;
    } else {
      rowIcon = icon ?? HermesIcons.build;
      rowKind = kindLabel ?? '';
      summary = label ?? '';
    }

    final failed = rowState == ActivityRowState.failed;
    final running = rowState == ActivityRowState.running;
    // Stopped by the owner: said so, without the colour of a failure.
    final stopped = !failed && !running && (activity?.stopped ?? false);
    final text = failed
        ? l10n.activity_failed_label(summary)
        : stopped
        ? l10n.activity_stopped_label(summary)
        : summary;
    final color = failed
        ? tokens.danger
        : running
        ? theme.colorScheme.onSurface
        : tokens.muted;
    final stateLabel = stopped
        ? l10n.thread_state_stopped
        : switch (rowState) {
            ActivityRowState.running => l10n.activity_state_running,
            ActivityRowState.completed => l10n.activity_state_completed,
            ActivityRowState.failed => l10n.activity_state_failed,
          };

    return Semantics(
      container: true,
      button: true,
      excludeSemantics: true,
      // A gateway purpose leads, then the tool it used; otherwise the kind
      // of activity is announced before the line.
      label: toolSuffix != null
          ? [summary, rowKind, stateLabel].join(', ')
          : [
              if (rowKind.isNotEmpty && rowKind != summary) rowKind,
              summary,
              stateLabel,
            ].join(', '),
      onTap: onTap,
      onTapHint: onTap == null ? null : l10n.activity_show_details,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: isCompact ? toolMinHeight : minHeight,
          ),
          child: Padding(
            padding: _activityRowPadding,
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 20,
                  child: running && isToolRow
                      ? _RunningToolIcon(icon: rowIcon, color: color)
                      : running
                      ? const Padding(
                          padding: EdgeInsets.all(3),
                          child: ExpressiveLoadingIndicator(contained: false),
                        )
                      : Icon(
                          failed ? HermesIcons.error : rowIcon,
                          size: 20,
                          color: color,
                        ),
                ),
                const SizedBox(width: HermesSpacing.md),
                Expanded(
                  child: toolSuffix == null
                      ? Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: color,
                          ),
                        )
                      : Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: text),
                              TextSpan(
                                text: ' $toolSuffix',
                                style: TextStyle(color: tokens.muted),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: color,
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
}

/// Keeps the tool recognizable while running, including with reduced motion.
class _RunningToolIcon extends StatelessWidget {
  const _RunningToolIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final glyph = Icon(icon, size: 20, color: color);
    return MediaQuery.disableAnimationsOf(context)
        ? glyph
        : _ToolIconPulse(child: glyph);
  }
}

class _ToolIconPulse extends StatefulWidget {
  const _ToolIconPulse({required this.child});

  final Widget child;

  @override
  State<_ToolIconPulse> createState() => _ToolIconPulseState();
}

class _ToolIconPulseState extends State<_ToolIconPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);
  late final Animation<double> _opacity = _controller
      .drive(CurveTween(curve: Curves.easeInOut))
      .drive(Tween<double>(begin: 1, end: 0.45));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _opacity, child: widget.child);
}
