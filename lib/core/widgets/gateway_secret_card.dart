import 'package:flutter/material.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../models/gateway_sensitive_prompt.dart';
import '../models/inline_request.dart';
import '../theme/hermes_theme.dart';
import 'inline_request_card.dart';

/// Sends the value typed into a [GatewaySecretCard].
typedef SecretCardResponder = void Function(String value);

/// A secret or sudo-password prompt drawn inline in the transcript, below
/// the turn that asked (hmy-v3iy). It replaces the modal sensitive-prompt
/// dialog and shares the approval card's shell and outcome chip.
///
/// While [phase] is live the card names what is needed and where it goes,
/// with a masked field (show/hide), Skip and a filled submit. The value is
/// handed to [onSubmit] once and the field is cleared in the same step, so
/// the secret is not kept in the card's state, the transcript or anything
/// the chat records. Once settled the card shows only "Saved, hidden" (or
/// "Sent, hidden" for a sudo password, or "Skipped") and the time; the
/// value is never drawn again, nor put in a semantics label.
class GatewaySecretCard extends StatefulWidget {
  const GatewaySecretCard({
    super.key,
    required this.request,
    required this.phase,
    required this.onSubmit,
    required this.onSkip,
    this.decidedAt,
    this.error,
  });

  final GatewaySensitivePromptRequest request;
  final InlineRequestPhase phase;
  final DateTime? decidedAt;
  final String? error;
  final SecretCardResponder onSubmit;
  final VoidCallback onSkip;

  static const surfaceKey = Key('secret-card');
  static const fieldKey = Key('sensitive-prompt-field');
  static const visibilityKey = Key('sensitive-prompt-visibility');
  static const skipKey = Key('sensitive-prompt-cancel');
  static const sendKey = Key('sensitive-prompt-send');
  static const errorKey = Key('sensitive-prompt-error');
  static const outcomeKey = Key('secret-outcome');
  static const decidedByKey = Key('secret-decided-by');

  @override
  State<GatewaySecretCard> createState() => _GatewaySecretCardState();
}

class _GatewaySecretCardState extends State<GatewaySecretCard>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _controller = TextEditingController();
  bool _visible = false;

  bool get _live => widget.phase == InlineRequestPhase.live;
  bool get _waiting =>
      widget.phase == InlineRequestPhase.live ||
      widget.phase == InlineRequestPhase.sending;

  @override
  bool get wantKeepAlive => _waiting;

  @override
  void didUpdateWidget(GatewaySecretCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A settled card holds nothing that was typed.
    if (!_waiting && _controller.text.isNotEmpty) _controller.clear();
    updateKeepAlive();
  }

  @override
  void dispose() {
    _controller.clear();
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_live) return;
    final value = _controller.text;
    if (value.isEmpty) return;
    // Out of the field before it leaves the card: nothing typed outlives
    // the send, whether it succeeds or not.
    _controller.clear();
    setState(() => _visible = false);
    widget.onSubmit(value);
  }

  void _skip() {
    if (!_live) return;
    _controller.clear();
    widget.onSkip();
  }

  Widget _outcome() {
    final l10n = context.l10n;
    final isSudo = widget.request.kind == GatewaySensitivePromptKind.sudo;
    final (text, tone, icon) = switch (widget.phase) {
      InlineRequestPhase.answered => (
        isSudo ? l10n.inline_secret_sent : l10n.inline_secret_saved,
        InlineOutcomeTone.positive,
        Icons.lock_outline_rounded,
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
      chipKey: GatewaySecretCard.outcomeKey,
      byYouKey: GatewaySecretCard.decidedByKey,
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
    final isSudo = request.kind == GatewaySensitivePromptKind.sudo;
    final waiting = _waiting;
    final sending = widget.phase == InlineRequestPhase.sending;

    final children = <Widget>[
      InlineRequestHeader(
        icon: isSudo ? Icons.lock_outline_rounded : Icons.key_outlined,
        eyebrow: l10n.inline_secret_eyebrow,
        title: request.title,
        subtitle: request.description,
        footnote: waiting
            ? (isSudo
                  ? l10n.inline_secret_where_sudo
                  : l10n.inline_secret_where)
            : null,
        pending: waiting,
      ),
      if (waiting) ...[
        const SizedBox(height: HermesSpacing.md),
        TextField(
          key: GatewaySecretCard.fieldKey,
          controller: _controller,
          enabled: _live,
          obscureText: !_visible,
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.done,
          autofillHints: const <String>[],
          decoration: InputDecoration(
            labelText: request.fieldLabel,
            suffixIcon: IconButton(
              key: GatewaySecretCard.visibilityKey,
              onPressed: _live
                  ? () => setState(() => _visible = !_visible)
                  : null,
              tooltip: _visible
                  ? l10n.inline_secret_hide
                  : l10n.inline_secret_show,
              icon: Icon(
                _visible
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        if (widget.error != null) ...[
          const SizedBox(height: HermesSpacing.sm),
          Text(
            widget.error!,
            key: GatewaySecretCard.errorKey,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
        const SizedBox(height: HermesSpacing.md),
        InlineRequestActions(
          skipKey: GatewaySecretCard.skipKey,
          commitKey: GatewaySecretCard.sendKey,
          skipLabel: l10n.skip,
          commitLabel: isSudo ? l10n.send : l10n.save,
          sending: sending,
          onSkip: _skip,
          onCommit: _controller.text.isEmpty ? null : _submit,
        ),
      ] else ...[
        const SizedBox(height: 14),
        _outcome(),
      ],
    ];

    return InlineRequestSurface(
      surfaceKey: GatewaySecretCard.surfaceKey,
      pending: waiting,
      semanticsLabel: l10n.inline_secret_eyebrow,
      children: children,
    );
  }
}
