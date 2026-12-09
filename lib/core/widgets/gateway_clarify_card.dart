import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../models/gateway_clarify.dart';
import '../models/inline_request.dart';
import '../theme/hermes_theme.dart';
import 'inline_request_card.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// A clarify question drawn inline in the transcript, directly below the
/// turn that asked (hmy-v3iy). It replaces the modal "Hermes needs your
/// input" dialog and shares the approval card's shell and outcome chip.
///
/// While [phase] is live the card offers the gateway's choices as a list of
/// radio rows (check boxes for a multi-select question), the suggested one
/// marked, an "Other answer" field, Skip and Continue. Continue is enabled
/// once something is chosen or typed. The card sends nothing on its own:
/// [onRespond] is called once per explicit Continue (the answer) or Skip
/// (the gateway's empty answer), and the screen that owns the card decides
/// whether it may still answer.
///
/// Once settled the card stays where it was, outlined, with a chip holding
/// the answer (or "Skipped") and "by you · `time`".
class GatewayClarifyCard extends StatefulWidget {
  const GatewayClarifyCard({
    super.key,
    required this.request,
    required this.phase,
    required this.onRespond,
    this.answer,
    this.decidedAt,
    this.error,
  });

  final GatewayClarifyRequest request;
  final InlineRequestPhase phase;

  /// The answer that was sent, for an answered card.
  final String? answer;
  final DateTime? decidedAt;
  final String? error;

  /// Sends [answer]; an empty answer is Skip.
  final ValueChanged<String> onRespond;

  static const surfaceKey = Key('clarify-card');
  static const questionKey = Key('clarify-question');
  static const otherFieldKey = Key('clarify-other-field');
  static const skipKey = Key('clarify-skip');
  static const continueKey = Key('clarify-continue');
  static const errorKey = Key('clarify-error');
  static const outcomeKey = Key('clarify-outcome');
  static const decidedByKey = Key('clarify-decided-by');
  static const suggestedKey = Key('clarify-suggested');

  static Key choiceKey(int index) => Key('clarify-choice-$index');

  @override
  State<GatewayClarifyCard> createState() => _GatewayClarifyCardState();
}

