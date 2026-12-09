import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../controllers/voice_composer_controller.dart';
import '../l10n/l10n.dart';
import '../models/attachment_draft.dart';
import '../models/context_window.dart';
import '../utils/reply_quote.dart';
import 'attachment_draft_tile.dart';
import 'context_window_ring.dart';
import 'floating_composer.dart';
import 'reply_quote_view.dart';
import 'voice_composer_controls.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The chat message input: a floating card detached from the screen edges.
///
/// Every value and callback comes from `ChatScreen`, which keeps the draft,
/// attachments, voice and turn state; the composer itself only tracks the
/// field's focus. A null callback disables its control.
///
/// While the field does not have focus the composer folds to one row
/// (chat-review-and-compose D7): attach, the field at one line ("Tap to
/// type…" or the draft's first line), then Stop, dictation and Send/Steer,
/// with no model pill. Focusing the field restores the layout below
/// unchanged. Attachment drafts, a reply quote, or dictation keep it expanded.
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
class ChatComposer extends StatefulWidget {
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
    this.contextWindow,
    this.replyQuote,
    this.onRemoveReplyQuote,
    this.focusNode,
    this.onLaunch,
    this.foldedHint,
    this.extraTrailing = const [],
    this.showSend = true,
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

  /// Dictation into this composer; null where the composer cannot dictate
  /// itself (Home's launcher hands the mic to the chat it opens).
  final VoiceComposerController? voiceComposer;
  final VoidCallback? onStartVoice;
  final VoidCallback? onAttach;

  /// A turn is streaming: Stop shows beside Voice; Send becomes Steer.
  final bool streaming;
  final VoidCallback? onSend;
  final VoidCallback onStop;

  /// Model shown in the pill; null hides the pill.
  final String? modelLabel;

  /// Thinking effort shown after the model in the pill.
  final String? effortLabel;

  /// Opens the model sheet; null disables the pill (a turn is running).
  final VoidCallback? onModelTap;

  /// Remaining model-window space, drawn as a ring at the start of the
  /// expanded model pill and spoken with it; null draws no ring. The ring
  /// adds no tap target of its own and the folded row stays without it.
  final ContextWindowView? contextWindow;

  /// The Hermes reply the next message answers, shown as a removable quote
  /// above the draft and separate from it; null shows none. It never enables
  /// Send on its own: the user's words (or attachments) do.
  final ReplyQuote? replyQuote;
  final VoidCallback? onRemoveReplyQuote;

  /// Focus of the message field; the composer makes its own when null.
  /// While the field does not have focus the composer folds to one row.
  final FocusNode? focusNode;

  /// Launcher: the composer stays folded and is not typed into here; a tap
  /// on its field calls [onLaunch] (Home opens a new chat ready to type).
  final VoidCallback? onLaunch;

  /// The folded field's text with an empty draft; defaults to the "tap to
  /// type" hint.
  final String? foldedHint;

  /// Controls placed before Voice in the trailing slot, built from the
  /// composer's own buttons ([ComposerIconButton]).
  final List<Widget> extraTrailing;

  /// Whether Send/Steer shows. A launcher has nothing to send.
  final bool showSend;

  /// Height of the folded composer with its card margins, before any
  /// navigation inset: one 48dp row inside the card padding.
  static const double foldedLayerHeight =
      FloatingComposerCard.topMargin +
      2 * FloatingComposerCard.cardPadding +
      48 +
      FloatingComposerCard.bottomMargin;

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
  static const Key stopKey = Key('chat-composer-stop');
  static const Key steerKey = Key('composer-steer-send');

  /// Height the regular (two-tier) card needs: margins, card padding, the
  /// field and the controls row. Below this the composer goes compact.
  static const double regularMinHeight = FloatingComposerCard.regularMinHeight;

  /// The least height the attachment tray keeps before the card goes
  /// compact: one draft row with its controls.
  static const double minTrayHeight = 56;

  /// The least height a reply quote keeps before the card goes compact.
  static const double minQuoteHeight = 56;

