import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../screens/kanban_thread_screen.dart';
import '../screens/thread_screen.dart';
import '../services/app_notices.dart';
import '../services/agent_threads_controller.dart';
import '../services/coordinator_mode_store.dart';
import '../services/remote_files_client.dart';
import '../services/thread_view_controller.dart';
import '../services/thread_wire.dart';
import '../services/turn_notification_service.dart';
import '../utils/chat_display_items.dart';
import '../utils/chat_header.dart';
import 'thread_cards.dart';
import 'thread_tray.dart';
import 'threads_sheet.dart';

/// Everything a chat needs for threads and coordinator mode, kept out of
/// `ChatScreen` so that file only gains hook points.
///
/// It owns the chat's [AgentThreadsController] and its coordinator-mode
/// setting, builds the roster strip, the thread cards and the menu item, and
/// carries out their actions. It notifies when the coordinator setting
/// changes; listen to [threads] for roster changes.
class ChatThreadsBinding extends ChangeNotifier {
  ChatThreadsBinding({
    required AgentThreadsGateway? gateway,
    required this.connectionIdentity,
    required this.connectionId,
    required this.sessionId,
    required this.isNewChat,
    required this.chatTitle,
    required this.isAppInBackground,
    required this.notifications,
    required this.notificationText,
    required this.loadHistory,
    required this.sendCoordinatorPrompt,
    required this.onThreadActivity,
    this.mediaFilesClient,
    Future<CoordinatorModeStore>? store,
    DateTime Function()? clock,
  }) : threads = AgentThreadsController(gateway: gateway, clock: clock),
       _store = store ?? CoordinatorModeStore.open() {
    threads
      ..onThreadFinished = _onThreadFinished
      ..onThreadQuestion = _onThreadQuestion;
    unawaited(_restore());
  }

  final AgentThreadsController threads;
  final String connectionIdentity;
  final String connectionId;

  /// The chat's mobile session id.
  final String sessionId;

  /// A chat that has never been sent to the gateway: it takes the "new chats
  /// use coordinator mode" default.
  final bool isNewChat;
  final String Function() chatTitle;
  final bool Function() isAppInBackground;
  final TurnNotificationService notifications;
  final ThreadNotificationText Function() notificationText;
  final ThreadHistoryPageLoader? loadHistory;
  final RemoteFilesDataSource Function()? mediaFilesClient;

  /// Sends one prompt to the coordinator as the user. Returns false when the
  /// chat cannot send right now.
  final Future<bool> Function(String prompt) sendCoordinatorPrompt;

  /// A thread finished or delivered a message: the gateway has started, or
  /// will start, a parent turn the chat did not ask for.
  final VoidCallback onThreadActivity;

  final Future<CoordinatorModeStore> _store;
  String? _storedSessionId;
  bool _coordinatorOn = false;
  bool _restored = false;
  bool _bound = false;
  bool _modeApplied = false;
  bool _disposed = false;

  ThreadSupport get support => threads.support;

  /// The gateway can list, open, steer and stop threads. Without it the chat
  /// keeps the read-only task list.
  bool get showsThreads => support.roster;

  /// The header counters. Linked Kanban cards (hmy-sjz.4) join the total,
  /// so the picker opens for them, and a running one counts once in
  /// Working beside running delegates. Queued, blocked and in-review cards
  /// count in no counter: a Kanban block is not a question for the user.
  ThreadCounts? get headerCounts {
    final kanban = threads.kanbanThreads;
    final delegates = showsThreads && threads.hasThreads
        ? threadCountsOf(threads.threads.map((thread) => thread.state))
        : null;
    if (kanban.isEmpty) return delegates;
    final base = delegates ?? const ThreadCounts(total: 0);
    return ThreadCounts(
      total: base.total + kanban.length,
      running: base.running + threads.kanbanRunningCount,
      needYou: base.needYou,
      failed: base.failed,
      done: base.done,
    );
  }