class _GatewayClarifyCardState extends State<GatewayClarifyCard>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _otherController = TextEditingController();
  final Set<int> _selectedIndices = {};
  int? _selectedIndex;

  bool get _live => widget.phase == InlineRequestPhase.live;
  bool get _waiting =>
      widget.phase == InlineRequestPhase.live ||
      widget.phase == InlineRequestPhase.sending;

  // A half-answered question survives being scrolled out of the lazy list.
  @override
  bool get wantKeepAlive => _waiting;

  @override
  void didUpdateWidget(GatewayClarifyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    updateKeepAlive();
  }

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  String get _answer {
    final request = widget.request;
    final custom = _otherController.text.trim();
    if (!request.multiSelect) {
      if (custom.isNotEmpty) return custom;
      final selected = _selectedIndex;
      return selected == null ? '' : request.choices[selected];
    }
    final ordered = _selectedIndices.toList()..sort();
    return [
      for (final index in ordered) request.choices[index],
      if (custom.isNotEmpty) custom,
    ].join(', ');
  }

  void _select(int index) {
    if (!_live) return;
    setState(() {
      if (widget.request.multiSelect) {
        if (!_selectedIndices.add(index)) _selectedIndices.remove(index);
      } else {
        _selectedIndex = index;
        _otherController.clear();
      }
    });
  }

  void _respond(String answer) {
    if (!_live) return;
    widget.onRespond(answer);
  }

  bool _isSelected(int index) => widget.request.multiSelect
      ? _selectedIndices.contains(index)
      : _selectedIndex == index;

  Widget _choiceRow(int index) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final request = widget.request;
    final selected = _isSelected(index);
    final suggested = request.recommendedIndex == index;
    final glyph = request.multiSelect
        ? (selected
              ? HermesIcons.checkBoxFill
              : HermesIcons.checkBoxOutlineBlank)
        : (selected
              ? HermesIcons.radioButtonCheckedFill
              : HermesIcons.radioButtonOff);
    return Semantics(
      key: GatewayClarifyCard.choiceKey(index),
      selected: selected,
      checked: selected,
      inMutuallyExclusiveGroup: !request.multiSelect,
      button: true,
      enabled: _live,
      child: Material(
        color: selected
            ? scheme.secondaryContainer
            : scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.all(Radius.circular(HermesRadius.md)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _live ? () => _select(index) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    glyph,
                    size: 22,
                    color: selected ? scheme.primary : scheme.outline,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      request.choices[index],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: selected
                            ? scheme.onSecondaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (suggested) ...[
                    const SizedBox(width: HermesSpacing.sm),
                    Container(
                      key: GatewayClarifyCard.suggestedKey,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(10),
                        ),
                      ),
                      child: Text(
                        l10n.inline_ask_suggested,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _outcome() {
    final l10n = context.l10n;
    final (text, tone, icon) = switch (widget.phase) {
      InlineRequestPhase.answered => (
        widget.answer ?? '',
        InlineOutcomeTone.positive,
        HermesIcons.check,
      ),
      InlineRequestPhase.skipped => (
        l10n.inline_ask_skipped,
        InlineOutcomeTone.neutral,
        null,
      ),
      _ => (l10n.inline_ask_closed, InlineOutcomeTone.neutral, null),
    };
    final byYou =
        (widget.phase == InlineRequestPhase.answered ||
                widget.phase == InlineRequestPhase.skipped) &&
            widget.decidedAt != null
        ? l10n.approval_card_decided_by_you(
            inlineDecidedAt(context, widget.decidedAt!),
          )
        : null;
    return InlineOutcomeChip(
      chipKey: GatewayClarifyCard.outcomeKey,
      byYouKey: GatewayClarifyCard.decidedByKey,
      text: text,
      tone: tone,
      icon: icon,
      byYou: byYou,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final request = widget.request;
    final waiting = _waiting;
    final sending = widget.phase == InlineRequestPhase.sending;
    final answer = _answer;

    final children = <Widget>[
      InlineRequestHeader(
        icon: HermesIcons.help,
        eyebrow: l10n.inline_ask_eyebrow,
        title: request.question,
        titleKey: GatewayClarifyCard.questionKey,
        selectableTitle: true,
        pending: waiting,
      ),
      if (waiting) ...[
        if (request.hasChoices) ...[
          const SizedBox(height: HermesSpacing.md),
          Semantics(
            label: request.multiSelect
                ? l10n.select_one_or_more_options_then_continue
                : l10n.select_one_option_or_enter_another_answer,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < request.choices.length; i++) ...[
                  if (i > 0) const SizedBox(height: HermesSpacing.xs),
                  _choiceRow(i),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: HermesSpacing.md),
        TextField(
          key: GatewayClarifyCard.otherFieldKey,
          controller: _otherController,
          enabled: _live,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: request.hasChoices
                ? l10n.other_answer
                : l10n.your_answer,
          ),
          onChanged: (value) => setState(() {
            if (!request.multiSelect && value.trim().isNotEmpty) {
              _selectedIndex = null;
            }
          }),
          onSubmitted: (_) {
            final current = _answer;
            if (current.isNotEmpty) _respond(current);
          },
        ),
        if (widget.error != null) ...[
          const SizedBox(height: HermesSpacing.sm),
          Text(
            widget.error!,
            key: GatewayClarifyCard.errorKey,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
        const SizedBox(height: HermesSpacing.md),
        InlineRequestActions(
          skipKey: GatewayClarifyCard.skipKey,
          commitKey: GatewayClarifyCard.continueKey,
          skipLabel: l10n.skip,
          commitLabel: l10n.continue_label,
          sending: sending,
          onSkip: () => _respond(''),
          onCommit: answer.isEmpty ? null : () => _respond(answer),
        ),
      ] else ...[
        const SizedBox(height: 14),
        _outcome(),
      ],
    ];

    return InlineRequestSurface(
      surfaceKey: GatewayClarifyCard.surfaceKey,
      pending: waiting,
      semanticsLabel: l10n.inline_ask_eyebrow,
      children: children,
    );
  }
}
