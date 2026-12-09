import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show SelectedContent;

/// Makes one run of rendered message prose directly selectable.
///
/// A native touch long press on the text selects the word under the finger
/// and shows the platform handles plus the standard selection toolbar (Copy,
/// Select all, …), with the markdown styling intact. The region is scoped to
/// prose only: code blocks keep their own [SelectableText], and media cards
/// and tool rows sit outside it, so their gestures and labels are untouched.
///
/// When [onMessageActions] is set, the toolbar carries one extra entry,
/// [messageActionsLabel], that opens the message's actions (copy whole,
/// edit, read aloud, regenerate). That is the only long-press recognizer on
/// the text: nothing else competes with the selection gesture.
///
/// When [onLongPress] is set (the user's own bubbles, which open a copy
/// pill instead), a long press calls it rather than selecting a word: its
/// recognizer sits inside the region, so it claims the press before the
/// region's own long press. A double tap still selects a word, and the
/// handles still adjust it.
///
/// A plain tap on the text does not take focus away from a focused text
/// field, so tapping the transcript while typing keeps the keyboard open.
/// A long press still takes focus, and so does a double tap once it has
/// selected a word, so the selection clears the usual way once focus moves
/// elsewhere.
class MessageSelectionArea extends StatefulWidget {
  const MessageSelectionArea({
    super.key,
    required this.child,
    this.onMessageActions,
    this.messageActionsLabel,
    this.onLongPress,
  }) : assert(
         onMessageActions == null || messageActionsLabel != null,
         'A message actions entry needs a label.',
       );

  final Widget child;
  final VoidCallback? onMessageActions;
  final String? messageActionsLabel;

  /// Replaces the long-press word selection (see the class docs).
  final VoidCallback? onLongPress;

  @override
  State<MessageSelectionArea> createState() => _MessageSelectionAreaState();
}

class _MessageSelectionAreaState extends State<MessageSelectionArea> {
  final _MessageSelectionFocusNode _focusNode = _MessageSelectionFocusNode();
  final Set<int> _pointers = <int>{};
  Timer? _holdTimer;

  /// A touch on this region is down, or its last pointer lifted during the
  /// event dispatch still in progress. Gesture recognizers run after this
  /// Listener, so a quick tap's callbacks (including a double tap's word
  /// selection) fire after the pointer has already left [_pointers].
  bool _touching = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  // A Listener only observes pointers; it never joins the gesture arena, so
  // it cannot compete with the selection's own long-press recognizer. It arms
  // the focus gate just before that recognizer's deadline.
  void _handlePointerDown(PointerDownEvent event) {
    _pointers.add(event.pointer);
    _touching = true;
    if (_pointers.length != 1) return;
    _holdTimer?.cancel();
    _holdTimer = Timer(_kHoldArmDelay, () => _focusNode.holdArmed = true);
  }

  // A double tap selects on its second tap down, through a path that never
  // asks for focus while a text field holds it. Claim focus once the user's
  // touch on this region has produced a real, non-empty selection, so the
  // selection clears when focus later moves on. A cleared selection (null or
  // empty content, as from focus loss or teardown) and changes made with no
  // pointer on the region never claim focus.
  void _handleSelectionChanged(SelectedContent? content) {
    if (content == null || content.plainText.isEmpty) return;
    if (!_touching || _focusNode.hasFocus) return;
    _focusNode.claimForSelection();
  }

  void _handlePointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.isNotEmpty) return;
    scheduleMicrotask(() {
      if (_pointers.isEmpty) _touching = false;
    });
    _holdTimer?.cancel();
    _holdTimer = null;
    _focusNode.holdArmed = false;
  }

  Widget _buildContextMenu(
    BuildContext context,
    SelectableRegionState selectableRegionState,
  ) {
    final onMessageActions = widget.onMessageActions;
    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: selectableRegionState.contextMenuAnchors,
      buttonItems: [
        ...selectableRegionState.contextMenuButtonItems,
        if (onMessageActions != null)
          ContextMenuButtonItem(
            label: widget.messageActionsLabel,
            onPressed: () {
              selectableRegionState.hideToolbar();
              onMessageActions();
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _handlePointerDown,
      onPointerUp: _handlePointerEnd,
      onPointerCancel: _handlePointerEnd,
      child: SelectionArea(
        focusNode: _focusNode,
        onSelectionChanged: _handleSelectionChanged,
        contextMenuBuilder: _buildContextMenu,
        child: widget.onLongPress == null
            ? widget.child
            : GestureDetector(
                // Screen readers reach the same thing via the bubble's
                // custom actions.
                excludeFromSemantics: true,
                onLongPress: widget.onLongPress,
                child: widget.child,
              ),
      ),
    );
  }
}

/// Arms slightly before [kLongPressTimeout] so the gate is open when the
/// selection's long-press recognizer fires on the same pointer.
const Duration _kHoldArmDelay = Duration(
  milliseconds: 450,
); // kLongPressTimeout is 500 ms.

/// Focus node for a [MessageSelectionArea].
///
/// [SelectableRegion] requests focus on every tap down. Taken unconditionally,
/// that steals focus from the chat composer and closes the keyboard whenever
/// the transcript is tapped. The request is honoured when no editable text
/// field is focused, or when it comes from a held press (a long press
/// starting a selection). [claimForSelection] takes focus for a selection
/// that already exists, such as one made by a double tap.
class _MessageSelectionFocusNode extends FocusNode {
  _MessageSelectionFocusNode()
    : super(debugLabel: 'MessageSelectionArea', skipTraversal: true);

  bool holdArmed = false;

  @override
  void requestFocus([FocusNode? node]) {
    if (node == null && !holdArmed && _editableTextHasFocus()) return;
    super.requestFocus(node);
  }

  void claimForSelection() => super.requestFocus();

  static bool _editableTextHasFocus() {
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) return false;
    final editable = focusContext.widget is EditableText
        ? focusContext.widget as EditableText
        : focusContext.findAncestorWidgetOfExactType<EditableText>();
    return editable != null && !editable.readOnly;
  }
}
