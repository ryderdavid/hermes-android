import 'dart:async';

import 'package:flutter/gestures.dart' show kLongPressTimeout, kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SelectedContent;
import 'package:flutter/services.dart';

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
/// When [onCopyMessage] is set (the user's own bubbles), a long press
/// selects the whole run in place instead of one word, and the toolbar is
/// a compact Copy (plus [messageActionsLabel]). While the whole run is still
/// selected, Copy calls [onCopyMessage] so the exact message text is copied;
/// once the user narrows the selection with the handles, Copy copies just
/// the selected text. A double tap still selects a single word directly.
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
    this.onCopyMessage,
  }) : assert(
         onMessageActions == null || messageActionsLabel != null,
         'A message actions entry needs a label.',
       );

  final Widget child;
  final VoidCallback? onMessageActions;
  final String? messageActionsLabel;

  /// Copies the whole message; enables the long-press whole-message mode.
  final VoidCallback? onCopyMessage;

  /// The Copy button of the whole-message toolbar.
  static const Key copyMessageKey = Key('message-selection-copy-message');

  @override
  State<MessageSelectionArea> createState() => _MessageSelectionAreaState();
}

class _MessageSelectionAreaState extends State<MessageSelectionArea> {
  final _MessageSelectionFocusNode _focusNode = _MessageSelectionFocusNode();
  final GlobalKey<SelectionAreaState> _areaKey =
      GlobalKey<SelectionAreaState>();
  final Set<int> _pointers = <int>{};
  Timer? _holdTimer;

  // Whole-message mode: a still press held past the long-press deadline.
  Timer? _longPressTimer;
  bool _longPressed = false;
  Offset? _downPosition;

  /// The current selection, and its text right after a whole-run select.
  SelectedContent? _selection;
  String? _wholeText;

  /// A touch on this region is down, or its last pointer lifted during the
  /// event dispatch still in progress. Gesture recognizers run after this
  /// Listener, so a quick tap's callbacks (including a double tap's word
  /// selection) fire after the pointer has already left [_pointers].
  bool _touching = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    _longPressTimer?.cancel();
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
    if (widget.onCopyMessage != null) {
      _downPosition = event.position;
      _longPressed = false;
      _longPressTimer?.cancel();
      _longPressTimer = Timer(kLongPressTimeout, () => _longPressed = true);
    }
  }

  // A press that moves is a drag (or a long-press drag extending the
  // selection word by word): leave that selection as the user made it.
  void _handlePointerMove(PointerMoveEvent event) {
    final down = _downPosition;
    if (down == null || (event.position - down).distance <= kTouchSlop) {
      return;
    }
    _longPressTimer?.cancel();
    _longPressed = false;
    _downPosition = null;
  }

  /// Selects the whole run in place and shows the compact Copy toolbar.
  void _selectWholeRun() {
    if (!mounted) return;
    final area = _areaKey.currentState;
    if (area == null) return;
    area.selectableRegion.selectAll(SelectionChangedCause.toolbar);
    final text = _selection?.plainText;
    _wholeText = text == null || text.isEmpty ? null : text;
  }

  bool get _wholeRunSelected {
    final whole = _wholeText;
    return whole != null && _selection?.plainText == whole;
  }

  Future<void> _copy(SelectableRegionState region) async {
    final onCopyMessage = widget.onCopyMessage;
    final selected = _selection?.plainText;
    if (_wholeRunSelected && onCopyMessage != null) {
      onCopyMessage();
    } else if (selected != null && selected.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: selected));
    }
    region.clearSelection();
    region.hideToolbar();
  }

  // A double tap selects on its second tap down, through a path that never
  // asks for focus while a text field holds it. Claim focus once the user's
  // touch on this region has produced a real, non-empty selection, so the
  // selection clears when focus later moves on. A cleared selection (null or
  // empty content, as from focus loss or teardown) and changes made with no
  // pointer on the region never claim focus.
  void _handleSelectionChanged(SelectedContent? content) {
    _selection = content;
    if (content == null || content.plainText.isEmpty) _wholeText = null;
    if (content == null || content.plainText.isEmpty) return;
    if (!_touching || _focusNode.hasFocus) return;
    _focusNode.claimForSelection();
  }

  void _handlePointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.isNotEmpty) return;
    _longPressTimer?.cancel();
    _longPressTimer = null;
    _downPosition = null;
    // The selection's own long press finishes (word selected, toolbar
    // shown) in the gesture arena after this Listener; widen it afterwards.
    if (_longPressed && event is PointerUpEvent) {
      scheduleMicrotask(_selectWholeRun);
    }
    _longPressed = false;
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
    final actionsItem = onMessageActions == null
        ? null
        : ContextMenuButtonItem(
            label: widget.messageActionsLabel,
            onPressed: () {
              selectableRegionState.hideToolbar();
              onMessageActions();
            },
          );
    if (widget.onCopyMessage == null) {
      return AdaptiveTextSelectionToolbar.buttonItems(
        anchors: selectableRegionState.contextMenuAnchors,
        buttonItems: [
          ...selectableRegionState.contextMenuButtonItems,
          ?actionsItem,
        ],
      );
    }

    // The user's own message: a compact Copy. While the whole run is
    // selected that is all it needs; a narrowed selection gets the standard
    // entries back, with Copy still routed here.
    final whole = _wholeRunSelected;
    final copyItem = ContextMenuButtonItem(
      type: ContextMenuButtonType.copy,
      onPressed: () => unawaited(_copy(selectableRegionState)),
    );
    final items = <ContextMenuButtonItem>[
      copyItem,
      if (!whole)
        for (final item in selectableRegionState.contextMenuButtonItems)
          if (item.type != ContextMenuButtonType.copy) item,
      ?actionsItem,
    ];
    final buttons = AdaptiveTextSelectionToolbar.getAdaptiveButtons(
      context,
      items,
    ).toList();
    return AdaptiveTextSelectionToolbar(
      anchors: selectableRegionState.contextMenuAnchors,
      children: [
        for (var i = 0; i < buttons.length; i++)
          identical(items[i], copyItem)
              ? KeyedSubtree(
                  key: MessageSelectionArea.copyMessageKey,
                  child: buttons[i],
                )
              : buttons[i],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerUp: _handlePointerEnd,
      onPointerCancel: _handlePointerEnd,
      child: SelectionArea(
        key: _areaKey,
        focusNode: _focusNode,
        onSelectionChanged: _handleSelectionChanged,
        contextMenuBuilder: _buildContextMenu,
        child: widget.child,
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
