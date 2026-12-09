import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../services/agent_threads_controller.dart';
import '../services/thread_wire.dart';
import '../theme/hermes_theme.dart';
import 'floating_composer.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The input at the foot of a thread view.
///
/// While the thread runs it steers (text only, delivered at the thread's
/// next step) and stops that thread. Once the thread has finished, and the
/// gateway can continue threads, the same field sends a follow-up. It is its
/// own control, not a mode of the chat composer: no attachments, voice or
/// model picker. It is drawn with the chat composer's floating card, field
/// and controls (`floating_composer.dart`), and floats over the transcript
/// the same way (hmy-3hi).
///
/// While its field does not have focus the bar folds to one row
/// (chat-review-and-compose D8): the field at one line (the steer or
/// follow-up hint, or the draft's first line) and the controls the thread's
/// state offers now, below any status line. Focusing the field restores the
/// layout below unchanged. Every action still goes to [threadId] only.
class ThreadSteerBar extends StatefulWidget {
  const ThreadSteerBar({
    required this.controller,
    required this.threadId,
    required this.availableHeight,
    this.focusNode,
    super.key,
  });

  final AgentThreadsController controller;
  final String threadId;

  /// Height the scaffold leaves for the transcript and this input together.
  final double availableHeight;

  /// Focus of the steer field; the bar makes its own when null. While the
  /// field does not have focus the bar folds to one row.
  final FocusNode? focusNode;

  @override
  State<ThreadSteerBar> createState() => _ThreadSteerBarState();
}

