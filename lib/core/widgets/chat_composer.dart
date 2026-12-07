import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/voice_composer_controller.dart';
import '../l10n/l10n.dart';
import '../models/attachment_draft.dart';
import 'attachment_draft_tile.dart';
import 'floating_composer.dart';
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
///
/// The card, field, control styling and overlay layer are the shared
/// primitives in `floating_composer.dart`, which the thread view's steer /
/// follow-up input reuses.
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
  static const double sideMargin = FloatingComposerCard.sideMargin;

  /// Distance from the keyboard / bottom inset to the card.
  static const double bottomMargin = FloatingComposerCard.bottomMargin;

  /// Gap above the card, so the last message never touches it.
  static const double topMargin = FloatingComposerCard.topMargin;

  static const double cardRadius = FloatingComposerCard.cardRadius;

  /// Visual size of the round controls; each keeps a 48dp touch target.
  static const double controlSize = FloatingComposerCard.controlSize;

  /// Minimum height of the text area.
  static const double fieldMinHeight = FloatingComposerCard.fieldMinHeight;

  static const Key cardKey = Key('chat-composer-card');
  static const Key modelPillKey = Key('composer-model-pill');

  /// Height the regular (two-tier) card needs: margins, card padding, the
  /// field and the controls row. Below this the composer goes compact.
  static const double regularMinHeight = FloatingComposerCard.regularMinHeight;

  /// The least height the attachment tray keeps before the card goes
  /// compact: one draft row with its controls.
  static const double minTrayHeight = 56;

  @override
  Widget build(BuildContext context) {
    final composerMaxHeight = FloatingComposerCard.maxHeightFor(
      availableHeight,
    );
    // A very short viewport (landscape with the keyboard up) cannot fit the
    // field above a controls row: fall back to one row (attach, field, mic,
    // send) with tighter margins so the fixed controls stay usable.
    // Attachment drafts need room of their own: without it the regular card
    // squeezes the tray to a sliver and its controls become unreachable.
    final compact = FloatingComposerCard.isCompact(
      composerMaxHeight,
      extraHeight: attachments.isEmpty ? 0 : minTrayHeight,
    );
    // Leave some transcript visible when space permits. At very small
    // heights, the fixed controls take priority and extras scroll away.
    return FloatingComposerCard(
      key: const Key('chat-input-bar'),
      cardKey: cardKey,
      maxHeight: composerMaxHeight,
      compact: compact,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (attachments.isNotEmpty) _buildAttachmentTray(context),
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
          // Regular: the field spans the card with attach, the model pill,
          // dictation, steer and Send/Stop on one row below. Compact: one
          // row (attach, field, mic, steer, Send/Stop).
          ComposerFieldLayout(
            slotKey: const ValueKey<String>('chat-composer-field-slot'),
            compact: compact,
            field: ComposerTextField(
              key: const Key('chat-composer-field'),
              textFieldKey: const Key('chat-message-composer'),
              controller: textController,
              hintText: context.l10n.message_hermes,
              semanticsLabel: context.l10n.message,
              availableHeight: availableHeight,
              enabled: textEnabled,
              minHeight: compact ? 48 : fieldMinHeight,
            ),
            leading: [_buildAttachButton(context)],
            middle: modelLabel == null ? null : _buildModelPill(context),
            trailing: _buildTrailingControls(context),
          ),
        ],
      ),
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

  Widget _buildAttachButton(BuildContext context) => ComposerIconButton(
    icon: Icons.add,
    onPressed: onAttach,
    semanticsLabel: context.l10n.add_attachment,
    tooltip: context.l10n.attach_image_or_file,
  );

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
        style: composerControlStyle(),
      ),
    );
  }

  Widget _buildSendButton(BuildContext context) => ComposerSendButton(
    textController: textController,
    // Empty sends are already a no-op in ChatScreen; the button just looks
    // disabled until there is something to send.
    onSend: onSend,
    streaming: streaming,
    onStop: onStop,
    hasExtraContent: attachments.isNotEmpty,
  );

  /// Height of the field at one line.
  static const double fieldHeight = fieldMinHeight;
}
