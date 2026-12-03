import 'package:flutter/material.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../models/approval_card_record.dart';
import '../models/gateway_approval.dart';
import '../services/approval_card_controller.dart';
import '../theme/hermes_theme.dart';
import 'approval_code_slot.dart';

/// Builds the code area for a command; see [buildApprovalCodeView].
typedef ApprovalCodeBuilder = Widget Function(String source);

/// An approval request drawn inline in the chat transcript, in the place it
/// arrived: directly below the tool call that asked (hmy-ksqj.1, design D1,
/// D2, D5; hmy-yxf8 action hierarchy).
///
/// It shows who asked (the tool, and the thread when a thread did), the
/// gateway's description, the complete command and the gateway's choices as
/// a 2×2 grid: Deny and Approve once paired on the first row, the broader
/// grants (For this session, Always allow) quieter on the second. Every
/// offered choice commits with one explicit tap while [phase] is live; the
/// card answers nothing on its own and has no Dismiss.
///
/// Once the gateway acknowledges a choice (or ends the request) the card
/// stays where it is, de-emphasised (outlined, no fill), and an outcome chip
/// replaces the buttons. A card that was already decided when it was built
/// (a reopened chat) is drawn compact, with Show command to bring the
/// command back. The wording describes permission only, never execution.
///
/// A card restored from device history has no [command]: it shows the
/// summary it kept (language and line count) and never offers controls.
class TerminalApprovalCard extends StatefulWidget {
  const TerminalApprovalCard({
    super.key,
    required this.record,
    required this.phase,
    required this.onChoose,
    this.command,
    this.sending,
    this.error,
    this.codeBuilder,
  });

  final ApprovalCardRecord record;

  /// The command exactly as received, or `null` for a restored card.
  final String? command;
  final ApprovalCardPhase phase;
  final GatewayApprovalChoice? sending;
  final String? error;
  final ValueChanged<GatewayApprovalChoice> onChoose;

  /// Overrides the code area (tests); defaults to [buildApprovalCodeView].
  final ApprovalCodeBuilder? codeBuilder;

  static const slotKey = Key('approval-decision-slot');
  static const outcomeKey = Key('approval-outcome');
  static const decidedByKey = Key('approval-decided-by');
  static const errorKey = Key('approval-error');
  static const threadKey = Key('approval-thread');
  static const summaryKey = Key('approval-summary');
  static const cardOnlyKey = Key('approval-card-only');
  static const showCommandKey = Key('approval-show-command');
  static const surfaceKey = Key('approval-card-surface');

  static Key choiceKey(GatewayApprovalChoice choice) =>
      Key('approval-${choice.wireValue}');

  /// Height of the first row (Deny, Approve once) and of the second row
  /// (the broader grants).
  static const double primaryRowHeight = 48;
  static const double secondaryRowHeight = 44;

  @override
  State<TerminalApprovalCard> createState() => _TerminalApprovalCardState();
}