  /// At least one thread of this chat is running right now: the app-bar
  /// mark animates for it even when the main chat is idle.
  bool get anyThreadRunning =>
      showsThreads &&
      threads.threads.any((thread) => thread.state == AgentThreadState.running);

  /// The user's choice for this chat.
  bool get coordinatorOn => _coordinatorOn;

  /// The gateway can run this chat in coordinator mode.
  bool get coordinatorAvailable => support.coordinatorMode;

  /// Coordinator mode is on and in effect: what the app bar label shows.
  bool get coordinatorActive => _coordinatorOn && coordinatorAvailable;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _restore() async {
    final store = await _store;
    if (_disposed) return;
    final explicit = store.read(
      connectionIdentity: connectionIdentity,
      sessionId: sessionId,
    );
    final resolved = explicit ?? (isNewChat && store.newChatsDefault);
    // A toggle made before the read finished is the newer choice.
    if (!_restored) _coordinatorOn = resolved;
    _restored = true;
    if (_coordinatorOn && (explicit == null || _storedSessionId != null)) {
      // The default is taken once, when the chat is new. From here on the
      // chat has its own value and a later change of the default leaves it.
      // A session that bound before this read finished also gets its copy
      // under the stored id.
      await _save(store);
    }
    _notify();
    if (_coordinatorOn) unawaited(_applyModeQuietly());
  }

  Future<void> _save(CoordinatorModeStore store) async {
    await store.save(
      connectionIdentity: connectionIdentity,
      sessionId: sessionId,
      enabled: _coordinatorOn,
    );
    // A new chat is listed under its stored id after a restart.
    final stored = _storedSessionId;
    if (stored != null && stored != sessionId) {
      await store.save(
        connectionIdentity: connectionIdentity,
        sessionId: stored,
        enabled: _coordinatorOn,
      );
    }
  }

  /// The chat bound its gateway session: on open, and again after every
  /// reconnect. Seeds the roster and re-applies coordinator mode.
  void onSessionBound([String? storedSessionId]) {
    _bound = true;
    _modeApplied = false;
    if (storedSessionId != null &&
        storedSessionId.isNotEmpty &&
        storedSessionId != _storedSessionId) {
      _storedSessionId = storedSessionId;
      if (_restored && _coordinatorOn) {
        unawaited(_store.then(_save));
      }
    }
    unawaited(threads.seed());
    if (_coordinatorOn) unawaited(_applyModeQuietly());
  }

  /// Sends `session.mode.set` for the current choice. The prompt text is
  /// never touched: on a gateway without the capability nothing is sent.
  Future<void> _applyMode() async {
    final gateway = threads.gateway;
    if (gateway == null || !_bound || !gateway.support.coordinatorMode) return;
    final value = _coordinatorOn;
    await gateway.setCoordinatorMode(value);
    if (value == _coordinatorOn) _modeApplied = true;
  }

  /// [_applyMode] for a bind, where nobody waits for the outcome. A failure
  /// (a socket that dropped again, a gateway error) leaves the mode
  /// unapplied; the next bind or the next send applies it.
  Future<void> _applyModeQuietly() async {
    try {
      await _applyMode();
    } catch (_) {
      // Retried on the next bind and before the next prompt.
    }
  }

  /// Makes sure the gateway session is in coordinator mode before a prompt
  /// leaves, so the first prompt of a new chat already runs in it. A failure
  /// does not hold the prompt back.
  Future<void> applyCoordinatorModeBeforeSend() async {
    final gateway = threads.gateway;
    if (gateway == null || !_coordinatorOn || _modeApplied) return;
    try {
      // Binding the session is also what tells us what the gateway can do.
      await gateway.ensureSession();
      _bound = true;
      await _applyMode();
    } catch (_) {
      // The next bind applies it again.
    }
  }

