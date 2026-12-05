import 'dart:convert';

import '../models/gateway_activity.dart';
import '../services/thread_wire.dart';
import 'chat_display_items.dart';
import 'message_content.dart';
import 'tool_activity_summary.dart';

/// What a thread did, in the shape the chat's display projection takes: a
/// message list and the tool calls that belong to it.
class ThreadTranscript {
  const ThreadTranscript({
    this.messages = const [],
    this.activities = const [],
    this.task,
  });

  static const empty = ThreadTranscript();

  /// Stored rows, or rows rebuilt from a live tail. The first user message,
  /// when present, is the task the coordinator gave the thread.
  final List<Map<String, dynamic>> messages;
  final List<GatewayToolActivity> activities;

  /// The task text, when the transcript carries it.
  final String? task;

  bool get isEmpty =>
      activities.isEmpty &&
      !messages.any((message) => message[taskMarker] != true);

  /// Marks the message that holds the task rather than something to show as
  /// a bubble.
  static const taskMarker = '_thread_task';

  /// The chat's display items for this transcript.
  ///
  /// [running] shows every step as its own row. A finished transcript folds
  /// each turn's steps behind its "Worked for…" line, unfolded unless
  /// [foldChoice] says otherwise: the thread view exists to show the work.
  List<dynamic> displayItems({
    required bool running,
    bool? Function(String turnId)? foldChoice,
  }) => buildChatDisplayItems(
    messages: messages,
    toolActivities: activities,
    turnActive: running,
    // A running thread shows its current step as one live card, as the
    // chat does; a transcript without steps keeps plain rows.
    liveSteps: running,
    foldChoice: (turnId) => foldChoice?.call(turnId) ?? true,
  );

  /// A transcript from the child session's stored rows.
  factory ThreadTranscript.fromHistory(List<Map<String, dynamic>> rows) {
    final messages = [
      for (final row in rows) _withoutEchoedReasoning(Map.from(row)),
    ];
    String? task;
    for (final message in messages) {
      if (message['role'] != 'user' || isToolResultMessage(message)) continue;
      // A finished process is the gateway's report, never the task.
      if (isProcessCompleteRow(message)) continue;
      final text = messageContentToText(message['content']).trim();
      if (text.isEmpty) continue;
      message[taskMarker] = true;
      task = text;
      break;
    }
    return ThreadTranscript(
      messages: messages,
      activities: toolActivitiesFromStoredMessages(messages),
      task: task,
    );
  }

  /// A transcript from `subagent.transcript`: the worker's stored rows as
  /// the gateway's history projection gives them (past-tense labels, steps),
  /// then the calls it is running now, so the view can show the step's live
  /// card the way the chat does.
  factory ThreadTranscript.fromProjected(
    ThreadTranscriptSnapshot snapshot, {
    String? fallbackTask,
  }) {
    final messages = <Map<String, dynamic>>[];
    for (final row in snapshot.messages) {
      final message = Map<String, dynamic>.from(row);
      // The projection carries a message's words as `text`.
      if (message['content'] == null && message['text'] is String) {
        message['content'] = message['text'];
      }
      messages.add(_withoutEchoedReasoning(message));
    }
    // A worker's sentence that tool calls follow is a step's interim text,
    // as live frames mark it: the step's live card then says it once
    // instead of the message saying it again above the card.
    var callsFollow = snapshot.liveTools.isNotEmpty;
    for (var i = messages.length - 1; i >= 0; i--) {
      final message = messages[i];
      if (isToolResultMessage(message)) {
        callsFollow = true;
      } else if (message['role'] == 'assistant' && callsFollow) {
        message['_gateway_interim'] = true;
      } else if (message['role'] == 'user') {
        callsFollow = false;
      }
    }
    String? task;
    for (final message in messages) {
      if (message['role'] != 'user' || isToolResultMessage(message)) continue;
      if (isProcessCompleteRow(message)) continue;
      final text = messageContentToText(message['content']).trim();
      if (text.isEmpty) continue;
      message[taskMarker] = true;
      task = text;
      break;
    }
    if (messages.isEmpty && snapshot.liveTools.isNotEmpty) {
      messages.add({
        'role': 'user',
        'content': fallbackTask ?? '',
        taskMarker: true,
      });
    }
    final activities = toolActivitiesFromStoredMessages(messages);
    final liveStep = snapshot.liveStep;
    final stepWire = liveStep == null
        ? null
        : {'id': liveStep.id, 'text': ?liveStep.text, 'calls': liveStep.calls};
    for (final tool in snapshot.liveTools) {
      final name = tool['name'] is String ? tool['name'] as String : 'tool';
      final toolId = tool['tool_id'] is String
          ? tool['tool_id'] as String
          : null;
      final args = tool['args'] is Map
          ? (tool['args'] as Map).cast<String, dynamic>()
          : null;
      final display = ToolCallDisplay.fromMap(tool);
      activities.add(
        GatewayToolActivity(
          name: name,
          phase: GatewayToolActivityPhase.running,
          toolId: toolId,
          summary:
              (args == null ? null : toolActivitySummary(name, args)) ??
              (tool['context'] is String ? tool['context'] as String : null),
          detail: args == null || args.isEmpty ? null : jsonEncode(args),
          anchorMessageIndex: messages.length - 1,
          purpose: display?.purpose,
          actionCategory: display?.category,
          step: display?.step ?? ToolStepInfo.parse(stepWire),
        ),
      );
    }
    return ThreadTranscript(
      messages: messages,
      activities: activities,
      task: task ?? fallbackTask,
    );
  }