class _ThreadSteerBarState extends State<ThreadSteerBar> {
  final _text = TextEditingController();
  FocusNode? _ownFocus;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());
  bool _busy = false;
  String? _notice;
  bool _noticeIsError = false;
  ThreadSteerStatus? _lastSteerStatus;

  AgentThreadsController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onTextChanged);
    _focus.addListener(_onTextChanged);
    _controller.addListener(_onThreadsChanged);
    _lastSteerStatus = _controller.steerRecord(widget.threadId)?.status;
  }

  @override
  void didUpdateWidget(ThreadSteerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_onTextChanged);
      _focus.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onThreadsChanged);
    _focus.removeListener(_onTextChanged);
    _ownFocus?.dispose();
    _text.dispose();
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  void _onThreadsChanged() {
    final record = _controller.steerRecord(widget.threadId);
    if (record?.status != _lastSteerStatus) {
      _lastSteerStatus = record?.status;
      // A steer that did not land comes back into the field, so it can be
      // sent as a follow-up. Text the user typed since is left alone.
      if (record?.status == ThreadSteerStatus.didNotLand &&
          _text.text.trim().isEmpty) {
        _text.text = record!.text;
        _text.selection = TextSelection.collapsed(offset: _text.text.length);
      }
    }
    if (mounted) setState(() {});
  }

  void _setNotice(String? text, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _notice = text;
      _noticeIsError = error;
    });
  }

  Future<void> _steer() async {
    final text = _text.text.trim();
    if (text.isEmpty || _busy) return;
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final record = await _controller.steer(widget.threadId, text);
      if (!mounted) return;
      // Only text the gateway took leaves the field.
      if (record.status == ThreadSteerStatus.sent &&
          _text.text.trim() == text) {
        _text.clear();
      }
    } catch (error) {
      _setNotice(l10n.thread_steer_failed('$error'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final found = await _controller.stop(widget.threadId);
      if (!found) _setNotice(l10n.threads_already_finished);
    } catch (error) {
      _setNotice(l10n.threads_action_failed('$error'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _continue() async {
    final text = _text.text.trim();
    if (text.isEmpty || _busy) return;
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final result = await _controller.continueThread(widget.threadId, text);
      if (!mounted) return;
      switch (result.status) {
        case ThreadContinueStatus.dispatched:
          _text.clear();
          _controller.clearSteer(widget.threadId);
          _setNotice(l10n.thread_continue_started);
        case ThreadContinueStatus.queued:
          _text.clear();
          _controller.clearSteer(widget.threadId);
          _setNotice(l10n.thread_continue_queued);
        case ThreadContinueStatus.rejected:
          _setNotice(
            l10n.thread_continue_rejected(result.error ?? ''),
            error: true,
          );
      }
    } catch (error) {
      _setNotice(l10n.thread_continue_failed('$error'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final thread = _controller.thread(widget.threadId);
    if (thread == null) return const SizedBox.shrink();
    final support = _controller.support;
    final live = thread.state.isLive;
    final queued = thread.state == AgentThreadState.queued;
    final canContinue = thread.state.isFinished && support.continueThreads;
    final steerRecord = _controller.steerRecord(widget.threadId);
    final hasText = _text.text.trim().isNotEmpty;

    // What the field can do right now, and why not when it cannot.
    final bool fieldEnabled;
    String? explanation;
    if (live) {
      if (!support.steer) {
        fieldEnabled = false;
        explanation = l10n.thread_steer_unavailable_gateway;
      } else if (thread.acceptingSteer == false) {
        fieldEnabled = false;
        explanation = l10n.thread_steer_unsupported;
      } else {
        fieldEnabled = true;
      }
    } else if (canContinue) {
      fieldEnabled = true;
    } else {
      fieldEnabled = false;
    }

    final steerNotice = switch (steerRecord?.status) {
      ThreadSteerStatus.sent => l10n.thread_steer_sent,
      ThreadSteerStatus.acknowledged => l10n.thread_steer_acknowledged,
      ThreadSteerStatus.didNotLand => l10n.thread_steer_did_not_land,
      _ => null,
    };
    final queueNotice = queued
        ? switch (_controller.queuePosition(thread.id)) {
            final position? =>
              '${l10n.thread_queued_waiting} · '
                  '${l10n.thread_queue_position(position)}',
            null => l10n.thread_queued_waiting,
          }
        : null;
    final status = _notice ?? explanation ?? queueNotice ?? steerNotice;
    final statusIsError = _notice != null
        ? _noticeIsError
        : explanation == null &&
              queueNotice == null &&
              steerRecord?.status == ThreadSteerStatus.didNotLand;

    // A finished thread that cannot be continued has nothing to send to.
    // The bar stays only to say what became of a steer and to hold its text.
    final showField = live || canContinue || (!queued && hasText);
    if (!showField && status == null) return const SizedBox.shrink();

    final maxHeight = FloatingComposerCard.maxHeightFor(widget.availableHeight);
    // Landscape with the keyboard up: one row (field, Stop, Send), as in the
    // chat composer.
    final compact = showField && FloatingComposerCard.isCompact(maxHeight);
    // Idle (D8): one row inside the regular card margins. A disabled field
    // cannot take focus, so it stays folded with its controls as disabled
    // as the expanded bar would have them.
    final folded = showField && !_focus.hasFocus;

    return FloatingComposerCard(
      key: const Key('thread-steer-bar'),
      cardKey: const Key('thread-steer-card'),
      maxHeight: maxHeight,
      compact: compact,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status != null)
            Flexible(
              key: const ValueKey<String>('thread-steer-status-slot'),
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12, 8, 12, showField ? 0 : 8),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      status,
                      key: const Key('thread-steer-status'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: statusIsError ? tokens.danger : tokens.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (showField)
            ComposerFieldLayout(
              key: const ValueKey<String>('thread-steer-field-layout'),
              slotKey: const ValueKey<String>('thread-steer-field-slot'),
              compact: compact || folded,
              field: ComposerTextField(
                textFieldKey: const Key('thread-steer-field'),
                controller: _text,
                hintText: live
                    ? l10n.thread_steer_hint
                    : l10n.thread_follow_up_hint,
                semanticsLabel: l10n.message,
                availableHeight: widget.availableHeight,
                enabled: fieldEnabled && !_busy,
                minHeight: compact || folded
                    ? 48
                    : FloatingComposerCard.fieldMinHeight,
                focusNode: _focus,
                folded: folded,
              ),
              trailing: [
                if (live && support.steer) ...[
                  ComposerIconButton(
                    buttonKey: const Key('thread-stop'),
                    icon: HermesIcons.stopFill,
                    onPressed: _busy ? null : _stop,
                    semanticsLabel: l10n.threads_stop_tooltip,
                    tooltip: l10n.threads_stop_tooltip,
                  ),
                  const SizedBox(width: 2),
                ],
                if (live)
                  ComposerSendButton(
                    buttonKey: const Key('thread-steer-send'),
                    textController: _text,
                    onSend: fieldEnabled && hasText && !_busy ? _steer : null,
                    sendLabel: l10n.thread_steer_send,
                    sendTooltip: l10n.thread_steer_send,
                  )
                else if (canContinue)
                  ComposerSendButton(
                    buttonKey: const Key('thread-continue-send'),
                    textController: _text,
                    onSend: hasText && !_busy ? _continue : null,
                    sendLabel: l10n.thread_follow_up_send,
                    sendTooltip: l10n.thread_follow_up_send,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
