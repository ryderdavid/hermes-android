import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/voice_composer_controller.dart';
import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../models/attachment_draft.dart';
import 'attachment_draft_tile.dart';
import 'voice_composer_controls.dart';

/// The chat message input: a floating card detached from the screen edges.
///
/// Stateless: every value and callback comes from `ChatScreen`, which keeps
/// the draft, attachments, voice and turn state. A null callback disables
/// its control.
///
/// Layout (design: floating composer, mock v2): the card sits
/// [sideMargin] from the screen sides and [bottomMargin] above the keyboard
/// or system inset, with a [cardRadius] corner and a soft shadow. Inside, the
/// text field spans the card; one row below holds attach, the model pill,
/// dictation and Send/Stop as 44dp tonal controls (48dp touch targets).
/// The transcript scrolls underneath, so ChatScreen pads its list by the
/// composer's measured height.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    required this.availableHeight,
    required this.textController,
    required this.textEnabled,
    required this.attachments,
    required this.attachmentsBusy,
    required this.onMoveAttachment,
    required this.onRetryAttachment,
    required this.onRemoveAttachment,
    required this.voiceComposer,
    required this.onStartVoice,
    required this.onAttach,
    required this.streaming,
    required this.onSend,
    required this.onStop,
    this.modelLabel,
    this.effortLabel,
    this.onModelTap,
    super.key,
  });

  /// Height the scaffold leaves for the transcript and composer together.
  final double availableHeight;

  final TextEditingController textController;
  final bool textEnabled;

  final List<AttachmentDraft> attachments;
  final bool attachmentsBusy;
  final void Function(AttachmentDraft draft, int offset) onMoveAttachment;
  final void Function(AttachmentDraft draft) onRetryAttachment;
  final void Function(AttachmentDraft draft) onRemoveAttachment;

  final VoiceComposerController voiceComposer;
  final VoidCallback? onStartVoice;
  final VoidCallback? onAttach;

  /// A turn is streaming: the primary action is Stop.
  final bool streaming;
  final VoidCallback? onSend;
  final VoidCallback onStop;

  /// Model shown in the pill; null hides the pill.
  final String? modelLabel;

  /// Thinking effort shown after the model in the pill.
  final String? effortLabel;

  /// Opens the model sheet; null disables the pill (a turn is running).
  final VoidCallback? onModelTap;

  /// Distance from the screen's side edges to the card.
  static const double sideMargin = 12;

  /// Distance from the keyboard / bottom inset to the card.
  static const double bottomMargin = 12;

  /// Gap above the card, so the last message never touches it.
  static const double topMargin = 8;

  static const double cardRadius = 28;

  /// Visual size of the round controls; each keeps a 48dp touch target.
  static const double controlSize = 44;

  /// Minimum height of the text area.
  static const double fieldMinHeight = 52;

  static const Key cardKey = Key('chat-composer-card');
  static const Key modelPillKey = Key('composer-model-pill');

  /// Height the regular (two-tier) card needs: margins, card padding, the
  /// field and the controls row. Below this the composer goes compact.
  static const double regularMinHeight =
      topMargin + bottomMargin + 2 * _cardPadding + fieldMinHeight + 48;

  static const double _cardPadding = 6;

  /// The least height the attachment tray keeps before the card goes
  /// compact: one draft row with its controls.
  static const double minTrayHeight = 56;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const minimumControlsHeight = 56.0;
    final composerMaxHeight = availableHeight <= minimumControlsHeight
        ? availableHeight
        : (availableHeight * 0.85)
              .clamp(minimumControlsHeight, availableHeight)
              .toDouble();
    // A very short viewport (landscape with the keyboard up) cannot fit the
    // field above a controls row: fall back to one row (attach, field, mic,
    // send) with tighter margins so the fixed controls stay usable.
    // Attachment drafts need room of their own: without it the regular card
    // squeezes the tray to a sliver and its controls become unreachable.
    final compact =
        composerMaxHeight <
        regularMinHeight + (attachments.isEmpty ? 0 : minTrayHeight);
    final cardPadding = compact ? 2.0 : _cardPadding;
    return Container(
      key: const Key('chat-input-bar'),
      // Leave some transcript visible when space permits. At very small
      // heights, the fixed controls take priority and extras scroll away.
      constraints: BoxConstraints(maxHeight: composerMaxHeight),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            sideMargin,
            compact ? 0 : topMargin,
            sideMargin,
            compact ? 4 : bottomMargin,
          ),
          child: DecoratedBox(
            key: cardKey,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(cardRadius),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.35),
                width: 0.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.10),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(cardPadding),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (attachments.isNotEmpty)
                            _buildAttachmentTray(context),
                          if (voiceComposer.listening)
                            VoiceComposerIndicator(
                              controller: voiceComposer,
                              onStop: () => unawaited(voiceComposer.stop()),
                              onCancel: () => unawaited(voiceComposer.cancel()),
                            ),
                        ],
                      ),
                    ),
                  ),
                  _buildBottom(context, compact: compact),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The field and its controls. Regular: the field spans the card with
  /// the controls row below. Compact: one bottom-aligned row (attach, field,
  /// mic, steer, Send/Stop).
  ///
  /// Both shapes keep the field at the same place in the tree (first child
  /// of the keyed slot), so switching modes when the keyboard opens never
  /// rebuilds the TextField: focus, selection and its scroll position stay.
  Widget _buildBottom(BuildContext context, {required bool compact}) {
    final slot = Expanded(
      key: const ValueKey<String>('chat-composer-field-slot'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildField(context, minHeight: compact ? 48 : fieldMinHeight),
          if (!compact) _buildControlsRow(context),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: compact
          ? [
              _buildAttachButton(context),
              slot,
              ..._buildTrailingControls(context),
            ]
          : [slot],
    );
  }

  Widget _buildAttachmentTray(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(2, 2, 2, 4),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Semantics(
        label: context.l10n.attachment_drafts,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            // Scaffold has already subtracted the keyboard and app bar.
            maxHeight: availableHeight * 0.32,
          ),
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: attachments.length,
            itemBuilder: (context, index) => AttachmentDraftTile(
              draft: attachments[index],
              index: index,
              total: attachments.length,
              busy: attachmentsBusy,
              onMovePrevious: () => onMoveAttachment(attachments[index], -1),
              onMoveNext: () => onMoveAttachment(attachments[index], 1),
              onRetry: () => onRetryAttachment(attachments[index]),
              onRemove: () => onRemoveAttachment(attachments[index]),
            ),
          ),
        ),
      ),
    );
  }

  /// The text area spans the card: 12dp inner padding, 52dp minimum, and
  /// the one-line text vertically centred in it.
  Widget _buildField(BuildContext context, {required double minHeight}) {
    const noBorder = InputBorder.none;
    return Container(
      key: const Key('chat-composer-field'),
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: MergeSemantics(
        child: Semantics(
          label: context.l10n.message,
          textField: true,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: minHeight,
              maxHeight: (availableHeight * 0.30).clamp(minHeight, 160.0),
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: TextField(
                key: const Key('chat-message-composer'),
                controller: textController,
                decoration: InputDecoration(
                  hintText: context.l10n.message_hermes,
                  filled: false,
                  border: noBorder,
                  enabledBorder: noBorder,
                  focusedBorder: noBorder,
                  disabledBorder: noBorder,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  isDense: true,
                ),
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                enabled: textEnabled,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// One row: attach, the model pill, then dictation, steer and Send/Stop on
  /// the right. Controls are 44dp inside 48dp targets, 2dp apart, which
  /// reads as a 6dp visual gap.
  Widget _buildControlsRow(BuildContext context) {
    return Row(
      children: [
        _buildAttachButton(context),
        // 2dp padding inside attach's 48dp target + 4dp: a 6dp visual gap.
        const SizedBox(width: 4),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: modelLabel == null
                ? const SizedBox.shrink()
                : _buildModelPill(context),
          ),
        ),
        ..._buildTrailingControls(context),
      ],
    );
  }

  List<Widget> _buildTrailingControls(BuildContext context) => [
    if (streaming)
      ListenableBuilder(
        listenable: textController,
        builder: (context, _) {
          final hasContent =
              textController.text.trim().isNotEmpty || attachments.isNotEmpty;
          if (!hasContent) return const SizedBox.shrink();
          return _buildSteerButton(context);
        },
      ),
    if (!voiceComposer.listening) ...[
      VoiceComposerStartButton(
        enabled: onStartVoice != null,
        onPressed: onStartVoice ?? () {},
        size: controlSize,
        tonal: true,
      ),
      const SizedBox(width: 2),
    ],
    _buildSendButton(context),
  ];

  static ButtonStyle _controlStyle({
    Color? background,
    Color? foreground,
    OutlinedBorder? shape,
  }) => IconButton.styleFrom(
    backgroundColor: background,
    foregroundColor: foreground,
    fixedSize: const Size.square(controlSize),
    minimumSize: const Size.square(controlSize),
    maximumSize: const Size.square(controlSize),
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.padded,
    shape: shape,
  );

  Widget _buildAttachButton(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: context.l10n.add_attachment,
      button: true,
      enabled: onAttach != null,
      excludeSemantics: true,
      onTap: onAttach,
      child: IconButton.filledTonal(
        icon: const Icon(Icons.add),
        onPressed: onAttach,
        tooltip: context.l10n.attach_image_or_file,
        style: _controlStyle(
          background: scheme.surfaceContainerHigh,
          foreground: scheme.onSurface,
        ),
      ),
    );
  }

  /// Model and effort in one tonal pill; tapping opens the model sheet.
  Widget _buildModelPill(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onModelTap != null;
    final effort = effortLabel?.trim() ?? '';
    final fg = enabled
        ? scheme.onSurface
        : scheme.onSurface.withValues(alpha: 0.38);
    final muted = enabled
        ? scheme.onSurfaceVariant
        : scheme.onSurface.withValues(alpha: 0.38);
    return Semantics(
      label: context.l10n.model_and_effort,
      value: effort.isEmpty ? modelLabel : '$modelLabel, $effort',
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      onTap: onModelTap,
      child: SizedBox(
        height: 48,
        child: Center(
          widthFactor: 1,
          child: Material(
            key: modelPillKey,
            color: scheme.surfaceContainerHigh,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onModelTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: controlSize),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 14, end: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: modelLabel),
                              if (effort.isNotEmpty)
                                TextSpan(
                                  text: ' · $effort',
                                  style: TextStyle(
                                    color: muted,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.arrow_drop_down, size: 20, color: muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// While a turn runs, an extra send button steers it: the gateway's
  /// busy_input_mode decides whether the text interrupts, queues, or lands
  /// mid-turn as guidance.
  Widget _buildSteerButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: IconButton.filledTonal(
        key: const Key('composer-steer-send'),
        icon: const Icon(Icons.send),
        onPressed: onSend,
        tooltip: context.l10n.send_message,
        style: _controlStyle(),
      ),
    );
  }

  Widget _buildSendButton(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Send is round; Stop springs to a rounded square, so the change of
    // meaning is visible in the shape as well as the icon.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: streaming ? 14 : controlSize / 2),
      duration: HermesSprings.shapeDuration,
      curve: HermesSprings.shape,
      builder: (context, radius, _) {
        final shape = RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius.clamp(0, controlSize / 2)),
        );
        return Semantics(
          label: streaming
              ? context.l10n.stop_response
              : context.l10n.send_message,
          button: true,
          enabled: streaming || onSend != null,
          excludeSemantics: true,
          // excludeSemantics drops the inner IconButton's tap action, so the
          // merged node must re-declare it: without it the button reports as
          // a non-clickable button to Android accessibility services
          // (TalkBack, voice keyboards pressing Send via ACTION_CLICK).
          onTap: streaming ? onStop : onSend,
          child: streaming
              ? IconButton.filled(
                  icon: const Icon(Icons.stop_rounded),
                  onPressed: onStop,
                  tooltip: context.l10n.stop_response,
                  style: _controlStyle(shape: shape),
                )
              : ListenableBuilder(
                  listenable: textController,
                  builder: (context, _) {
                    // Empty sends are already a no-op in ChatScreen; the
                    // button just looks disabled until there is something to
                    // send.
                    final hasContent =
                        textController.text.trim().isNotEmpty ||
                        attachments.isNotEmpty;
                    final looksEnabled = onSend != null && hasContent;
                    return IconButton.filled(
                      icon: const Icon(Icons.send),
                      onPressed: onSend,
                      tooltip: context.l10n.send,
                      style: looksEnabled
                          ? _controlStyle(shape: shape)
                          : _controlStyle(
                              shape: shape,
                              background: scheme.surfaceContainerHighest,
                              foreground: scheme.onSurface.withValues(
                                alpha: 0.38,
                              ),
                            ),
                    );
                  },
                ),
        );
      },
    );
  }

  /// Height of the field at one line.
  static const double fieldHeight = fieldMinHeight;
}