  /// Flips the chat's coordinator mode. Throws when the gateway refused the
  /// change; the choice is stored either way and applied at the next bind.
  Future<void> toggleCoordinator() async {
    if (!coordinatorAvailable) return;
    _restored = true;
    _coordinatorOn = !_coordinatorOn;
    _modeApplied = false;
    _notify();
    await _save(await _store);
    await _applyMode();
  }

  // ── Notifications ──────────────────────────────────────────────────────

  void _onThreadFinished(AgentThread thread) {
    onThreadActivity();
    if (!isAppInBackground()) return;
    final failed = thread.state == AgentThreadState.failed;
    unawaited(
      notifications.showThreadEvent(
        event: failed
            ? ThreadNotificationEvent.failed
            : ThreadNotificationEvent.finished,
        text: notificationText(),
        threadId: thread.id,
        chatTitle: chatTitle(),
        goal: thread.goal,
        detail: thread.summary,
        eventId: thread.delegationId,
        sessionId: sessionId,
        connectionId: connectionId,
      ),
    );
  }

  void _onThreadQuestion(AgentThread thread, AgentThreadQuestion question) {
    if (!isAppInBackground()) return;
    unawaited(
      notifications.showThreadEvent(
        event: ThreadNotificationEvent.question,
        text: notificationText(),
        threadId: thread.id,
        chatTitle: chatTitle(),
        goal: thread.goal,
        detail: question.text,
        eventId: question.questionId,
        sessionId: sessionId,
        connectionId: connectionId,
      ),
    );
  }

  /// Applies one gateway event. Returns whether it was a thread event.
  bool applyEvent(String type, Map<String, dynamic> data) {
    final handled = threads.applyEvent(type, data);
    if (handled && type == ThreadEventType.message) onThreadActivity();
    return handled;
  }

  // ── Cards this chat creates while open (hmy-942) ───────────────────────
  //
  // A chat that opened with no cards has no poll and no picker. The gateway
  // sends no Kanban event, so a card this chat's agent creates is learnt
  // from the `kanban_create` call's own frames: a successful completion
  // re-reads the cards at once. When the outcome is unreadable, or the turn
  // showed no tool frames at all (tool progress off), the own turn's end
  // reads them once instead.

  /// Ids of create calls whose completion already re-read the cards: the
  /// async copy and the turn's own copy of one completion read once.
  final Set<String> _createsRead = <String>{};

  /// Own-turn create calls started and not yet known to have failed or
  /// re-read the cards.
  final Set<String> _createsOpen = <String>{};
  int? _ownTurn;
  bool _ownTurnToolSeen = false;
  int? _ownTurnEnded;

  /// A `tool.*` frame of this chat's session. [ownTurn] is the chat's
  /// response generation when the frame came on its own turn's stream;
  /// `null` for the async copy, which may also be another turn of this
  /// session's (a wake, another device).
  void noteToolEvent(String type, Map<String, dynamic> data, {int? ownTurn}) {
    if (ownTurn != null) {
      _enterOwnTurn(ownTurn);
      _ownTurnToolSeen = true;
    }
    final signal = KanbanCreateSignal.of(type, data);
    if (signal == KanbanCreateSignal.none) return;
    final id = KanbanCreateSignal.toolIdOf(data);
    switch (signal) {
      case KanbanCreateSignal.none:
        return;
      case KanbanCreateSignal.pending:
        if (id != null && _createsRead.contains(id)) return;
        if (ownTurn != null) {
          _createsOpen.add(id ?? '');
        } else if (type == 'tool.complete') {
          // No end of a turn of ours follows another turn's call.
          _readAfterCreate(id);
        }
      case KanbanCreateSignal.failed:
        _createsOpen.remove(id ?? '');
      case KanbanCreateSignal.created:
        _createsOpen.remove(id ?? '');
        _readAfterCreate(id);
    }
  }

