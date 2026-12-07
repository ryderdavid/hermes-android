import 'dart:convert';

import '../artifacts/design_artifact.dart' show stripReferentContext;
import '../models/agent_thread.dart';
import '../models/gateway_activity.dart';
import '../models/gateway_insight.dart';
import '../services/thread_wire.dart';
import '../surfaces/surface_wire.dart';
import 'message_content.dart';

/// One activity row in the chat: a tool call or a block of reasoning.
///
/// [id] names the step rather than the slot it occupies, so the list can key
/// its row by it while other rows are added around it.
class ChatActivityStep {
  const ChatActivityStep.tool({
    required this.id,
    required GatewayToolActivity this.activity,
    this.storedRow,
  }) : reasoning = null,
       running = false;

  const ChatActivityStep.reasoning({
    required this.id,
    required String this.reasoning,
    this.running = false,
  }) : activity = null,
       storedRow = null;

  final String id;

  /// Set for a tool row.
  final GatewayToolActivity? activity;

  /// The full reasoning text, set for a reasoning row.
  final String? reasoning;

  /// The stored tool-result row this step was matched to, if the server has
  /// one. This is the map already held in the message list, not a copy: the
  /// detail sheet reads the output from it when it opens.
  final Map<String, dynamic>? storedRow;

  /// A reasoning row whose message has not produced any text yet.
  final bool running;

  bool get isReasoning => reasoning != null;

  bool get isRunning => isReasoning ? running : !activity!.isTerminal;

  bool get isFailed => activity?.isFailed ?? false;

  /// The reasoning row's label, or `null` when the text has no usable first
  /// line and the row should read as the generic "Thinking".
  String? get reasoningHeadline =>
      reasoning == null ? null : reasoningHeadlineOf(reasoning!);
}

/// A run of successful calls to the same tool, shown as one row in an
/// unfolded finished turn.
class ChatActivityGroupItem {
  const ChatActivityGroupItem({required this.id, required this.steps});

  final String id;
  final List<ChatActivityStep> steps;

  String get toolName => steps.first.activity!.name;

  List<GatewayToolActivity> get activities => [
    for (final step in steps) step.activity!,
  ];
}

/// The live card for the step a running turn is in (hmy-gz1l.1): the
/// model's sentence ([text]) over the step's tool calls ([calls] in order).
/// It stands in for those calls' rows while any of them runs; once the step
/// is over they show as ordinary rows again, in the past tense.
class ChatLiveStepItem {
  const ChatLiveStepItem({
    required this.id,
    required this.calls,
    this.text,
    this.total = 0,
    this.spoken = false,
    this.folded = false,
  });

  /// Stable while the step runs: its step id, or its first call's identity.
  final String id;

  /// The step's sentence, or `null` when the model wrote none.
  final String? text;

  /// The sentence already shows above the card as the turn's opening
  /// message, so the card's header does not repeat it.
  final bool spoken;

  /// Every call in the step has finished: the card folds down into the
  /// step's past-tense rows and stays as those rows until the next step
  /// starts, when the plain rows take its place.
  final bool folded;

  /// The step's calls seen so far, oldest first.
  final List<ChatActivityStep> calls;

  /// How many calls the gateway says the step holds (calls not started yet
  /// included); never fewer than [calls].
  final int total;

  int get segmentCount => total > calls.length ? total : calls.length;

  /// The newest running call, which the action line shows.
  ChatActivityStep? get current {
    for (var i = calls.length - 1; i >= 0; i--) {
      if (calls[i].isRunning) return calls[i];
    }
    return null;
  }
}