class _TerminalApprovalCardState extends State<TerminalApprovalCard> {
  /// Whether the description and command are shown. A card decided before
  /// it was built starts compact; one decided here keeps what the user just
  /// read in place.
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = _showsControls(widget.phase);
  }

  static bool _showsControls(ApprovalCardPhase phase) =>
      phase == ApprovalCardPhase.live || phase == ApprovalCardPhase.sending;

  bool get _live => widget.phase == ApprovalCardPhase.live;

  @override
  void didUpdateWidget(TerminalApprovalCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A card that becomes answerable again (a reconnect re-delivered it)
    // shows everything the decision needs.
    if (_showsControls(widget.phase) && !_expanded) _expanded = true;
  }

  void _tap(GatewayApprovalChoice choice) {
    if (!_live) return;
    widget.onChoose(choice);
  }

  String _label(GatewayApprovalChoice choice) {
    final l10n = context.l10n;
    return switch (choice) {
      GatewayApprovalChoice.once => l10n.approval_action_approve_once,
      GatewayApprovalChoice.session => l10n.approval_action_session,
      GatewayApprovalChoice.always => l10n.always_allow,
      GatewayApprovalChoice.deny => l10n.deny,
    };
  }

  String _outcomeText(ApprovalOutcome? outcome) {
    final l10n = context.l10n;
    return switch (outcome) {
      ApprovalOutcome.once => l10n.approval_outcome_once,
      ApprovalOutcome.session => l10n.approval_outcome_session,
      ApprovalOutcome.always => l10n.approval_outcome_always,
      ApprovalOutcome.deny => l10n.approval_outcome_deny,
      ApprovalOutcome.expired => l10n.approval_outcome_expired,
      ApprovalOutcome.withdrawn => l10n.approval_outcome_withdrawn,
      ApprovalOutcome.resolvedElsewhere => l10n.approval_outcome_resolved,
      ApprovalOutcome.unknown => l10n.approval_outcome_unknown,
      null => l10n.approval_card_inactive,
    };
  }

  Widget _button(GatewayApprovalChoice choice) {
    final scheme = Theme.of(context).colorScheme;
    final onPressed = _live ? () => _tap(choice) : null;
    final label = _label(choice);
    final child = Semantics(
      label: label,
      excludeSemantics: true,
      button: true,
      enabled: _live,
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    final key = TerminalApprovalCard.choiceKey(choice);
    const padding = EdgeInsets.symmetric(horizontal: 12);
    return switch (choice) {
      // The direct pair: Deny outlined, Approve once filled.
      GatewayApprovalChoice.deny => OutlinedButton(
        key: key,
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(
            TerminalApprovalCard.primaryRowHeight,
          ),
          padding: padding,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
        ),
        child: child,
      ),
      GatewayApprovalChoice.once => FilledButton(
        key: key,
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(
            TerminalApprovalCard.primaryRowHeight,
          ),
          padding: padding,
        ),
        child: child,
      ),
      // The broader grants: tonal and a step quieter.
      GatewayApprovalChoice.session ||
      GatewayApprovalChoice.always => FilledButton(
        key: key,
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(
            TerminalApprovalCard.secondaryRowHeight,
          ),
          padding: padding,
          backgroundColor: scheme.surfaceContainerHighest,
          foregroundColor: scheme.onSurface,
        ),
        child: child,
      ),
    };
  }

  /// Deny and Approve once on the first row, the broader grants on the
  /// second; a row with one offered choice gives it the full width.
  Widget _actions(List<GatewayApprovalChoice> choices) {
    final first = [
      for (final choice in const [
        GatewayApprovalChoice.deny,
        GatewayApprovalChoice.once,
      ])
        if (choices.contains(choice)) choice,
    ];
    final second = [
      for (final choice in const [
        GatewayApprovalChoice.session,
        GatewayApprovalChoice.always,
      ])
        if (choices.contains(choice)) choice,
    ];
    Widget row(List<GatewayApprovalChoice> items) => Row(
      children: [
        for (final (i, choice) in items.indexed) ...[
          if (i > 0) const SizedBox(width: HermesSpacing.sm),
          Expanded(child: _button(choice)),
        ],
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (first.isNotEmpty) row(first),
        if (first.isNotEmpty && second.isNotEmpty)
          const SizedBox(height: HermesSpacing.sm),
        if (second.isNotEmpty) row(second),
      ],
    );
  }

  Widget _outcome(ApprovalCardRecord record, {required bool toggle}) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final outcome = record.outcome;
    // A card-only request whose socket dropped is still pending on the
    // gateway: say so instead of "not active here".
    final text = outcome == null && record.cardOnly
        ? l10n.approval_card_reconnecting
        : _outcomeText(outcome);
    final approved = outcome?.isApproval ?? false;
    final denied = outcome == ApprovalOutcome.deny;
    final (fill, ink) = approved
        ? (scheme.primaryContainer, scheme.onPrimaryContainer)
        : denied
        ? (scheme.errorContainer, scheme.onErrorContainer)
        : (scheme.surfaceContainerHighest, scheme.onSurfaceVariant);
    final byYou = (approved || denied) && record.decidedAt != null
        ? l10n.approval_card_decided_by_you(
            TimeOfDay.fromDateTime(record.decidedAt!.toLocal()).format(context),
          )
        : null;
    final chip = Container(
      key: TerminalApprovalCard.outcomeKey,
      constraints: const BoxConstraints(minHeight: 36),
      padding: EdgeInsetsDirectional.fromSTEB(
        approved || denied ? 10 : 14,
        6,
        14,
        6,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(Radius.circular(18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (approved || denied) ...[
            Icon(
              approved ? Icons.check_rounded : Icons.close_rounded,
              size: 18,
              color: ink,
            ),
            const SizedBox(width: HermesSpacing.sm),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    final outcomeRow = Semantics(
      liveRegion: true,
      container: true,
      child: Wrap(
        spacing: 10,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          chip,
          if (byYou != null)
            Text(
              byYou,
              key: TerminalApprovalCard.decidedByKey,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
    if (!toggle) return outcomeRow;
    return Row(
      children: [
        Expanded(child: outcomeRow),
        _detailsToggle(),
      ],
    );
  }

  /// Show command (compact, in the header as on the Decided board) or Hide
  /// command (expanded, beside the outcome): brings back exactly what was
  /// approved or denied.
  Widget _detailsToggle() => TextButton(
    key: TerminalApprovalCard.showCommandKey,
    onPressed: () => setState(() => _expanded = !_expanded),
    child: Text(
      _expanded
          ? context.l10n.approval_card_hide_command
          : context.l10n.approval_card_show_command,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final record = widget.record;
    final command = widget.command;
    final restored = command == null;
    final hasCode = restored ? record.lineCount > 0 : command.isNotEmpty;
    final showsControls = _showsControls(widget.phase);
    final expanded = showsControls || _expanded;

    final toolName = record.toolName;
    final tool = toolName == null || toolName == 'terminal'
        ? l10n.approval_card_tool_terminal
        : toolName;
    final title = showsControls
        ? (hasCode ? l10n.approval_card_title : l10n.approval_card_title_action)
        : (hasCode
              ? l10n.approval_card_title_decided
              : l10n.approval_card_title_action_decided);
    final thread = record.isThread
        ? l10n.approval_from_thread(
            (record.threadName?.isNotEmpty ?? false)
                ? record.threadName!
                : l10n.thread_untitled,
          )
        : null;
    final hasDetails = hasCode || record.description.trim().isNotEmpty;

    // Exactly the choices offered, after the safety filter.
    final choices = [
      for (final choice in GatewayApprovalChoice.values)
        if (record.offeredChoices.contains(choice)) choice,
    ];

    // A card decided in place keeps its header's size, so the outcome lands
    // where the buttons were; only colors step back.
    final avatarSize = expanded ? 40.0 : 32.0;
    final avatar = Container(
      width: avatarSize,
      height: avatarSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: showsControls
            ? scheme.primaryContainer
            : scheme.surfaceContainerLow,
      ),
      child: Icon(
        Icons.shield_outlined,
        size: expanded ? 22 : 18,
        color: showsControls
            ? scheme.onPrimaryContainer
            : scheme.onSurfaceVariant,
      ),
    );

    final description = record.description.trim().isEmpty
        ? null
        : Text(
            record.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          );

    final header = Row(
      crossAxisAlignment: expanded
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        avatar,
        const SizedBox(width: HermesSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tool,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style:
                      (expanded
                              ? theme.textTheme.titleMedium
                              : theme.textTheme.titleSmall)
                          ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (expanded && description != null) ...[
                const SizedBox(height: 4),
                description,
              ],
            ],
          ),
        ),
        if (!expanded && hasDetails) _detailsToggle(),
      ],
    );

    final children = <Widget>[
      header,
      if (thread != null) ...[
        const SizedBox(height: HermesSpacing.sm),
        // Names the thread that asked, so the answer is understood to go to
        // that thread's request and nothing else.
        Row(
          key: TerminalApprovalCard.threadKey,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.call_split, size: 18, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                thread,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
      if (record.cardOnly && !record.settled) ...[
        const SizedBox(height: HermesSpacing.sm),
        Text(
          [
            l10n.approval_card_card_only,
            if (record.expiresAt != null)
              l10n.approval_card_expires_at(
                TimeOfDay.fromDateTime(
                  record.expiresAt!.toLocal(),
                ).format(context),
              ),
          ].join(' · '),
          key: TerminalApprovalCard.cardOnlyKey,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
      if (expanded && !restored && command.isNotEmpty) ...[
        const SizedBox(height: 14),
        (widget.codeBuilder ??
            (source) => buildApprovalCodeView(source: source))(command),
      ] else if (expanded && restored && hasCode) ...[
        const SizedBox(height: HermesSpacing.md),
        Text(
          '${record.languageLabel ?? l10n.command} · '
          '${l10n.approval_card_lines(record.lineCount)}',
          key: TerminalApprovalCard.summaryKey,
          style: theme.textTheme.labelLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.approval_card_code_not_kept,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
      const SizedBox(height: 14),
      KeyedSubtree(
        key: TerminalApprovalCard.slotKey,
        child: showsControls
            ? _actions(choices)
            : _outcome(record, toggle: hasDetails && expanded),
      ),
      if (widget.error != null && showsControls) ...[
        const SizedBox(height: HermesSpacing.sm),
        Text(
          widget.error!,
          key: TerminalApprovalCard.errorKey,
          style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
        ),
      ],
    ];

    // Pending: a tonal card. Decided: outlined with no fill, so the
    // transcript reads past it.
    final surface = DecoratedBox(
      key: TerminalApprovalCard.surfaceKey,
      decoration: ShapeDecoration(
        color: showsControls ? scheme.surfaceContainerHigh : null,
        shape: RoundedRectangleBorder(
          borderRadius: HermesRadius.card,
          side: showsControls
              ? BorderSide.none
              : BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          HermesSpacing.lg,
          expanded ? HermesSpacing.lg : 14,
          HermesSpacing.lg,
          expanded ? HermesSpacing.lg : 14,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Semantics(container: true, label: '$tool: $title', child: surface),
    );
  }
}