  /// The terminal frame of the chat's own turn [ownTurn], on its own
  /// stream. Reads the cards once when a create's outcome is still open or
  /// the turn showed no tool frames.
  void noteOwnTurnEnded(int ownTurn) {
    if (_ownTurnEnded == ownTurn) return;
    _enterOwnTurn(ownTurn);
    _ownTurnEnded = ownTurn;
    final read = !_ownTurnToolSeen || _createsOpen.isNotEmpty;
    _createsOpen.clear();
    _ownTurnToolSeen = false;
    if (read) unawaited(threads.refreshKanban(fresh: true));
  }

  void _enterOwnTurn(int ownTurn) {
    if (_ownTurn == ownTurn) return;
    _ownTurn = ownTurn;
    _ownTurnToolSeen = false;
    _createsOpen.clear();
  }

  void _readAfterCreate(String? id) {
    if (id != null) {
      if (!_createsRead.add(id)) return;
      if (_createsRead.length > 64) _createsRead.remove(_createsRead.first);
    }
    unawaited(threads.refreshKanban(fresh: true));
  }

  // ── Widgets ────────────────────────────────────────────────────────────

  /// The key the seen store files this chat's threads under.
  String get seenKey => '$connectionId\u0000$sessionId';

  /// The tray is raised over the composer (thread-composer-tray D6).
  final ValueNotifier<bool> trayOpen = ValueNotifier(false);

  /// What the composer shows for this chat's threads right now.
  /// Running Kanban cards this chat launched (hmy-sjz.4) count as running
  /// threads on the composer, as they did in the header; queued, blocked
  /// and in-review cards count nowhere.
  ThreadComposerSummary composerSummary() => ThreadComposerSummary.of(seenKey, [
    if (showsThreads) ...threads.threadsInStartOrder,
    for (final card in threads.kanbanThreads)
      if (card.status == KanbanThreadStatus.running)
        AgentThread(
          id: '$kanbanPrefix${card.key}',
          goal: card.title,
          title: card.title,
          state: AgentThreadState.running,
          runningPurpose: card.update,
        ),
  ]);

  /// The id prefix of a Kanban card standing in as a thread on the composer.
  static const kanbanPrefix = 'kanban:';

  /// Opens [thread]: its page, or the read-only card view for a Kanban card.
  void _openComposerThread(BuildContext context, AgentThread thread) {
    if (thread.id.startsWith(kanbanPrefix)) {
      final key = thread.id.substring(kanbanPrefix.length);
      for (final card in threads.kanbanThreads) {
        if (card.key == key) {
          unawaited(openKanbanThread(context, card));
          return;
        }
      }
      return;
    }
    unawaited(openThread(context, thread.id));
  }

  /// Raises or lowers the tray. Raising it counts every ended thread as
  /// seen except failures (D7).
  void toggleTray() {
    final open = !trayOpen.value;
    if (open) {
      ThreadSeenStore.markEndedSeen(seenKey, threads.threadsInStartOrder);
    }
    trayOpen.value = open;
    notifyListeners();
  }

  void closeTray() {
    if (!trayOpen.value) return;
    trayOpen.value = false;
    notifyListeners();
  }

  /// The user sent a message: an all-ended pill has done its job (D7).
  void onUserSent() {
    ThreadSeenStore.markEndedSeen(seenKey, threads.threadsInStartOrder);
    closeTray();
  }

  /// The pill joined to the top of the composer, or null when no thread
  /// needs showing. [roundStart], when the latest user message's turn
  /// started, limits the tray to this round (artboard 29).
  Widget? buildComposerPill(BuildContext context, {DateTime? roundStart}) {
    final summary = composerSummary();
    if (summary.isEmpty) {
      if (trayOpen.value) trayOpen.value = false;
      return null;
    }
    final answer = support.messages
        ? (AgentThread thread) => answerThread(context, thread)
        : null;
    if (trayOpen.value) {
      final shown = {for (final thread in summary.threads) thread.id};
      return ThreadComposerTray(
        summary: summary,
        roundStart: roundStart,
        finished: [
          for (final thread in threads.threadsInStartOrder)
            if (thread.state.isFinished && !shown.contains(thread.id)) thread,
        ],
        now: threads.now,
        onClose: closeTray,
        onOpen: (thread) {
          closeTray();
          _openComposerThread(context, thread);
        },
        onAnswer: answer,
        onReply: support.messages
            ? (thread, text) => replyToThread(context, thread, text)
            : null,
        onRetry: support.continueThreads
            ? (thread) => retryThread(context, thread)
            : null,
        onExpand: () {
          closeTray();
          openThreadsSheet(context);
        },
      );
    }
    return ThreadComposerPill(
      summary: summary,
      now: threads.now,
      open: false,
      onTap: toggleTray,
      onAnswer: answer,
    );
  }