/// [entries] of a running turn with its current step's tool rows replaced by
/// one [ChatLiveStepItem], placed where the step's first call was. The current
/// step is the newest call's (gateway `step` id); a gateway that sends no
/// steps keeps plain rows. When none of the step's calls is running (the
/// model is between steps) the card is [ChatLiveStepItem.folded]: it shows
/// as the step's rows. While the card is live, a short interim bubble that
/// only says the step's sentence is left out: the card's header says it.
List<dynamic> withLiveStep(List<dynamic> entries) {
  bool isTool(Object? e) => e is ChatActivityStep && !e.isReasoning;
  final tools = [
    for (final (i, e) in entries.indexed)
      if (isTool(e)) (i, e as ChatActivityStep),
  ];
  if (tools.isEmpty) return entries;
  final newest = tools.last.$2;
  final stepId = newest.activity!.step?.id;
  if (stepId == null) return entries;
  final members = [
    for (final t in tools)
      if (t.$2.activity!.step?.id == stepId) t,
  ];
  final folded = !members.any((m) => m.$2.isRunning);
  final step = members
      .map((m) => m.$2.activity!.step)
      .whereType<ToolStepInfo>()
      .fold<ToolStepInfo?>(
        null,
        (best, s) => best == null || s.calls > best.calls ? s : best,
      );
  final text = step?.text;
  final memberIndexes = {for (final m in members) m.$1};
  final first = members.first.$1;
  String norm(Object? s) =>
      (s?.toString() ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  bool isSentence(Object? e) =>
      text != null &&
      e is Map<String, dynamic> &&
      e['_gateway_interim'] == true &&
      norm(messageContentToText(e['content'])) == norm(text);
  // The turn's opening sentence is its acknowledgement of the user's ask:
  // it stays as a message, and the first card does not repeat it.
  final opening = first == tools.first.$1;
  final spoken = opening && entries.take(first).any(isSentence);
  final card = ChatLiveStepItem(
    id: 'live-step:$stepId',
    text: text,
    calls: [for (final m in members) m.$2],
    total: step?.calls ?? 0,
    spoken: spoken,
    folded: folded,
  );
  final out = <dynamic>[];
  for (final (i, e) in entries.indexed) {
    if (i == first) out.add(card);
    if (memberIndexes.contains(i)) continue;
    // A folded step's sentence goes back to being a plain message.
    if (!spoken && !folded && isSentence(e)) continue;
    out.add(e);
  }
  return out;
}

/// The "Worked for…" line that stands in for a finished turn's steps.
class ChatTurnFold {
  const ChatTurnFold({
    required this.id,
    required this.unfolded,
    required this.stepCount,
    this.duration,
    this.failureCount = 0,
    this.aliases = const [],
  });

  /// The turn id the user's fold choice is remembered under: the stored id of
  /// the turn's user message, or the first tool call's identity until the
  /// server has stored the turn.
  final String id;

  /// Earlier ids of this same turn (its first tool call). A choice made under
  /// one of them is carried over to [id].
  final List<String> aliases;

  final bool unfolded;

  /// How long the turn worked, or `null` when either end is unknown and the
  /// line should state [stepCount] instead.
  final Duration? duration;

  /// Tool calls and reasoning blocks in the turn. Interim messages are not
  /// counted.
  final int stepCount;

  final int failureCount;

  bool get hasFailure => failureCount > 0;
}

/// The card a parent turn leaves when it starts threads: one row per thread,
/// each showing that thread's current state.
class ChatThreadsStartedItem {
  const ChatThreadsStartedItem({required this.id, required this.threads});

  final String id;
  final List<AgentThread> threads;
}

/// A finished thread's result, shown instead of the raw task-source text of
/// the parent turn that delivered it.
class ChatThreadReportItem {
  const ChatThreadReportItem({required this.id, required this.report});

  final String id;
  final ThreadReportAnnotation report;
}

/// An update or a question a running thread sent to the parent chat.
class ChatThreadMessageItem {
  const ChatThreadMessageItem({
    required this.id,
    required this.message,
    this.stored = true,
  });

  final String id;
  final ThreadMessageAnnotation message;

  /// False for a message delivered live that the stored history does not
  /// show yet.
  final bool stored;
}

/// A UI surface in its place in the transcript: the stored row it is
/// anchored to (`display_kind: "ui_surface"`), or a surface that arrived live
/// and has no stored row yet.
class ChatSurfaceItem {
  const ChatSurfaceItem({
    required this.surfaceId,
    this.row,
    this.rowKeys = const [],
  });

  final String surfaceId;

  /// What identifies the stored row the surface stands in for: its tool call
  /// id and its row id. Empty for a live surface.
  final List<String> rowKeys;

  /// The history row's annotation: title, status and fallback text to show
  /// before the payload has been read. `null` for a live surface.
  final SurfaceRowAnnotation? row;

  /// Stable across the handoff from live to stored.
  String get id => 'surface:$surfaceId';
}

/// One line under the reply of a turn a local model served: a surface call
/// in it was refused and stored with the `text_only` mark (contract section
/// 6), so the reply is text only and no card is missing by mistake.
class ChatTextOnlyMarkItem {
  const ChatTextOnlyMarkItem({required this.id});

  final String id;
}

/// A surface that arrived live, and the message it arrived after.
class ChatLiveSurface {
  const ChatLiveSurface({
    required this.surfaceId,
    this.anchorMessageIndex,
    this.createdAt,
    this.byTime = false,
  });

  final String surfaceId;

  /// Index of the newest message when the surface first arrived, `-1` when
  /// there was no message yet (it goes before the first one), or `null` to
  /// place it at the end.
  final int? anchorMessageIndex;

  /// When the surface was created, for one placed [byTime].
  final DateTime? createdAt;

  /// The surface has no stored row to stand in (a canvas the owner
  /// created): it is placed after the newest stored message that is not
  /// later than [createdAt], so it is in the same place whenever the
  /// history is read. While the message it arrived after
  /// ([anchorMessageIndex]) is not stored yet, it stays after that one.
  /// When it was created before the oldest message loaded and older
  /// history is still to be loaded, it is not placed at all (it belongs to
  /// that history); with none to load it goes before the first message.
  /// With no time known, or no message that has one, it goes where
  /// [anchorMessageIndex] says.
  final bool byTime;
}

/// A `manage_connections` request card in its place in the transcript
/// (hmy-7ps): right after the tool call that opened it, from the moment it
/// arrives, and still there when the turn folds or the chat is reopened.
class ChatConnectionCardItem {
  const ChatConnectionCardItem({required this.opId});

  final String opId;

  String get id => 'connection:$opId';
}

/// Where a connection card goes: the tool call that opened it, else the
/// stored message that was newest when it arrived, else its arrival time.
class ChatConnectionAnchor {
  const ChatConnectionAnchor({
    required this.opId,
    this.toolCallId,
    this.anchorMessageId,
    this.createdAt,
  });

  final String opId;
  final String? toolCallId;
  final String? anchorMessageId;
  final DateTime? createdAt;
}

/// An inline approval card in its place in the transcript (hmy-ksqj.1):
/// after the newest stored message present when the request arrived, and
/// still there when the turn folds or the chat is reopened.
class ChatApprovalCardItem {
  const ChatApprovalCardItem({required this.requestKey});

  final String requestKey;

  String get id => 'approval:$requestKey';
}

/// Where an approval card goes. The gateway sends no tool-call id with an
/// approval, so the card is never matched to a tool row by its text. The
/// chat records what was newest when it arrived: the tool call that was
/// running (a [GatewayNotice.callAnchor], the call waiting on the answer),
/// else the newest stored message. The card goes directly below that call's
/// row (live or stored) or after that message, else by its arrival time,
/// else it trails the chat.
class ChatApprovalAnchor {
  const ChatApprovalAnchor({
    required this.requestKey,
    this.anchorMessageId,
    this.createdAt,
  });

  final String requestKey;
  final String? anchorMessageId;
  final DateTime? createdAt;
}

/// The thread card a stored user row stands for, or `null` for a message a
/// person wrote.
///
/// The gateway's annotation decides (`display_kind`, `display_metadata`). A
/// row without one is matched on the gateway's own header at the very start
/// of its text, so a person's message that quotes a report is left alone.
Object? threadCardForUserRow(Map<String, dynamic> row, String text, int index) {
  final rowId = _rowId(row) ?? 'index:$index';
  final kind = row['display_kind'];
  final metadata = row['display_metadata'];
  if (kind == null || kind == '' || kind == ThreadDisplayKind.message) {
    final message =
        (kind == ThreadDisplayKind.message
            ? ThreadMessageAnnotation.parse(metadata)
            : null) ??
        ThreadMessageAnnotation.fromScaffold(text, rowId: rowId);
    if (message != null) {
      return ChatThreadMessageItem(
        id: 'thread-message:$rowId',
        message: message,
      );
    }
  }
  final report = ThreadReportAnnotation.classify(
    content: text,
    displayKind: kind,
    displayMetadata: metadata,
  );
  if (report != null) {
    return ChatThreadReportItem(id: 'thread-report:$rowId', report: report);
  }
  return null;
}

/// A background process ending: the gateway's report to the agent, stored
/// as a `user` row the user never wrote (see [isProcessCompleteRow]). The
/// chat draws it as a one-line status row titled with the gateway's compact
/// `display_text`; the report itself is what the agent read, shown only in
/// the row's detail sheet when the user taps the row.
class ChatProcessCompleteItem {
  const ChatProcessCompleteItem({
    required this.id,
    required this.report,
    this.title,
  });

  final String id;

  /// The gateway's one-line title (`display_metadata.display_text`), or
  /// `null` when the row carries none.
  final String? title;

  /// The row's text: a string exactly as stored, structured content as its
  /// plain text. Empty when the row carries none.
  final String report;
}

/// The status row a stored user row stands for when the gateway typed it as
/// a background-process completion, or `null` otherwise.
///
/// Only the gateway's annotation counts: a row without
/// `display_kind: "process_complete"` is a message someone wrote, even if
/// its text reads like a process report. A typed row with no text is still
/// a completion.
ChatProcessCompleteItem? processCompleteItemForUserRow(
  Map<String, dynamic> row,
  int index,
) {
  if (!isProcessCompleteRow(row)) return null;
  final rowId = _rowId(row) ?? 'index:$index';
  final content = row['content'];
  return ChatProcessCompleteItem(
    id: 'process-complete:$rowId',
    title: processCompleteTitle(row),
    report: content is String ? content : messageContentToText(content),
  );
}

/// The gateway's one-line title of a process completion row
/// (`display_metadata.display_text`), or `null` when it has none. This, not
/// the report, is what the chat shows and exports.
String? processCompleteTitle(Map<String, dynamic> row) =>
    _displayText(row['display_metadata']);

/// The conversation as Markdown for sharing: a `#` [title], then a
/// [youHeading] or [hermesHeading] section per message with text.
///
/// A background process completion is the gateway's report, not the user's
/// words: it is exported as one quoted line with its title (or
/// [processFallback]), never as a "You" section and never with the report,
/// even when the report is empty.
String conversationExportText({
  required String title,
  required List<Map<String, dynamic>> messages,
  required String youHeading,
  required String hermesHeading,
  required String processFallback,
}) {
  final buffer = StringBuffer('# $title\n\n');
  for (final message in messages) {
    final role = message['role']?.toString();
    if (role != 'user' && role != 'assistant' && role != 'agent') continue;
    if (isProcessCompleteRow(message)) {
      buffer
        ..writeln('> ${processCompleteTitle(message) ?? processFallback}')
        ..writeln();
      continue;
    }
    if (isReviewSummaryRow(message)) {
      // The gateway's review record, not a reply: one quoted line.
      final review = GatewayNotice.fromStoredReviewRow(message);
      if (review != null) {
        buffer
          ..writeln('> ${review.headline ?? review.displayText}')
          ..writeln();
      }
      continue;
    }
    final text = stripToolResultText(messageContentToText(message['content']));
    // The referent block the app appended is context for the agent, never
    // the owner's words; it is not exported.
    final content = (role == 'user' ? stripReferentContext(text) : text).trim();
    if (content.isEmpty) continue;
    buffer
      ..writeln(role == 'user' ? youHeading : hermesHeading)
      ..writeln()
      ..writeln(content)
      ..writeln();
  }
  return buffer.toString().trim();
}

/// `display_text` of a row's `display_metadata`: a map, or the JSON text an
/// older gateway serves. One line, or `null` when absent or blank.
String? _displayText(Object? metadata) {
  Object? map = metadata;
  if (metadata is String && metadata.trimLeft().startsWith('{')) {
    try {
      map = jsonDecode(metadata);
    } on FormatException {
      return null;
    }
  }
  if (map is! Map) return null;
  final raw = map['display_text'];
  if (raw is! String) return null;
  final line = raw
      .replaceAll('\u0000', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return line.isEmpty ? null : line;
}

bool _sameThreadMessage(ThreadMessageAnnotation a, ThreadMessageAnnotation b) {
  if (a.messageId == b.messageId) return true;
  if (a.subagentId != b.subagentId || a.kind != b.kind) return false;
  return a.isQuestion
      ? a.questionId != null && a.questionId == b.questionId
      : a.text.trim() == b.text.trim();
}

/// The first non-empty line of [reasoning] with markdown markers removed, or
/// `null` when that line has no letters or digits.
String? reasoningHeadlineOf(String reasoning) {
  for (final rawLine in reasoning.split('\n')) {
    var line = rawLine.trim();
    if (line.isEmpty) continue;
    line = line
        // Heading, quote and list markers at the start of the line.
        .replaceFirst(RegExp(r'^(?:#{1,6}\s+|>+\s*|[-*+]\s+|\d+[.)]\s+)+'), '')
        .replaceAll(RegExp(r'\*+|`+|~~'), '')
        // Underscores only where they mark emphasis, so snake_case survives.
        .replaceAll(
          RegExp(r'(?<![\p{L}\p{N}])_+|_+(?![\p{L}\p{N}])', unicode: true),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(line)) return null;
    const maxLength = 160;
    return line.length <= maxLength
        ? line
        : '${line.substring(0, maxLength - 1)}…';
  }
  return null;
}

/// Groups runs of successful calls to the same tool (D5).
///
/// [entries] is one finished turn's steps in order: [ChatActivityStep]s and
/// message maps. Two or more consecutive completed tool steps with the same
/// tool name become one [ChatActivityGroupItem]. A failed step, a reasoning
/// row or a message ends the run and is passed through unchanged.
List<dynamic> groupActivitySteps(List<dynamic> entries) {
  final grouped = <dynamic>[];
  final run = <ChatActivityStep>[];

  void flush() {
    if (run.isEmpty) return;
    if (run.length == 1) {
      grouped.add(run.single);
    } else {
      grouped.add(
        ChatActivityGroupItem(
          id: '${run.first.id}:group',
          steps: List.unmodifiable(run),
        ),
      );
    }
    run.clear();
  }

  for (final entry in entries) {
    final activity = entry is ChatActivityStep ? entry.activity : null;
    final groupable =
        activity != null &&
        activity.phase == GatewayToolActivityPhase.completed;
    if (!groupable) {
      flush();
      grouped.add(entry);
      continue;
    }
    if (run.isNotEmpty &&
        run.first.activity!.name.toLowerCase() != activity.name.toLowerCase()) {
      flush();
    }
    run.add(entry as ChatActivityStep);
  }
  flush();
  return grouped;
}

/// How long a turn worked (D4): from the user message to the final answer,
/// using the stored `timestamp` of each when the server has one and the time
/// this device observed (`_turn_started_at`, `_turn_ended_at`) otherwise.
/// `null` when either end is unknown or they are out of order.
Duration? turnWorkDuration(
  Map<String, dynamic>? userMessage,
  Map<String, dynamic>? finalAnswer,
) {
  DateTime? at(Map<String, dynamic>? message, String observedKey) {
    if (message == null) return null;
    final stored = GatewayToolActivity.storedResultTime(message['timestamp']);
    if (stored != null) return stored;
    final observed = message[observedKey];
    return observed is DateTime ? observed.toUtc() : null;
  }

  final start = at(userMessage, '_turn_started_at');
  final end = at(finalAnswer, '_turn_ended_at');
  if (start == null || end == null || end.isBefore(start)) return null;
  return end.difference(start);
}

/// When a turn began: its user message's stored time, or the time this
/// device sent it.
/// The `delegation_id` each stored `delegate_task` result names, by its
/// tool call id (`{"status": "dispatched", "delegation_id": "deleg_…"}`).
Map<String, String> _delegationIdsByToolCall(
  List<Map<String, dynamic>> messages,
) {
  final out = <String, String>{};
  final pattern = RegExp(r'"delegation_id"\s*:\s*"([^"]+)"');
  for (final message in messages) {
    if (!isToolResultMessage(message)) continue;
    final callId = message['tool_call_id'];
    if (callId is! String || callId.isEmpty) continue;
    final match = pattern.firstMatch(messageContentToText(message['content']));
    if (match != null) out[callId] = match.group(1)!;
  }
  return out;
}

DateTime? _turnStart(Map<String, dynamic>? userMessage) {
  if (userMessage == null) return null;
  final stored = GatewayToolActivity.storedResultTime(userMessage['timestamp']);
  if (stored != null) return stored;
  final observed = userMessage['_turn_started_at'];
  return observed is DateTime ? observed.toUtc() : null;
}

/// When the turn opened by [userMessage] began, for the live Now line.
DateTime? turnStartOf(Map<String, dynamic>? userMessage) =>
    _turnStart(userMessage);

class _Turn {
  _Turn(this.index, {this.user, this.rawUser});

  /// Position of the turn's first message, the fallback for its id.
  final int index;

  /// What opens the turn as displayed (a user bubble, or the thread card a
  /// gateway-written row stands for), and the stored message it came from.
  final Object? user;
  final Map<String, dynamic>? rawUser;

  /// [ChatActivityStep]s and assistant message maps, in the order they
  /// happened.
  final List<dynamic> entries = [];

  /// A stored row of this turn carries the `text_only` mark.
  bool textOnly = false;

  bool get isEmpty => user == null && entries.isEmpty;
}

String? _rowId(Map<String, dynamic> message) {
  final id = message['id'] ?? message['message_id'];
  if (id is num) return 'message:$id';
  if (id is String && id.isNotEmpty) return 'message:$id';
  return null;
}

/// Public [row id][_rowId] of a message, used to anchor notices to the
/// message that was on screen when they arrived.
String? messageRowId(Map<String, dynamic> message) => _rowId(message);

/// Project a raw Hermes message list into the flat list the chat screen
/// renders.
///
/// Messages are first collected into turns: a user message, the ordered steps
/// the agent took (tool calls, reasoning, interim messages) and the final
/// answer. Each turn is then flattened (D1):
///
/// - a finished turn that used tools or reasoning: user bubble, a
///   [ChatTurnFold], its steps only when the user unfolded it (with runs of
///   one tool grouped into a [ChatActivityGroupItem]), then the final answer;
/// - a running turn, or one that ended without a final answer: user bubble,
///   then every step as its own [ChatActivityStep] or bubble; with
///   [liveSteps], the running turn's current step is one [ChatLiveStepItem];
/// - a plain reply: user bubble and answer.
///
/// Bubbles are `Map<String, dynamic>` carrying `_display_content` (tool-result
/// blocks stripped) and, for assistant replies, `_retry_prompt`. A
/// `GatewaySubagentActivity` list is appended last. [GatewayNotice]s keep
/// the slot they arrived in: each joins its turn right after the row its
/// [GatewayNotice.anchorMessageId] names (a stored message, or a live or
/// stored tool call), else at its [GatewayNotice.receivedAt] time. A folded
/// turn still shows them, after its final answer when they came after it.
/// One older than the loaded window waits for that history; only a notice
/// with no slot yet (nothing stored to compare with) trails the chat.
///
/// A user row the gateway wrote for a thread becomes a [ChatThreadReportItem]
/// or a [ChatThreadMessageItem] instead of a bubble, and one it typed
/// `process_complete` becomes a [ChatProcessCompleteItem]. Either way the
/// reply that follows offers no retry of the gateway's text. Each of [threads] is
/// listed in one [ChatThreadsStartedItem], placed after the turn that was
/// running when the thread started. [liveThreadMessages] not yet in the
/// stored history are appended as cards.
///
/// With [surfaces] on, a stored row annotated `display_kind: "ui_surface"`
/// becomes a [ChatSurfaceItem] in that row's place instead of a tool step,
/// and stays visible when its turn is folded. A row with the kind but no
/// usable metadata is an ordinary row. Each of [liveSurfaces] that no stored
/// row names yet is placed after the message it is anchored to. With
/// [surfaces] off (the default) the result is what it was before surfaces
/// existed, with one exception: a user row the gateway marked
/// `display_kind: "hidden"` never draws and is never retry text, whatever
/// [surfaces] says. [surfaceToolCalls] maps the id of a live tool call to the
/// surface it created: that call's row is drawn as the surface, so the live
/// transcript matches the stored one.
///
/// Stored tool-result messages consume [toolActivities] in order. An activity
/// left over (streamed, not yet stored) is placed after the message it is
/// anchored to (D2), or at the end when it has no anchor. The caller's list
/// is never mutated.
///
/// [turnActive] says the last turn is still running. [foldChoice] returns the
/// user's choice for a turn id: `true` unfolded, `false` folded, `null` for
/// the default (folded).
List<dynamic> buildChatDisplayItems({
  required List<Map<String, dynamic>> messages,
  List<GatewayToolActivity> toolActivities = const [],
  List<GatewaySubagentActivity> subagentActivities = const [],
  List<GatewayNotice> notices = const [],
  List<AgentThread> threads = const [],
  List<ThreadMessageAnnotation> liveThreadMessages = const [],
  bool surfaces = false,
  List<ChatLiveSurface> liveSurfaces = const [],
  Map<String, String> surfaceToolCalls = const {},
  List<ChatConnectionAnchor> connectionCards = const [],
  List<ChatApprovalAnchor> approvalCards = const [],
  bool turnActive = false,
  bool liveSteps = false,
  bool olderHistoryPending = false,
  bool? Function(String turnId)? foldChoice,
}) {
  // One activity per stored tool-result row, in order; the rest are live.
  final storedRowCount = messages.where(isToolResultMessage).length;
  final storedCount = storedRowCount < toolActivities.length
      ? storedRowCount
      : toolActivities.length;
  final live = toolActivities.sublist(storedCount);
  var storedIndex = 0;
  var liveIndex = 0;

  final turns = <_Turn>[];
  var current = _Turn(0);
  String? lastUserPrompt;

  ChatActivityStep toolStep(
    GatewayToolActivity activity, [
    Map<String, dynamic>? storedRow,
  ]) => ChatActivityStep.tool(
    id: activity.identity,
    activity: activity,
    storedRow: storedRow,
  );

  // Surfaces: each is drawn once, at its first stored row; a live one only
  // until a stored row names it.
  final storedSurfaceIds = <String>{};
  final placedSurfaceIds = <String>{};
  // A stored row may name its surface in `display_metadata`, or be the row
  // of a call the chat already tied to a surface (a history endpoint that
  // returns the row without its metadata).
  List<String> rowKeys(Map<String, dynamic> msg) {
    final callId = msg['tool_call_id'];
    return [if (callId is String && callId.isNotEmpty) callId, ?_rowId(msg)];
  }

  String? heldSurfaceId(Map<String, dynamic> msg) {
    if (!surfaces || surfaceToolCalls.isEmpty) return null;
    for (final key in rowKeys(msg)) {
      final surfaceId = surfaceToolCalls[key];
      if (surfaceId != null) return surfaceId;
    }
    return null;
  }

  if (surfaces) {
    for (final msg in messages) {
      final surfaceId =
          SurfaceRowAnnotation.ofRow(msg)?.surfaceId ?? heldSurfaceId(msg);
      if (surfaceId != null) storedSurfaceIds.add(surfaceId);
    }
  }

  /// A live tool call as its row, or as the surface it created.
  Object liveEntry(GatewayToolActivity activity) {
    final surfaceId = surfaces ? surfaceToolCalls[activity.toolId] : null;
    if (surfaceId != null &&
        !storedSurfaceIds.contains(surfaceId) &&
        placedSurfaceIds.add(surfaceId)) {
      return ChatSurfaceItem(surfaceId: surfaceId);
    }
    return toolStep(activity);
  }

  // Connection cards: each is drawn once, right after its tool call's row.
  final placedConnections = <String>{};
  final connectionsByCall = <String, List<ChatConnectionAnchor>>{};
  for (final card in connectionCards) {
    final call = card.toolCallId;
    if (call != null && call.isNotEmpty) {
      connectionsByCall.putIfAbsent(call, () => []).add(card);
    }
  }
  void addConnectionsForCall(Object? callId) {
    if (callId is! String || callId.isEmpty) return;
    for (final card in connectionsByCall[callId] ?? const []) {
      if (placedConnections.add(card.opId)) {
        current.entries.add(ChatConnectionCardItem(opId: card.opId));
      }
    }
  }

  // Notices anchored to a live tool call, filled with the other notices
  // below; each lands right after its call's row.
  final noticesAtLiveCall = <String, List<GatewayNotice>>{};
  // Approval cards anchored to a live tool call (the call waiting on the
  // answer), filled below; each lands directly below its call's row.
  final approvalsAtLiveCall = <String, List<ChatApprovalCardItem>>{};
  final placedApprovals = <String>{};
  void addLive(GatewayToolActivity activity) {
    current.entries.add(liveEntry(activity));
    addConnectionsForCall(activity.toolId);
    final callId = activity.toolId;
    if (callId != null && callId.isNotEmpty) {
      final key = GatewayNotice.callAnchor(callId);
      for (final card in approvalsAtLiveCall.remove(key) ?? const []) {
        if (placedApprovals.add(card.id)) current.entries.add(card);
      }
      final pending = noticesAtLiveCall.remove(key);
      if (pending != null) current.entries.addAll(pending);
    }
  }

  // Unstored activities anchored at or before message [index] belong here.
  // Start order is kept: one without an anchor holds back those after it,
  // and they all land at the end.
  void placeLiveUpTo(int index) {
    while (liveIndex < live.length) {
      final anchor = live[liveIndex].anchorMessageIndex;
      if (anchor == null || anchor > index) break;
      addLive(live[liveIndex++]);
    }
  }

  /// Where a surface placed by time goes: the index of the newest stored
  /// message not later than [at], `-2` when [at] is before every stored
  /// message, or `null` when no message has a time (the end).
  int? indexAtTime(DateTime at) {
    int? last;
    var any = false;
    for (final (index, message) in messages.indexed) {
      final time = GatewayToolActivity.storedResultTime(message['timestamp']);
      if (time == null) continue;
      any = true;
      if (!time.isAfter(at)) last = index;
    }
    if (!any) return null;
    return last ?? -2;
  }

  final pendingLiveSurfaces = <ChatLiveSurface>[];
  if (surfaces) {
    for (final surface in liveSurfaces) {
      if (storedSurfaceIds.contains(surface.surfaceId)) continue;
      final at = surface.createdAt;
      if (!surface.byTime || at == null) {
        pendingLiveSurfaces.add(surface);
        continue;
      }
      // Seen arriving after a message that is not stored yet: it stays
      // there until that message has a time to compare with.
      final anchor = surface.anchorMessageIndex;
      if (anchor != null &&
          anchor >= 0 &&
          anchor < messages.length &&
          GatewayToolActivity.storedResultTime(messages[anchor]['timestamp']) ==
              null) {
        pendingLiveSurfaces.add(
          ChatLiveSurface(
            surfaceId: surface.surfaceId,
            anchorMessageIndex: anchor,
          ),
        );
        continue;
      }
      var index = indexAtTime(at) ?? anchor;
      if (index == -2) {
        // Older than what is loaded: part of history still to be read, or,
        // with none, older than every message.
        if (olderHistoryPending) continue;
        index = -1;
      }
      pendingLiveSurfaces.add(
        ChatLiveSurface(
          surfaceId: surface.surfaceId,
          anchorMessageIndex: index,
        ),
      );
    }
  }
  void placeLiveSurfacesUpTo(int index) {
    pendingLiveSurfaces.removeWhere((surface) {
      final anchor = surface.anchorMessageIndex;
      if (anchor == null || anchor > index) return false;
      if (placedSurfaceIds.add(surface.surfaceId)) {
        current.entries.add(ChatSurfaceItem(surfaceId: surface.surfaceId));
      }
      return true;
    });
  }

  // A connection card whose tool call is not in the loaded history goes
  // after the message that was newest when it arrived, else by its time.
  final knownCalls = <String>{
    for (final msg in messages)
      if (msg['tool_call_id'] case final String id when id.isNotEmpty) id,
    for (final activity in toolActivities)
      if (activity.toolId case final String id when id.isNotEmpty) id,
  };
  // Approval cards use the same arrival-anchored placement; they share the
  // pending list, keyed by their item, so one stored row places both kinds
  // in arrival order.
  final pendingConnections = <(int?, String, Object)>[];
  final deferredConnections = <String>{};
  final callAnchorPrefix = GatewayNotice.callAnchor('');
  int? anchorIndexFor(String? anchorId, DateTime? at, String key) {
    int? index;
    if (anchorId != null) {
      final callId = anchorId.startsWith(callAnchorPrefix)
          ? anchorId.substring(callAnchorPrefix.length)
          : null;
      for (final (i, msg) in messages.indexed) {
        if (_rowId(msg) == anchorId ||
            (callId != null &&
                isToolResultMessage(msg) &&
                msg['tool_call_id'] == callId)) {
          index = i;
          break;
        }
      }
    }
    if (index == null && at != null) {
      index = indexAtTime(at);
      if (index == -2) {
        // Older than what is loaded: it belongs to history still to read.
        if (olderHistoryPending) {
          deferredConnections.add(key);
          return null;
        }
        index = -1;
      }
    }
    return index;
  }

  for (final card in connectionCards) {
    final call = card.toolCallId;
    if (call != null && knownCalls.contains(call)) continue;
    final index = anchorIndexFor(
      card.anchorMessageId,
      card.createdAt,
      card.opId,
    );
    if (deferredConnections.contains(card.opId)) continue;
    pendingConnections.add((
      index,
      card.opId,
      ChatConnectionCardItem(opId: card.opId),
    ));
  }
  final liveCallAnchors = <String>{
    for (final activity in live)
      if (activity.toolId case final String id when id.isNotEmpty)
        GatewayNotice.callAnchor(id),
  };
  final storedCallAnchors = <String>{
    for (final msg in messages)
      if (isToolResultMessage(msg))
        if (msg['tool_call_id'] case final String id when id.isNotEmpty)
          GatewayNotice.callAnchor(id),
  };
  for (final card in approvalCards) {
    final item = ChatApprovalCardItem(requestKey: card.requestKey);
    final anchor = card.anchorMessageId;
    // The call that asked is still running: the card goes directly below
    // its live row. Once stored, its result row places the card instead.
    if (anchor != null &&
        liveCallAnchors.contains(anchor) &&
        !storedCallAnchors.contains(anchor)) {
      approvalsAtLiveCall.putIfAbsent(anchor, () => []).add(item);
      continue;
    }
    final index = anchorIndexFor(anchor, card.createdAt, item.id);
    if (deferredConnections.contains(item.id)) continue;
    pendingConnections.add((index, item.id, item));
  }
  // Two cards anchored to the same row keep their arrival order.
  final arrival = {
    for (final card in connectionCards) card.opId: card.createdAt,
    for (final card in approvalCards)
      'approval:${card.requestKey}': card.createdAt,
  };
  final pendingOrder = {
    for (final (i, pending) in pendingConnections.indexed) pending.$2: i,
  };
  pendingConnections.sort((a, b) {
    final at = arrival[a.$2];
    final bt = arrival[b.$2];
    if (at != null && bt != null && at != bt) return at.compareTo(bt);
    return pendingOrder[a.$2]!.compareTo(pendingOrder[b.$2]!);
  });
  bool place(String key, Object item) {
    final placed = item is ChatApprovalCardItem
        ? placedApprovals.add(key)
        : placedConnections.add(key);
    if (placed) current.entries.add(item);
    return placed;
  }

  void placeConnectionsUpTo(int index) {
    pendingConnections.removeWhere((pending) {
      final (anchor, key, item) = pending;
      if (anchor == null || anchor > index) return false;
      place(key, item);
      return true;
    });
  }

  // Notices (Hermes reviews, background completions) keep the slot they
  // arrived in: right after the row their anchor names, a stored message or
  // a tool call (live or stored), else by their time. They join that turn,
  // so a later turn never moves them and folding never hides them.
  final noticeIndexByKey = <String, int>{};
  for (final (i, msg) in messages.indexed) {
    final rowId = _rowId(msg);
    if (rowId != null) noticeIndexByKey[rowId] = i;
    final callId = msg['tool_call_id'];
    if (isToolResultMessage(msg) && callId is String && callId.isNotEmpty) {
      noticeIndexByKey[GatewayNotice.callAnchor(callId)] = i;
    }
  }
  final liveCallKeys = <String>{
    for (final activity in live)
      if (activity.toolId case final String id when id.isNotEmpty)
        GatewayNotice.callAnchor(id),
  };
  // A review the gateway stored as a `review_summary` row is drawn at that
  // row: the stored record is canonical, so a live or saved copy of the same
  // review is not drawn a second time. Same review id decides; a stored row
  // without one (a history read that omits the row's metadata) takes, one
  // to one and in order, the first live or saved review with the same
  // receipt, and shows that copy (with its headline) in the row's place.
  final storedReviews = <int, GatewayNotice?>{};
  final storedReviewIds = <String>{};
  for (final (i, msg) in messages.indexed) {
    if (!isReviewSummaryRow(msg)) continue;
    final review = GatewayNotice.fromStoredReviewRow(
      msg,
      rowAnchor: _rowId(msg) ?? 'index:$i',
    );
    storedReviews[i] = review;
    if (review?.reviewId case final String id) storedReviewIds.add(id);
  }
  final consumedNotices = <int>{};
  for (final entry in storedReviews.entries) {
    final review = entry.value;
    if (review == null || review.reviewId != null) continue;
    for (final (n, notice) in notices.indexed) {
      if (consumedNotices.contains(n) ||
          notice.kind != GatewayNoticeKind.review ||
          (notice.reviewId != null &&
              storedReviewIds.contains(notice.reviewId)) ||
          notice.text != review.text) {
        continue;
      }
      consumedNotices.add(n);
      storedReviews[entry.key] = notice;
      break;
    }
  }
  final placedReviews = <String>{};
  final noticesAtIndex = <int, List<GatewayNotice>>{};
  final trailingNotices = <GatewayNotice>[];
  for (final (n, notice) in notices.indexed) {
    if (consumedNotices.contains(n)) continue;
    if (notice.reviewId case final String id
        when storedReviewIds.contains(id)) {
      continue;
    }
    final anchor = notice.anchorMessageId;
    final anchorIndex = anchor == null ? null : noticeIndexByKey[anchor];
    if (anchorIndex != null) {
      noticesAtIndex.putIfAbsent(anchorIndex, () => []).add(notice);
      continue;
    }
    if (anchor != null && liveCallKeys.contains(anchor)) {
      noticesAtLiveCall.putIfAbsent(anchor, () => []).add(notice);
      continue;
    }
    final at = notice.receivedAt;
    var index = at == null ? null : indexAtTime(at);
    // A row that is not loaded, with no time to place it by: it waits for
    // that row rather than drop to the bottom of the chat.
    if (index == null && anchor != null) continue;
    if (index == -2) {
      // Older than what is loaded: it belongs to history still to be read.
      if (olderHistoryPending) continue;
      index = -1;
    }
    if (index == null) {
      trailingNotices.add(notice);
    } else {
      noticesAtIndex.putIfAbsent(index, () => []).add(notice);
    }
  }
  void placeNoticesAt(int index) {
    final pending = noticesAtIndex.remove(index);
    if (pending != null) current.entries.addAll(pending);
  }

  // A surface that is older than every message comes before the first.
  placeNoticesAt(-1);
  placeLiveSurfacesUpTo(-1);
  placeConnectionsUpTo(-1);
  for (final (index, msg) in messages.indexed) {
    final rawRole = (msg['role'] as String?) ?? 'assistant';
    final role = rawRole == 'agent' ? 'assistant' : rawRole;
    final surfaceRow = surfaces ? SurfaceRowAnnotation.ofRow(msg) : null;
    final rowSurfaceId = surfaceRow?.surfaceId ?? heldSurfaceId(msg);
    final liftsSurface =
        rowSurfaceId != null && placedSurfaceIds.add(rowSurfaceId);
    ChatSurfaceItem surfaceItem() => ChatSurfaceItem(
      surfaceId: rowSurfaceId!,
      row: surfaceRow,
      rowKeys: rowKeys(msg),
    );
    if (isToolResultMessage(msg)) {
      if (surfaces && SurfaceTextOnly.isMarkedRow(msg)) current.textOnly = true;
      if (liftsSurface) {
        // The row still uses up its tool activity; the surface takes the
        // step's place.
        if (storedIndex < storedCount) {
          addConnectionsForCall(toolActivities[storedIndex].toolId);
          storedIndex++;
        }
        current.entries.add(surfaceItem());
      } else if (storedIndex < storedCount) {
        final activity = toolActivities[storedIndex++];
        current.entries.add(toolStep(activity, msg));
        addConnectionsForCall(activity.toolId);
      }
      addConnectionsForCall(msg['tool_call_id']);
      placeNoticesAt(index);
      placeLiveUpTo(index);
      placeLiveSurfacesUpTo(index);
      placeConnectionsUpTo(index);
      continue;
    }
    if (liftsSurface) {
      // A display-only row: the surface stands in for its text.
      current.entries.add(surfaceItem());
      placeNoticesAt(index);
      placeLiveUpTo(index);
      placeLiveSurfacesUpTo(index);
      placeConnectionsUpTo(index);
      continue;
    }
    // A stored review record is its improvement card, never a reply: it
    // joins the turn it followed and leaves retry text alone.
    if (isReviewSummaryRow(msg)) {
      final review = storedReviews[index];
      if (review != null && placedReviews.add(review.identity)) {
        current.entries.add(review);
      }
      placeNoticesAt(index);
      placeLiveUpTo(index);
      placeLiveSurfacesUpTo(index);
      placeConnectionsUpTo(index);
      continue;
    }
    // A background process ending opens a turn of the gateway's, even when
    // its report is empty or reads like tool output: the reply that follows
    // answers the gateway and never retries an earlier prompt of the user's.
    final process = processCompleteItemForUserRow(msg, index);
    if (process != null) {
      if (!current.isEmpty) turns.add(current);
      lastUserPrompt = null;
      current = _Turn(index, rawUser: msg, user: process);
      placeNoticesAt(index);
      placeLiveUpTo(index);
      placeLiveSurfacesUpTo(index);
      placeConnectionsUpTo(index);
      continue;
    }
    if (role == 'user' || role == 'assistant') {
      final content = stripToolResultText(messageContentToText(msg['content']));
      // Stored history ships reasoning under `reasoning`/`reasoning_content`;
      // live-streamed deltas land in `_gateway_reasoning`. Both render.
      final reasoning =
          msg['_gateway_reasoning']?.toString() ??
          msg['reasoning']?.toString() ??
          msg['reasoning_content']?.toString() ??
          '';
      final hasReasoning = role == 'assistant' && reasoning.trim().isNotEmpty;

      if (role == 'user' && content.isNotEmpty) {
        if (!current.isEmpty) turns.add(current);
        // A row the gateway marked `hidden` (the labelled block of a surface
        // action, its own scaffolding) starts a turn and draws nothing: the
        // reply follows with no bubble of the user's, and its text is never
        // offered for retry. This holds whether or not surfaces are on: the
        // row was not written by the user either way.
        final hidden = SurfaceFollowUpText.isHiddenRow(msg, content);
        // A thread report or message is its card.
        final card = hidden ? null : threadCardForUserRow(msg, content, index);
        // A gateway-written turn has no prompt of the user's to retry.
        lastUserPrompt = card == null && !hidden ? content : null;
        current = _Turn(
          index,
          rawUser: msg,
          user: hidden
              ? null
              : card ?? {...msg, 'role': role, '_display_content': content},
        );
      } else if (role == 'assistant') {
        if (hasReasoning) {
          current.entries.add(
            ChatActivityStep.reasoning(
              id: 'reasoning:${_rowId(msg) ?? index}',
              reasoning: reasoning,
              running:
                  content.isEmpty && msg['_gateway_pending_response'] == true,
            ),
          );
        }
        if (content.isNotEmpty) {
          current.entries.add({
            ...msg,
            'role': role,
            '_display_content': content,
            '_retry_prompt': ?lastUserPrompt,
          });
        }
      }
    }
    placeNoticesAt(index);
    placeLiveUpTo(index);
    placeLiveSurfacesUpTo(index);
    placeConnectionsUpTo(index);
  }
  // Activities with no anchor (or one past the end) trail the last turn.
  while (liveIndex < live.length) {
    addLive(live[liveIndex++]);
  }
  for (final surface in pendingLiveSurfaces) {
    if (placedSurfaceIds.add(surface.surfaceId)) {
      current.entries.add(ChatSurfaceItem(surfaceId: surface.surfaceId));
    }
  }
  // Cards whose call never appeared, and unanchored ones, trail the chat in
  // arrival order.
  for (final card in connectionCards) {
    if (deferredConnections.contains(card.opId)) continue;
    if (pendingConnections.any((pending) => pending.$2 == card.opId)) {
      continue;
    }
    if (placedConnections.add(card.opId)) {
      current.entries.add(ChatConnectionCardItem(opId: card.opId));
    }
  }
  for (final (_, key, item) in pendingConnections) {
    place(key, item);
  }
  pendingConnections.clear();
  // A notice whose slot is unknown yet (no stable row and no stored time
  // to compare with) is the newest thing in the chat; it gets a slot as
  // soon as the history it arrived after is stored.
  for (final cards in approvalsAtLiveCall.values) {
    for (final card in cards) {
      if (placedApprovals.add(card.id)) current.entries.add(card);
    }
  }
  for (final pending in noticesAtLiveCall.values) {
    current.entries.addAll(pending);
  }
  current.entries.addAll(trailingNotices);
  if (!current.isEmpty) turns.add(current);

  // Each thread's marker goes right after the call that started it
  // (thread-composer-tray D2): the delegate_task row whose stored result
  // names the thread's delegation. Without that row, the thread belongs to
  // the loaded turn it started in, after that turn's newest delegate_task
  // call (or its last step). A thread whose turn is not loaded has no
  // marker; it is never moved under the newest message.
  final markers = <int, Map<String, List<AgentThread>>>{};
  if (threads.isNotEmpty && turns.isNotEmpty) {
    final delegationOfCall = _delegationIdsByToolCall(messages);
    // toolCallId -> (turn, activity identity), and each turn's delegate calls.
    final callAt = <String, (int, String)>{};
    final delegateCalls = <int, List<GatewayToolActivity>>{};
    for (final (turnIndex, turn) in turns.indexed) {
      for (final entry in turn.entries) {
        if (entry is! ChatActivityStep || entry.isReasoning) continue;
        final activity = entry.activity!;
        final id = activity.toolId;
        if (id != null && id.isNotEmpty) {
          callAt[id] = (turnIndex, activity.identity);
        }
        if (activity.name == 'delegate_task') {
          delegateCalls.putIfAbsent(turnIndex, () => []).add(activity);
        }
      }
    }
    final callOfDelegation = <String, String>{
      for (final entry in delegationOfCall.entries) entry.value: entry.key,
    };
    final turnStarts = [for (final turn in turns) _turnStart(turn.rawUser)];
    for (final thread in threads) {
      int? owner;
      String? anchor;
      final call = callOfDelegation[thread.delegationId];
      final placed = call == null ? null : callAt[call];
      if (placed != null) {
        (owner, anchor) = placed;
      } else {
        final spawned = thread.spawnedAt;
        if (spawned == null) continue;
        final limit = spawned.add(const Duration(seconds: 2));
        for (var index = turns.length - 1; index >= 0; index--) {
          final start = turnStarts[index];
          if (start != null && !start.isAfter(limit)) {
            owner = index;
            break;
          }
        }
        // Before every loaded turn: its own turn is older history, unless
        // there is none to load.
        if (owner == null) {
          if (olderHistoryPending) continue;
          owner = 0;
        }
        final candidates = [
          for (final activity in delegateCalls[owner] ?? const [])
            if (activity.startedAt == null ||
                !activity.startedAt!.isAfter(limit))
              activity,
        ];
        anchor = candidates.isEmpty ? null : candidates.last.identity;
      }
      markers
          .putIfAbsent(owner, () => {})
          .putIfAbsent(anchor ?? '', () => [])
          .add(thread);
    }
  }
  ChatThreadsStartedItem startedCard(List<AgentThread> started) =>
      ChatThreadsStartedItem(
        id: 'threads-started:${started.first.id}',
        threads: List.unmodifiable(started),
      );

  /// [items] of one turn with its thread markers spliced in: each after
  /// the item that shows its anchor call, else after the turn's fold line,
  /// else before the final answer, else at the end.
  List<dynamic> withMarkers(
    List<dynamic> items,
    int turnIndex,
    Map<String, dynamic>? finalAnswer,
  ) {
    final groups = markers[turnIndex];
    if (groups == null) return items;
    final out = List<dynamic>.of(items);
    bool shows(Object? item, String anchor) => switch (item) {
      ChatActivityStep(:final activity?) => activity.identity == anchor,
      ChatActivityGroupItem(:final steps) => steps.any(
        (step) => step.activity?.identity == anchor,
      ),
      ChatLiveStepItem(:final calls) => calls.any(
        (step) => step.activity?.identity == anchor,
      ),
      _ => false,
    };
    for (final MapEntry(key: anchor, value: started) in groups.entries) {
      var at = anchor.isEmpty ? -1 : out.indexWhere((i) => shows(i, anchor));
      if (at < 0) at = out.indexWhere((i) => i is ChatTurnFold);
      if (at < 0 && finalAnswer != null) {
        final answerAt = out.indexWhere((i) => identical(i, finalAnswer));
        if (answerAt >= 0) at = answerAt - 1;
      }
      // Several markers after one item keep their start order.
      var insertAt = at < 0 ? out.length : at + 1;
      while (insertAt < out.length && out[insertAt] is ChatThreadsStartedItem) {
        insertAt++;
      }
      out.insert(insertAt, startedCard(started));
    }
    return out;
  }

  final displayItems = <dynamic>[];
  for (final (turnIndex, turn) in turns.indexed) {
    final running = turnActive && turnIndex == turns.length - 1;
    if (turn.user != null) displayItems.add(turn.user);
    // A finished text-only turn says so once, under its reply.
    final userRowId = turn.rawUser == null ? null : _rowId(turn.rawUser!);
    final textOnlyMark = turn.textOnly && !running
        ? ChatTextOnlyMarkItem(
            id: 'text-only:${userRowId ?? 'turn:${turn.index}'}',
          )
        : null;
    final turnItemsStart = displayItems.length;

    // Surfaces created after the last text do not hide the final answer.
    var bodyEnd = turn.entries.length;
    while (bodyEnd > 0 && _staysUnfolded(turn.entries[bodyEnd - 1])) {
      bodyEnd--;
    }
    final trailingSurfaces = turn.entries.sublist(bodyEnd);
    final last = bodyEnd == 0 ? null : turn.entries[bodyEnd - 1];
    final finalAnswer =
        !running &&
            last is Map<String, dynamic> &&
            last['_gateway_interim'] != true
        ? last
        : null;
    final steps = finalAnswer == null
        ? turn.entries
        : turn.entries.sublist(0, bodyEnd - 1);
    final activitySteps = steps.whereType<ChatActivityStep>().toList();

    if (finalAnswer == null || activitySteps.isEmpty) {
      // Running, interrupted, or a reply that needed no tools: nothing folds.
      // A running turn shows its current step as one live card.
      displayItems.addAll(
        withMarkers(
          running && liveSteps
              ? withLiveStep(turn.entries)
              : _withTextOnlyMark(turn.entries, textOnlyMark),
          turnIndex,
          null,
        ),
      );
      continue;
    }

    final toolSteps = activitySteps.where((step) => !step.isReasoning);
    final firstToolStep = toolSteps.isEmpty ? null : toolSteps.first;
    final firstTool = firstToolStep?.activity;
    final storedId = turn.rawUser == null ? null : _rowId(turn.rawUser!);
    final firstRowId = firstToolStep?.storedRow == null
        ? null
        : _rowId(firstToolStep!.storedRow!);
    final turnId =
        storedId ?? firstRowId ?? firstTool?.identity ?? 'turn:${turn.index}';
    final firstToolId = firstTool?.toolId;
    // Earlier ids of this turn: a choice made under one of them still
    // applies until the caller has carried it over to [turnId].
    final aliases = <String>[
      if ((storedId ?? firstRowId) != null && firstTool != null) ...{
        if (firstToolId != null && firstToolId.isNotEmpty) 'tool:$firstToolId',
        firstTool.identity,
      },
    ];
    var choice = foldChoice?.call(turnId);
    for (final alias in aliases) {
      choice ??= foldChoice?.call(alias);
    }
    final unfolded = choice ?? false;

    displayItems.add(
      ChatTurnFold(
        id: turnId,
        aliases: aliases,
        unfolded: unfolded,
        duration: turnWorkDuration(turn.rawUser, finalAnswer),
        stepCount: activitySteps.length,
        failureCount: activitySteps.where((step) => step.isFailed).length,
      ),
    );
    if (unfolded) {
      displayItems.addAll(groupActivitySteps(steps));
    } else {
      // A folded turn keeps its surfaces and connection cards visible, in
      // their order.
      displayItems.addAll(steps.where(_staysUnfolded));
    }
    displayItems.add(finalAnswer);
    if (textOnlyMark != null) displayItems.add(textOnlyMark);
    displayItems.addAll(trailingSurfaces);
    final turnItems = displayItems.sublist(turnItemsStart);
    displayItems
      ..removeRange(turnItemsStart, displayItems.length)
      ..addAll(withMarkers(turnItems, turnIndex, finalAnswer));
  }
  // Threads with no turn to belong to (an empty chat) still get their card.
  if (turns.isEmpty && threads.isNotEmpty) {
    displayItems.add(startedCard(threads));
  }

  if (liveThreadMessages.isNotEmpty) {
    final stored = [
      for (final item in displayItems.whereType<ChatThreadMessageItem>())
        item.message,
    ];
    for (final message in liveThreadMessages) {
      if (stored.any((other) => _sameThreadMessage(other, message))) continue;
      displayItems.add(
        ChatThreadMessageItem(
          id: 'thread-message:live:${message.messageId}',
          message: message,
          stored: false,
        ),
      );
    }
  }

  if (subagentActivities.isNotEmpty) {
    displayItems.add(List<GatewaySubagentActivity>.from(subagentActivities));
  }

  return displayItems;
}

/// [entries] with [mark] right after the last assistant reply, or at the
/// end when there is none. [entries] itself when [mark] is `null`.
List<dynamic> _withTextOnlyMark(
  List<dynamic> entries,
  ChatTextOnlyMarkItem? mark,
) {
  if (mark == null) return entries;
  final reply = entries.lastIndexWhere(
    (entry) => entry is Map<String, dynamic> && entry['role'] == 'assistant',
  );
  return List<dynamic>.of(entries)
    ..insert(reply < 0 ? entries.length : reply + 1, mark);
}

/// Items a folded turn still shows: surfaces, connection cards, approval
/// cards (a request waiting for the user must never hide inside a fold) and
/// notices.
bool _staysUnfolded(Object? entry) =>
    entry is ChatSurfaceItem ||
    entry is ChatConnectionCardItem ||
    entry is ChatApprovalCardItem ||
    entry is GatewayNotice;

/// The message a chat list item draws as a bubble, or `null` when the item is
/// not a message. The list builder draws nothing for `null`, so an item kind
/// it does not know can never throw.
Map<String, dynamic>? chatBubbleMessage(Object? item) =>
    item is Map<String, dynamic> ? item : null;
