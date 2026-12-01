import 'package:flutter/material.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../models/approval_card_record.dart';
import '../models/gateway_approval.dart';
import '../services/approval_card_controller.dart';
import '../theme/hermes_theme.dart';
import 'approval_code_slot.dart';
import 'hermes_components.dart';

/// Builds the code area for a command; see [buildApprovalCodeView].
typedef ApprovalCodeBuilder = Widget Function(String source);

/// An approval request drawn inline in the chat transcript, in the place it
/// arrived (hmy-ksqj.1, design D1, D2, D5).
///
/// It shows who asked (the tool, and the thread when a thread did), the
/// gateway's description, the complete command and the gateway's choices,
/// narrowest grant first. It answers nothing on its own and has no Dismiss:
/// [onChoose] fires only from a tap while [phase] is live, and Always allow
/// takes a second, confirming tap in place.
///
/// The decision slot keeps its footprint. Once the gateway acknowledges a
/// choice (or ends the request) a read-only outcome replaces the buttons in
/// the same space, so the card's height and position do not change. The
/// wording describes permission only, never execution.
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
  static const errorKey = Key('approval-error');
  static const threadKey = Key('approval-thread');
  static const summaryKey = Key('approval-summary');
  static const cardOnlyKey = Key('approval-card-only');

  static Key choiceKey(GatewayApprovalChoice choice) =>
      Key('approval-${choice.wireValue}');

  @override
  State<TerminalApprovalCard> createState() => _TerminalApprovalCardState();
}

class _TerminalApprovalCardState extends State<TerminalApprovalCard> {
  bool _confirmAlways = false;

  bool get _live => widget.phase == ApprovalCardPhase.live;

  @override
  void didUpdateWidget(TerminalApprovalCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A pending confirmation never survives the card leaving the live state.
    if (widget.phase != ApprovalCardPhase.live &&
        widget.phase != ApprovalCardPhase.sending) {
      _confirmAlways = false;
    }
  }

  void _tap(GatewayApprovalChoice choice) {
    if (!_live) return;
    if (choice == GatewayApprovalChoice.always && !_confirmAlways) {
      setState(() => _confirmAlways = true);
      return;
    }
    widget.onChoose(choice);
  }

  String _label(GatewayApprovalChoice choice) {
    final l10n = context.l10n;
    return switch (choice) {
      GatewayApprovalChoice.once => l10n.allow_once,
      GatewayApprovalChoice.session => l10n.allow_for_this_session,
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

  Widget _button(GatewayApprovalChoice choice, {required bool primary}) {
    final enabled = _live;
    final onPressed = enabled ? () => _tap(choice) : null;
    final Widget label;
    if (choice == GatewayApprovalChoice.always) {
      // Both labels are laid out so confirming never changes the button's
      // width, and the second tap lands where the first one did.
      label = Stack(
        alignment: Alignment.center,
        children: [
          Visibility(
            visible: !_confirmAlways,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Text(_label(choice)),
          ),
          Visibility(
            visible: _confirmAlways,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Text(context.l10n.confirm_always_allow),
          ),
        ],
      );
    } else {
      label = Text(_label(choice));
    }
    final semanticsLabel =
        choice == GatewayApprovalChoice.always && _confirmAlways
        ? context.l10n.confirm_always_allow
        : _label(choice);
    const minimum = Size(48, 48);
    final child = Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      button: true,
      enabled: enabled,
      child: label,
    );
    // The button keeps its type when Always asks for confirmation, so the
    // slot never reflows between the two taps.
    return primary
        ? FilledButton.tonal(
            key: TerminalApprovalCard.choiceKey(choice),
            onPressed: onPressed,
            style: FilledButton.styleFrom(minimumSize: minimum),
            child: child,
          )
        : TextButton(
            key: TerminalApprovalCard.choiceKey(choice),
            onPressed: onPressed,
            style: TextButton.styleFrom(minimumSize: minimum),
            child: child,
          );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final record = widget.record;
    final command = widget.command;
    final restored = command == null;
    final hasCode = restored ? record.lineCount > 0 : command.isNotEmpty;

    final toolName = record.toolName;
    final tool = toolName == null || toolName == 'terminal'
        ? l10n.approval_card_tool_terminal
        : toolName;
    final title = hasCode
        ? l10n.approval_card_title
        : l10n.approval_card_title_action;
    final thread = record.isThread
        ? l10n.approval_from_thread(
            (record.threadName?.isNotEmpty ?? false)
                ? record.threadName!
                : l10n.thread_untitled,
          )
        : null;

    // Narrowest grant first, Deny last; exactly the choices offered.
    final choices = [
      for (final choice in GatewayApprovalChoice.values)
        if (record.offeredChoices.contains(choice)) choice,
    ];
    final firstAllow = choices
        .where((choice) => choice != GatewayApprovalChoice.deny)
        .firstOrNull;
    final showsControls =
        widget.phase == ApprovalCardPhase.live ||
        widget.phase == ApprovalCardPhase.sending;
    final outcome = record.outcome;
    // A card-only request whose socket dropped is still pending on the
    // gateway: say so instead of "not active here".
    final outcomeText = outcome == null && record.cardOnly
        ? l10n.approval_card_reconnecting
        : _outcomeText(outcome);
    final outcomeColor = outcome == null
        ? scheme.onSurfaceVariant
        : outcome.isApproval
        ? tokens.success
        : outcome == ApprovalOutcome.deny
        ? scheme.onSurface
        : scheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Semantics(
        container: true,
        label: '$tool: $title',
        child: HermesCard(
          padding: const EdgeInsets.fromLTRB(
            HermesSpacing.md,
            HermesSpacing.md,
            HermesSpacing.md,
            HermesSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.terminal_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      tool,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (thread != null) ...[
                const SizedBox(height: 4),
                // Names the thread that asked, so the answer is understood to
                // go to that thread's request and nothing else.
                Row(
                  key: TerminalApprovalCard.threadKey,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.call_split,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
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
              const SizedBox(height: 6),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (record.description.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(record.description, style: theme.textTheme.bodyMedium),
              ],
              if (record.cardOnly && !record.settled) ...[
                const SizedBox(height: 6),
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
              if (!restored && command.isNotEmpty) ...[
                const SizedBox(height: 12),
                (widget.codeBuilder ??
                    (source) => buildApprovalCodeView(source: source))(command),
              ] else if (restored && hasCode) ...[
                const SizedBox(height: 8),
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
              const SizedBox(height: 8),
              // The slot is sized for the offered buttons for the card's
              // whole life; the outcome is drawn in their place.
              Stack(
                key: TerminalApprovalCard.slotKey,
                children: [
                  Visibility(
                    visible: showsControls,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: ExcludeSemantics(
                      excluding: !showsControls,
                      child: IgnorePointer(
                        ignoring: !showsControls,
                        child: SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              for (final choice in choices)
                                _button(choice, primary: choice == firstAllow),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!showsControls)
                    Positioned.fill(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Semantics(
                          liveRegion: true,
                          child: Row(
                            key: TerminalApprovalCard.outcomeKey,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (outcome?.isApproval ?? false) ...[
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: outcomeColor,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(
                                  outcomeText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: outcomeColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              // Below the slot, so the buttons never move while Always
              // waits for confirmation or after a failed send.
              if (_confirmAlways && showsControls) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.this_creates_a_permanent_rule_in_hermes_review_the_full,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ],
              if (widget.error != null && showsControls) ...[
                const SizedBox(height: 4),
                Text(
                  widget.error!,
                  key: TerminalApprovalCard.errorKey,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