  /// The full Threads sheet (thread-composer-tray D9).
  Future<void> openThreadsSheet(BuildContext context) => showThreadsSheet(
    context,
    controller: threads,
    onOpenThread: (thread) => openThread(context, thread.id),
    onOpenKanban: (thread) => openKanbanThread(context, thread),
    onAnswer: support.messages
        ? (thread) => answerThread(context, thread)
        : null,
    onReply: support.messages
        ? (thread, text) => replyToThread(context, thread, text)
        : null,
    onRetry: support.continueThreads
        ? (thread) => retryThread(context, thread)
        : null,
  );

  /// Sends [text] as the answer to [thread]'s question.
  Future<void> replyToThread(
    BuildContext context,
    AgentThread thread,
    String text,
  ) async {
    final question = thread.pendingQuestion;
    if (question == null || text.trim().isEmpty) return;
    final l10n = context.l10n;
    try {
      await threads.reply(
        subagentId: thread.id,
        questionId: question.questionId,
        text: text.trim(),
      );
    } on ThreadQuestionClosedException catch (closed) {
      appNotices.info(closed.message);
    } catch (error) {
      appNotices.error(l10n.thread_reply_failed('$error'));
    }
  }

  /// Retries a failed thread by continuing it with an instruction to try
  /// again from where it stopped (D8).
  Future<void> retryThread(BuildContext context, AgentThread thread) async {
    final l10n = context.l10n;
    ThreadSeenStore.markSeen(seenKey, thread.id);
    try {
      final result = await threads.continueThread(
        thread.id,
        threadRetryInstruction(thread),
      );
      switch (result.status) {
        case ThreadContinueStatus.dispatched:
          appNotices.success(l10n.thread_continue_started);
        case ThreadContinueStatus.queued:
          appNotices.info(l10n.thread_continue_queued);
        case ThreadContinueStatus.rejected:
          appNotices.error(l10n.thread_continue_rejected(result.error ?? ''));
      }
    } catch (error) {
      appNotices.error(l10n.thread_continue_failed('$error'));
    }
    notifyListeners();
  }

  Future<void> openThread(BuildContext context, String threadId) {
    ThreadSeenStore.markSeen(seenKey, threadId);
    notifyListeners();
    return ThreadScreen.open(
      context,
      threads: threads,
      threadId: threadId,
      chatTitle: chatTitle(),
      loadHistory: loadHistory,
      mediaFilesClient: mediaFilesClient,
    );
  }

  /// The read-only view of a linked Kanban card: no Steer, Stop or
  /// composer.
  Future<void> openKanbanThread(BuildContext context, KanbanThread thread) {
    return KanbanThreadScreen.open(
      context,
      threads: threads,
      threadKey: thread.key,
      chatTitle: chatTitle(),
    );
  }