  /// Height of the field at one line.
  static const double fieldHeight = fieldMinHeight;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  FocusNode? _ownFocus;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(ChatComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_onFocusChanged);
      _focus.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _ownFocus?.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  KeyEventResult _onComposerKey(FocusNode node, KeyEvent event) {
    if (!_focus.hasFocus || !widget.textEnabled) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.enter &&
        event.logicalKey != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    final editing = widget.textController.value;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed ||
        (editing.isComposingRangeValid && !editing.composing.isCollapsed)) {
      return KeyEventResult.ignored;
    }
    if (event is KeyRepeatEvent) return KeyEventResult.handled;
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (keyboard.isShiftPressed) {
      final selection = editing.selection.isValid
          ? editing.selection
          : TextSelection.collapsed(offset: editing.text.length);
      widget.textController.value = editing
          .replaced(selection, '\n')
          .copyWith(
            selection: TextSelection.collapsed(offset: selection.start + 1),
          );
    } else if (editing.text.trim().isNotEmpty ||
        widget.attachments.isNotEmpty) {
      widget.onSend?.call();
    }
    return KeyEventResult.handled;
  }

  /// Folded (D7): the field does not have focus and nothing in progress
  /// (attachment drafts, a reply quote, dictation) would be
  /// hidden by the one-row shape.
  bool get _folded =>
      widget.onLaunch != null ||
      (!_focus.hasFocus &&
          widget.attachments.isEmpty &&
          widget.replyQuote == null &&
          !_listening);

  bool get _listening => widget.voiceComposer?.listening ?? false;

  @override
  Widget build(BuildContext context) {
    final composerMaxHeight = FloatingComposerCard.maxHeightFor(
      widget.availableHeight,
    );
    // A very short viewport (landscape with the keyboard up) cannot fit the
    // field above a controls row: fall back to one row (attach, field, mic,
    // send) with tighter margins so the fixed controls stay usable.
    // Attachment drafts need room of their own: without it the regular card
    // squeezes the tray to a sliver and its controls become unreachable.
    final compact = FloatingComposerCard.isCompact(
      composerMaxHeight,
      extraHeight:
          (widget.attachments.isEmpty ? 0 : ChatComposer.minTrayHeight) +
          (widget.replyQuote == null ? 0 : ChatComposer.minQuoteHeight),
    );
    // Idle (D7): one row inside the regular card margins, the same field at
    // one line. Focusing the field restores the expanded composer below,
    // unchanged; a short viewport's compact row still wins when focused.
    final folded = _folded;
    // Leave some transcript visible when space permits. At very small
    // heights, the fixed controls take priority and extras scroll away.
    return FloatingComposerCard(
      key: const Key('chat-input-bar'),
      cardKey: ChatComposer.cardKey,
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
                  if (widget.replyQuote case final quote?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(2, 2, 2, 4),
                      child: ReplyQuoteView(
                        key: ReplyQuoteView.composerKey,
                        quote: quote,
                        onRemove: widget.onRemoveReplyQuote,
                      ),
                    ),
                  if (widget.attachments.isNotEmpty)
                    _buildAttachmentTray(context),
                  if (widget.voiceComposer case final voice?
                      when voice.listening)
                    VoiceComposerIndicator(
                      controller: voice,
                      onStop: () => unawaited(voice.stop()),
                      onCancel: () => unawaited(voice.cancel()),
                    ),
                ],
              ),
            ),
          ),
          // Regular: the field spans the card with attach, the model pill,
          // dictation, steer and Send/Stop on one row below. Compact: one
          // row (attach, field, mic, steer, Send/Stop).
          // Folded: the same one row, with no model pill.
          ComposerFieldLayout(
            slotKey: const ValueKey<String>('chat-composer-field-slot'),
            compact: compact || folded,
            field: Focus(
              canRequestFocus: false,
              includeSemantics: false,
              onKeyEvent: _onComposerKey,
              child: ComposerTextField(
                key: const Key('chat-composer-field'),
                textFieldKey: const Key('chat-message-composer'),
                controller: widget.textController,
                hintText: context.l10n.message_hermes,
                semanticsLabel: context.l10n.message,
                availableHeight: widget.availableHeight,
                enabled: widget.textEnabled,
                minHeight: compact || folded ? 48 : ChatComposer.fieldMinHeight,
                focusNode: _focus,
                folded: folded,
                foldedHint:
                    widget.foldedHint ?? context.l10n.composer_tap_to_type,
                onLaunch: widget.onLaunch,
              ),
            ),
            leading: [_buildAttachButton(context)],
            middle: widget.modelLabel == null ? null : _buildModelPill(context),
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
            maxHeight: widget.availableHeight * 0.32,
          ),
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: widget.attachments.length,
            itemBuilder: (context, index) => AttachmentDraftTile(
              draft: widget.attachments[index],
              index: index,
              total: widget.attachments.length,
              busy: widget.attachmentsBusy,
              onMovePrevious: () =>
                  widget.onMoveAttachment(widget.attachments[index], -1),
              onMoveNext: () =>
                  widget.onMoveAttachment(widget.attachments[index], 1),
              onRetry: () =>
                  widget.onRetryAttachment(widget.attachments[index]),
              onRemove: () =>
                  widget.onRemoveAttachment(widget.attachments[index]),
            ),
          ),
        ),
      ),
    );
  }

  /// Right-aligned, left to right: Stop (only while a turn runs), Voice,
  /// then Send/Steer. Send/Steer always holds the trailing slot and never
  /// turns into Stop, so neither it nor Voice moves when a turn starts or
  /// ends.
  List<Widget> _buildTrailingControls(BuildContext context) => [
    if (widget.streaming) ...[
      _buildStopButton(context),
      const SizedBox(width: 2),
    ],
    ...widget.extraTrailing,
    if (!_listening) ...[
      VoiceComposerStartButton(
        enabled: widget.onStartVoice != null,
        onPressed: widget.onStartVoice ?? () {},
        size: ChatComposer.controlSize,
        tonal: true,
      ),
      if (widget.showSend) const SizedBox(width: 2),
    ],
    if (widget.showSend) _buildSendButton(context),
  ];

  Widget _buildAttachButton(BuildContext context) => ComposerIconButton(
    icon: HermesIcons.add,
    onPressed: widget.onAttach,
    semanticsLabel: context.l10n.add_attachment,
    tooltip: context.l10n.attach_image_or_file,
  );

  /// Model and effort in one tonal pill; tapping opens the model sheet.
  Widget _buildModelPill(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = widget.onModelTap != null;
    final effort = widget.effortLabel?.trim() ?? '';
    final fg = enabled
        ? scheme.onSurface
        : scheme.onSurface.withValues(alpha: 0.38);
    final muted = enabled
        ? scheme.onSurfaceVariant
        : scheme.onSurface.withValues(alpha: 0.38);
    final contextWindow = widget.contextWindow;
    final modelValue = effort.isEmpty
        ? widget.modelLabel
        : '${widget.modelLabel}, $effort';
    return Semantics(
      label: context.l10n.model_and_effort,
      value: contextWindow == null
          ? modelValue
          : '$modelValue. ${contextWindowSemantics(context, contextWindow)}',
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      onTap: widget.onModelTap,
      child: SizedBox(
        height: 48,
        child: Center(
          widthFactor: 1,
          child: Material(
            key: ChatComposer.modelPillKey,
            color: scheme.surfaceContainerHigh,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onModelTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: ChatComposer.controlSize,
                ),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: contextWindow == null ? 14 : 10,
                    end: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (contextWindow != null) ...[
                        ContextWindowRing(
                          view: contextWindow,
                          enabled: enabled,
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: widget.modelLabel),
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
                      Icon(HermesIcons.arrowDropDown, size: 20, color: muted),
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

  /// Stop as its own tonal rounded square in a 48dp target. It stops the
  /// turn and leaves the draft and widget.attachments alone.
  Widget _buildStopButton(BuildContext context) => IconButton.filledTonal(
    key: ChatComposer.stopKey,
    icon: const Icon(HermesIcons.stopFill),
    onPressed: widget.onStop,
    tooltip: context.l10n.stop_response,
    style: composerControlStyle(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );

  /// Send, or Steer while a turn runs: the same busy path, where the
  /// gateway's busy_input_mode decides whether the text interrupts, queues
  /// or lands mid-turn. It looks disabled while there is nothing to send.
  Widget _buildSendButton(BuildContext context) => ComposerSendButton(
    textController: widget.textController,
    // Empty sends are already a no-op in ChatScreen.
    onSend: widget.onSend,
    buttonKey: widget.streaming ? ChatComposer.steerKey : null,
    hasExtraContent: widget.attachments.isNotEmpty,
  );
}