  /// [row] without its reasoning when it also says something: a worker's
  /// reasoning is a summary of the sentence it then writes, and the thread
  /// page shows that sentence once, as the message.
  static Map<String, dynamic> _withoutEchoedReasoning(
    Map<String, dynamic> row,
  ) {
    if (row['role'] != 'assistant') return row;
    final content = messageContentToText(row['content']).trim();
    if (content.isEmpty) return row;
    return row
      ..remove('reasoning')
      ..remove('reasoning_content');
  }

  /// The role of the first line after [index] that is not reasoning, or null.
  static String? _nextSpokenRole(List<ThreadTailLine> lines, int index) {
    for (var next = index + 1; next < lines.length; next++) {
      final role = lines[next].role;
      if (role != 'think') return role;
    }
    return null;
  }

  /// A transcript from a live tail (`subagent.tail`).
  ///
  /// The tail is the last 16 KB of an operational log: one line per event,
  /// each cut to a few hundred characters. [fallbackTask] stands in for the
  /// kickoff line when the window no longer reaches back to it.
  factory ThreadTranscript.fromTail(
    List<ThreadTailLine> lines, {
    String? fallbackTask,
  }) {
    String? task;
    final messages = <Map<String, dynamic>>[];
    final activities = <GatewayToolActivity>[];

    // The projection anchors a live tool call to the message before it, so
    // the task always occupies index 0.
    void ensureTask() {
      if (messages.isNotEmpty) return;
      messages.add({
        'role': 'user',
        'content': task ?? fallbackTask ?? '',
        taskMarker: true,
      });
    }

    for (final (index, line) in lines.indexed) {
      switch (line.role) {
        case 'user':
          if (messages.isEmpty) {
            var text = line.text;
            if (text.startsWith('kickoff: ')) {
              text = text.substring('kickoff: '.length);
            }
            task = text;
          }
          ensureTask();
        case 'assistant':
          ensureTask();
          messages.add({
            'role': 'assistant',
            'content': line.text,
            '_gateway_interim': true,
          });
        case 'think':
          // The model's reasoning summary of the sentence it then says: show
          // the sentence once, as the message.
          if (_nextSpokenRole(lines, index) == 'assistant') continue;
          ensureTask();
          messages.add({
            'role': 'assistant',
            'content': '',
            '_gateway_reasoning': line.text,
          });
        case 'tool':
          final start = line.toolStart;
          if (start == null) continue;
          ensureTask();
          activities.add(
            GatewayToolActivity(
              name: start.name,
              phase: GatewayToolActivityPhase.running,
              identity: 'tail:$index',
              summary: _tailSummary(start.name, start.args),
              detail: start.args.isEmpty ? null : start.args,
              anchorMessageIndex: messages.length - 1,
            ),
          );
        case 'result':
          final result = line.toolResult;
          if (result == null) continue;
          final open = activities.lastIndexWhere(
            (activity) =>
                !activity.isTerminal &&
                activity.name.toLowerCase() == result.name.toLowerCase(),
          );
          if (open < 0) continue;
          final started = activities[open];
          activities[open] = GatewayToolActivity(
            name: started.name,
            phase: result.isError
                ? GatewayToolActivityPhase.failed
                : GatewayToolActivityPhase.completed,
            identity: started.identity,
            summary: started.summary,
            detail: result.isError && result.result.isNotEmpty
                ? result.result
                : started.detail,
            durationSeconds: result.seconds,
            anchorMessageIndex: started.anchorMessageIndex,
          );
      }
    }
    if (lines.isNotEmpty) ensureTask();
    return ThreadTranscript(
      messages: messages,
      activities: activities,
      task: task ?? fallbackTask,
    );
  }

  static String? _tailSummary(String name, String args) {
    if (args.isEmpty) return null;
    if (args.startsWith('{')) {
      try {
        final decoded = jsonDecode(args);
        if (decoded is Map) {
          final summary = toolActivitySummary(
            name,
            decoded.cast<String, dynamic>(),
          );
          if (summary != null) return summary;
        }
      } on FormatException {
        // A preview cut mid-way is not JSON; fall through to the raw text.
      }
    }
    return previewSummary(
      name,
      args.length <= 120 ? args : '${args.substring(0, 119)}…',
    );
  }
}

/// One tool activity per stored tool-result row, in order: the same reading
/// of history the main chat uses for its activity rows.
List<GatewayToolActivity> toolActivitiesFromStoredMessages(
  List<Map<String, dynamic>> messages,
) {
  final activities = <GatewayToolActivity>[];
  // Stored tool-result rows reference their call by tool_call_id but ship no
  // args; join the assistant message's tool_calls to recover them.
  final argsByToolCallId = toolCallArgsById(messages);
  final displayByToolCallId = toolCallDisplayById(messages);
  for (final message in messages) {
    if (!isToolResultMessage(message)) continue;
    final name =
        (message['name'] as String?) ??
        (message['tool_name'] as String?) ??
        (message['toolCallName'] as String?) ??
        '';
    final toolCallId = (message['tool_call_id'] as String?) ?? '';
    var toolName = name;
    if (toolName.isEmpty) {
      final content = messageContentToText(message['content']);
      toolName =
          RegExp(r'source="([^"]+)"').firstMatch(content)?.group(1) ?? '';
    }
    activities.add(
      GatewayToolActivity.fromStoredResult(
        toolId: toolCallId.isEmpty ? null : toolCallId,
        name: toolName.isEmpty ? 'tool' : toolName,
        timestamp: message['timestamp'],
        args:
            argsByToolCallId[toolCallId] ??
            (message['args'] is Map
                ? (message['args'] as Map).cast<String, dynamic>()
                : null),
        contextPreview: message['context'] is String
            ? message['context'] as String
            : null,
        resultContent: messageContentToText(message['content']),
        display: displayByToolCallId[toolCallId],
      ),
    );
  }
  return activities;
}