  /// The Coordinator mode entry of the chat menu. Disabled, with the reason,
  /// on a gateway that does not offer the mode.
  PopupMenuEntry<String> buildMenuItem(BuildContext context) {
    final l10n = context.l10n;
    final available = coordinatorAvailable;
    return CheckedPopupMenuItem<String>(
      key: const Key('chat-menu-coordinator'),
      value: menuValue,
      enabled: available,
      checked: coordinatorActive,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        enabled: available,
        title: Text(l10n.coordinator_mode),
        // Before the gateway has said what it offers, nothing is claimed
        // about it: "must be updated" would be a guess.
        subtitle: available || support.known
            ? Text(
                available
                    ? l10n.coordinator_mode_subtitle
                    : l10n.coordinator_mode_unavailable,
              )
            : null,
      ),
    );
  }

  static const menuValue = 'coordinator';

  /// Handles the menu item. Reports a gateway refusal in the app notice.
  Future<void> onMenuSelected(BuildContext context) async {
    final l10n = context.l10n;
    try {
      await toggleCoordinator();
    } catch (error) {
      appNotices.error(l10n.coordinator_mode_failed('$error'));
    }
  }

  /// The widget for a thread item of the chat list, or `null` when [item]
  /// is not one. [busy] says the chat is sending or streaming.
  Widget? buildItem(BuildContext context, Object? item, {required bool busy}) {
    if (item is ChatThreadsStartedItem) {
      // The item holds the threads as they were projected; the roster has
      // their state now.
      final current = [
        for (final thread in item.threads) threads.thread(thread.id) ?? thread,
      ];
      final open = showsThreads
          ? (AgentThread thread) => openThread(context, thread.id)
          : null;
      final answer = support.messages
          ? (AgentThread thread) => answerThread(context, thread)
          : null;
      if (current.length == 1) {
        final thread = current.single;
        return ThreadMarker(
          key: ValueKey<String>(item.id),
          thread: thread,
          now: threads.now,
          onOpen: open == null ? null : () => open(thread),
          onAnswer: answer == null || thread.pendingQuestion == null
              ? null
              : () => answer(thread),
        );
      }
      return ThreadGroupMarker(
        key: ValueKey<String>(item.id),
        id: item.id,
        threads: current,
        now: threads.now,
        onOpen: open,
        onAnswer: answer,
      );
    }
    if (item is ChatThreadReportItem) {
      final report = _resolved(item.report);
      return ThreadReportCard(
        key: ValueKey<String>(item.id),
        id: item.id,
        report: report,
        onOpenThread: showsThreads
            ? (entry) => _openReported(context, entry)
            : null,
        onContinue: support.continueThreads
            ? (entry, text) => _continueReported(context, entry, text)
            : null,
      );
    }
    if (item is ChatThreadMessageItem) {
      final message = item.message;
      final thread = threads.thread(message.subagentId);
      final questionId = message.questionId;
      return ThreadMessageCard(
        key: ValueKey<String>(item.id),
        message: message,
        goal: thread?.goal,
        question: questionId == null
            ? null
            : threads.questionRecord(message.subagentId, questionId),
        onOpenThread: showsThreads && thread != null
            ? () => openThread(context, thread.id)
            : null,
        onReply: support.messages && questionId != null
            ? (text) => _reply(context, message, text)
            : null,
        onLetCoordinatorDecide: support.messages && questionId != null && !busy
            ? () => _letCoordinatorDecide(context, message)
            : null,
      );
    }
    return null;
  }

  /// Fills in the thread id of report entries the gateway did not name (a
  /// row read without its annotation) from the roster: by delegation, then
  /// by goal.
  ThreadReportAnnotation _resolved(ThreadReportAnnotation report) {
    if (report.entries.every((entry) => entry.subagentId != null)) {
      return report;
    }
    final known = threads.threads
        .where((thread) => !thread.id.startsWith('failed:'))
        .toList();
    String? match(ThreadReportEntry entry) {
      final sameUnit = [
        for (final thread in known)
          if (report.delegationId != null &&
              thread.delegationId == report.delegationId)
            thread,
      ];
      if (sameUnit.length == 1 && report.entries.length == 1) {
        return sameUnit.single.id;
      }
      final goal = entry.goal?.trim() ?? '';
      if (goal.isEmpty) return null;
      final sameGoal = [
        for (final thread in sameUnit.isEmpty ? known : sameUnit)
          if (thread.goal.trim() == goal) thread,
      ];
      return sameGoal.length == 1 ? sameGoal.single.id : null;
    }

    return ThreadReportAnnotation(
      delegationId: report.delegationId,
      earlyFailure: report.earlyFailure,
      entries: [
        for (final entry in report.entries)
          entry.subagentId != null
              ? entry
              : entry.withFallback(ThreadReportEntry(subagentId: match(entry))),
      ],
    );
  }

  Future<void> _openReported(BuildContext context, ThreadReportEntry entry) {
    final id = entry.subagentId;
    if (id == null) return Future.value();
    // A thread reported before this app session started is not in the
    // roster; the view still opens, with what the report says about it.
    threads.rememberFinished(
      id: id,
      goal: entry.goal,
      status: entry.status,
      toolCount: entry.toolCount,
      durationSeconds: entry.durationSeconds,
      summary: entry.summary,
      childSessionId: entry.childSessionId,
    );
    return openThread(context, id);
  }

  /// Sends [text], typed into the report card's inline follow-up field
  /// (hmy-v3iy), to the entry's thread.
  Future<void> _continueReported(
    BuildContext context,
    ThreadReportEntry entry,
    String text,
  ) async {
    final id = entry.subagentId;
    if (id == null || text.trim().isEmpty) return;
    final l10n = context.l10n;
    threads.rememberFinished(
      id: id,
      goal: entry.goal,
      status: entry.status,
      toolCount: entry.toolCount,
      durationSeconds: entry.durationSeconds,
      summary: entry.summary,
      childSessionId: entry.childSessionId,
    );
    try {
      final result = await threads.continueThread(id, text.trim());
      switch (result.status) {
        case ThreadContinueStatus.dispatched:
          appNotices.success(l10n.thread_continue_started);
        case ThreadContinueStatus.queued:
          appNotices.info(l10n.thread_continue_queued);
        case ThreadContinueStatus.rejected:
          appNotices.error(l10n.thread_continue_rejected(result.error ?? ''));
      }
    } catch (error) {
      appNotices.error(l10n.thread_continue_failed('$error'));
    }
  }

  /// Sends [text] (an option, or what was typed into the card's inline
  /// reply field, hmy-v3iy) as the answer to the thread's question.
  Future<void> _reply(
    BuildContext context,
    ThreadMessageAnnotation message,
    String text,
  ) async {
    final questionId = message.questionId;
    if (questionId == null) return;
    final l10n = context.l10n;
    if (text.trim().isEmpty) return;
    try {
      await threads.reply(
        subagentId: message.subagentId,
        questionId: questionId,
        text: text.trim(),
      );
    } on ThreadQuestionClosedException catch (closed) {
      // Someone else answered first, or the wait ended. The gateway's text
      // says which; the card now shows the question as closed.
      appNotices.info(closed.message);
    } catch (error) {
      appNotices.error(l10n.thread_reply_failed('$error'));
    }
  }

  /// Asks for [thread]'s answer in a sheet and sends it.
  Future<void> answerThread(BuildContext context, AgentThread thread) async {
    final question = thread.pendingQuestion;
    if (question == null) return;
    final text = await showThreadAnswerSheet(context, thread);
    if (text == null || text.trim().isEmpty || !context.mounted) return;
    await replyToThread(context, thread, text);
  }

  Future<void> _letCoordinatorDecide(
    BuildContext context,
    ThreadMessageAnnotation message,
  ) async {
    final questionId = message.questionId;
    if (questionId == null) return;
    threads.markCoordinatorDeciding(
      subagentId: message.subagentId,
      questionId: questionId,
    );
    var sent = false;
    try {
      sent = await sendCoordinatorPrompt(
        ThreadReplyWire.coordinatorDecidePrompt(message.subagentId),
      );
    } finally {
      if (!sent) threads.clearCoordinatorDeciding(questionId);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    trayOpen.dispose();
    threads.dispose();
    super.dispose();
  }
}
