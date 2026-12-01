import 'dart:convert';

import '../models/gateway_activity.dart';
import 'chat_display_items.dart';

// The worker page's reading of a transcript (hmy-al2t): what the worker
// said comes first, the tools it ran fold into one compact row per run.
// The main chat keeps its own projection; this only reshapes the items
// `buildChatDisplayItems` already made for a thread.

/// The tool a worker uses to send its parent chat an update or a question.
const threadCheckpointTool = 'message_parent';

/// A run of finished tool calls in a worker transcript, drawn as one row.
/// Tapping it opens every call, with its details, in the activity sheet.
class ThreadToolRunItem {
  const ThreadToolRunItem({required this.id, required this.steps});

  /// Stable while the run grows: the id of its first call.
  final String id;
  final List<ChatActivityStep> steps;

  /// The run as a group, for the activity detail sheet.
  ChatActivityGroupItem get group =>
      ChatActivityGroupItem(id: id, steps: steps);
}

/// An update or question the worker sent its parent chat (`message_parent`),
/// shown as the worker's own words. [text] is exactly the text the worker
/// sent, as far as the transcript holds it; [truncated] says the live tail
/// cut it short.
class ThreadCheckpointItem {
  const ThreadCheckpointItem({
    required this.id,
    required this.step,
    required this.question,
    required this.text,
    this.truncated = false,
  });

  final String id;

  /// The tool call it came from, for its details.
  final ChatActivityStep step;
  final bool question;
  final String text;
  final bool truncated;
}

/// Reshapes a worker transcript's display [items]:
///
/// - each `message_parent` call whose text the transcript holds becomes a
///   [ThreadCheckpointItem];
/// - two or more consecutive finished tool rows (single calls or
///   same-tool groups) become one [ThreadToolRunItem];
/// - a running call, a failed call, reasoning, messages, fold lines and
///   everything else stay as they are and end a run.
///
/// [argsByToolCallId] holds the arguments of stored calls (their result
/// rows carry none); live calls keep their argument preview in
/// [GatewayToolActivity.detail]. Nothing is invented: a call whose text
/// cannot be read stays an ordinary tool row.
List<dynamic> compactThreadDisplayItems(
  List<dynamic> items, {
  Map<String, Map<String, dynamic>> argsByToolCallId = const {},
}) {
  final out = <dynamic>[];
  final runItems = <dynamic>[];
  final runSteps = <ChatActivityStep>[];

  void flush() {
    if (runItems.length == 1) {
      out.add(runItems.single);
    } else if (runItems.isNotEmpty) {
      out.add(
        ThreadToolRunItem(
          id: '${runSteps.first.id}:run',
          steps: List.unmodifiable(runSteps),
        ),
      );
    }
    runItems.clear();
    runSteps.clear();
  }

  ThreadCheckpointItem? checkpoint(ChatActivityStep step) {
    final activity = step.activity;
    if (activity == null || activity.name != threadCheckpointTool) return null;
    if (activity.isFailed) return null;
    final read = _checkpointText(activity, argsByToolCallId);
    if (read == null) return null;
    return ThreadCheckpointItem(
      id: 'checkpoint:${step.id}',
      step: step,
      question: read.question,
      text: read.text,
      truncated: read.truncated,
    );
  }

  bool compactable(ChatActivityStep step) {
    final activity = step.activity;
    return activity != null && activity.isTerminal && !activity.isFailed;
  }

  for (final item in items) {
    if (item is ChatActivityStep && !item.isReasoning) {
      final point = checkpoint(item);
      if (point != null) {
        flush();
        out.add(point);
      } else if (compactable(item)) {
        runItems.add(item);
        runSteps.add(item);
      } else {
        flush();
        out.add(item);
      }
      continue;
    }
    if (item is ChatActivityGroupItem) {
      final points = [for (final step in item.steps) checkpoint(step)];
      if (points.every((point) => point != null)) {
        flush();
        out.addAll(points);
      } else {
        runItems.add(item);
        runSteps.addAll(item.steps);
      }
      continue;
    }
    flush();
    out.add(item);
  }
  flush();
  return out;
}

({bool question, String text, bool truncated})? _checkpointText(
  GatewayToolActivity activity,
  Map<String, Map<String, dynamic>> argsByToolCallId,
) {
  final toolId = activity.toolId;
  final stored = toolId == null ? null : argsByToolCallId[toolId];
  if (stored != null) return _fromArgs(stored, truncated: false);

  final raw = activity.detail?.trim();
  if (raw == null || !raw.startsWith('{')) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map) {
      return _fromArgs(decoded.cast<String, dynamic>(), truncated: false);
    }
  } on FormatException {
    // The live tail cuts long arguments; read what is there.
  }
  final kind = RegExp(r'"kind"\s*:\s*"(update|question)"').firstMatch(raw);
  final start = RegExp(r'"text"\s*:\s*"').firstMatch(raw);
  if (start == null) return null;
  final buffer = StringBuffer();
  var index = start.end;
  var closed = false;
  while (index < raw.length) {
    final char = raw[index];
    if (char == '"') {
      closed = true;
      break;
    }
    if (char == r'\') {
      if (index + 1 >= raw.length) break;
      final next = raw[index + 1];
      if (next == 'u') {
        if (index + 6 > raw.length) break;
        final code = int.tryParse(
          raw.substring(index + 2, index + 6),
          radix: 16,
        );
        if (code == null) break;
        buffer.writeCharCode(code);
        index += 6;
        continue;
      }
      buffer.write(switch (next) {
        'n' => '\n',
        't' => '\t',
        'r' => '',
        _ => next,
      });
      index += 2;
      continue;
    }
    buffer.write(char);
    index++;
  }
  final text = buffer.toString().trim();
  if (text.isEmpty) return null;
  // A preview the tail cut may end on a partial "…" of its own.
  return (
    question: kind?.group(1) == 'question',
    text: text,
    truncated: !closed,
  );
}

({bool question, String text, bool truncated})? _fromArgs(
  Map<String, dynamic> args, {
  required bool truncated,
}) {
  final text = args['text'];
  if (text is! String || text.trim().isEmpty) return null;
  return (
    question: args['kind'] == 'question',
    text: text.trim(),
    truncated: truncated,
  );
}
