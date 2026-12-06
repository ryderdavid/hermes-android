import 'dart:convert';

import '../utils/tool_activity_summary.dart';

/// What a tool call does, as the gateway classified it (`action_category`
/// on live tool events and stored history). Picks the row's icon from a
/// small allowlist; anything else is ignored and the tool-class icon stays.
enum ToolActionCategory {
  readSkill('read_skill'),
  inspectImage('inspect_image'),
  search('search'),
  fileBug('file_bug'),
  command('command'),
  read('read'),
  edit('edit'),
  web('web'),
  browser('browser'),
  code('code'),
  other('other');

  const ToolActionCategory(this.wire);

  /// The gateway's spelling.
  final String wire;

  /// The allowlisted category for a gateway value, or `null` for an absent,
  /// unknown or malformed one.
  static ToolActionCategory? parse(Object? raw) {
    if (raw is! String) return null;
    final value = raw.trim().toLowerCase();
    for (final category in values) {
      if (category.wire == value) return category;
    }
    return null;
  }

  /// Calls whose action is unambiguous from the tool alone, so an older
  /// gateway that sends no category still gets the action's icon.
  static ToolActionCategory? forTool(String toolName) =>
      switch (toolName.toLowerCase()) {
        'skill_view' => ToolActionCategory.readSkill,
        'vision_analyze' => ToolActionCategory.inspectImage,
        _ => null,
      };
}

/// The gateway's optional display metadata for one tool call: a concise
/// purpose ("Checking for an existing bug report") and an allowlisted
/// [ToolActionCategory]. Read from the flat `purpose` / `action_category`
/// fields; both are display-only and never change the call's state.
class ToolCallDisplay {
  static const maxPurposeLength = 120;

  final String? purpose;

  /// The same purpose in the past tense, for the finished row ("Read x").
  final String? purposeDone;
  final ToolActionCategory? category;

  /// The step the call belonged to (gateway `step` / stored `tool_step`).
  final ToolStepInfo? step;

  const ToolCallDisplay({
    this.purpose,
    this.purposeDone,
    this.category,
    this.step,
  });

  bool get isEmpty =>
      purpose == null &&
      purposeDone == null &&
      category == null &&
      step == null;

  /// The display fields of a tool event, tool-result row or `tool_calls`
  /// entry, or `null` when it carries none this build can use.
  ///
  /// A stored tool-result row may also carry the gateway's accepted
  /// enrichment under `display_metadata.tool_activity` (a map, or JSON text):
  /// the raw REST history read ships only that, while `session.resume`
  /// flattens it into `purpose` / `action_category`. The stored enrichment
  /// wins over flat fields, as it does in the gateway's own projection.
  static ToolCallDisplay? fromMap(Map<dynamic, dynamic>? data) {
    if (data == null) return null;
    final stored = _storedEnrichment(data['display_metadata']);
    final storedPurpose = cleanPurpose(stored?['purpose']);
    final storedCategory = ToolActionCategory.parse(stored?['action_category']);
    final display = ToolCallDisplay(
      purpose: storedPurpose ?? cleanPurpose(data['purpose']),
      // A stored enrichment's purpose has no finished form beside it; the
      // flat one belongs to the flat purpose, so only use it with that.
      purposeDone: storedPurpose == null
          ? cleanPurpose(data['purpose_done'])
          : null,
      category:
          storedCategory ?? ToolActionCategory.parse(data['action_category']),
      step:
          ToolStepInfo.parse(data['step']) ??
          ToolStepInfo.parse(
            _storedMap(data['display_metadata'])?['tool_step'],
          ),
    );
    return display.isEmpty ? null : display;
  }

  /// `display_metadata.tool_activity` of a stored row (gateway
  /// `agent/tool_activity.py` `METADATA_KEY`), or `null`.
  static Map<dynamic, dynamic>? _storedEnrichment(Object? metadata) {
    final stored = _storedMap(metadata)?['tool_activity'];
    return stored is Map ? stored : null;
  }

  /// A row's `display_metadata` as a map (it may arrive as JSON text).
  static Map<dynamic, dynamic>? _storedMap(Object? metadata) {
    Object? map = metadata;
    if (metadata is String && metadata.trimLeft().startsWith('{')) {
      try {
        map = jsonDecode(metadata);
      } on FormatException {
        return null;
      }
    }
    return map is Map ? map : null;
  }

  /// A one-line purpose: control characters removed, whitespace collapsed,
  /// capped at [maxPurposeLength]. `null` when nothing usable remains.
  static String? cleanPurpose(Object? raw) {
    if (raw is! String) return null;
    final line = raw
        .replaceAll(RegExp(r'[\u0000-\u001f\u007f]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (line.isEmpty) return null;
    return line.length <= maxPurposeLength
        ? line
        : '${line.substring(0, maxPurposeLength - 1)}…';
  }
}

/// The step a tool call belongs to (hmy-gz1l.1): the model's one-sentence
/// narration ([text], `null` when it wrote none) and the number of calls the
/// step holds so far ([calls]). Calls with the same [id] in one turn share a
/// live card.
class ToolStepInfo {
  const ToolStepInfo({required this.id, this.text, required this.calls});

  final String id;
  final String? text;
  final int calls;

  static ToolStepInfo? parse(Object? raw) {
    Object? map = raw;
    if (raw is String && raw.trimLeft().startsWith('{')) {
      try {
        map = jsonDecode(raw);
      } on FormatException {
        return null;
      }
    }
    if (map is! Map) return null;
    final id = map['id'];
    final calls = map['calls'];
    if (id is! String || id.isEmpty || calls is! num) return null;
    final rawText = map['text'];
    final flat = rawText is String
        ? rawText
              .replaceAll(RegExp(r'[\u0000-\u001f\u007f]'), ' ')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim()
        : '';
    final text = flat.isEmpty
        ? null
        : flat.length <= 160
        ? flat
        : '${flat.substring(0, 159)}…';
    return ToolStepInfo(id: id, text: text, calls: calls.toInt());
  }

  @override
  bool operator ==(Object other) =>
      other is ToolStepInfo &&
      other.id == id &&
      other.text == text &&
      other.calls == calls;

  @override
  int get hashCode => Object.hash(id, text, calls);
}

/// Display fields per tool call id, read from stored history: the flat
/// `purpose` / `action_category` on the assistant's `tool_calls[]` entries
/// and on tool-result rows (the result row wins when both carry a field).
Map<String, ToolCallDisplay> toolCallDisplayById(
  List<Map<String, dynamic>> messages,
) {
  final result = <String, ToolCallDisplay>{};
  void put(String? id, ToolCallDisplay? display) {
    if (id == null || id.isEmpty || display == null) return;
    final known = result[id];
    result[id] = ToolCallDisplay(
      purpose: display.purpose ?? known?.purpose,
      purposeDone: display.purpose != null
          ? display.purposeDone
          : known?.purposeDone ?? display.purposeDone,
      category: display.category ?? known?.category,
      step: display.step ?? known?.step,
    );
  }

  for (final message in messages) {
    final calls = message['tool_calls'];
    if (calls is List) {
      for (final call in calls) {
        if (call is! Map) continue;
        final id = call['id'] ?? call['call_id'];
        put(id is String ? id : null, ToolCallDisplay.fromMap(call));
      }
    }
    final resultId = message['tool_call_id'];
    if (resultId is String) put(resultId, ToolCallDisplay.fromMap(message));
  }
  return result;
}

enum GatewayToolActivityPhase {
  running,
  generating,
  progress,
  completed,
  failed,
}

/// Whether a tool time is a device-side observation or a durable result row.
enum GatewayToolTimeSource { observed, storedResult }

/// Most recent evidenced time within a group, irrespective of row order.
GatewayToolActivity? latestKnownToolActivity(
  Iterable<GatewayToolActivity> activities,
) {
  GatewayToolActivity? latest;
  for (final activity in activities) {
    final at = activity.lastActivityAt;
    if (at != null &&
        (latest?.lastActivityAt == null ||
            !at.isBefore(latest!.lastActivityAt!))) {
      latest = activity;
    }
  }
  return latest;
}

class GatewayToolActivity {
  static const _maxNameLength = 120;
  static const _maxDetailLength = 500;
  static const _maxSummaryLength = 120;
  static int _nextLocalIdentity = 0;

  final String? toolId;

  /// Stable across merge updates, even if the gateway supplies a tool id later.
  /// Stored tool rows can also anchor the projected group to their message id.
  /// Unanchored activities get a unique local id, not another run's name.
  final String identity;
  final String name;
  final GatewayToolActivityPhase phase;
  final String? detail;

  /// Semantic "what the call is acting on", phrased client-side from the tool
  /// args (e.g. "lib/core/theme/hermes_theme.dart"). Rendered next to the tool
  /// name: "Read file: lib/core/theme/hermes_theme.dart".
  final String? summary;
  final double? durationSeconds;
  final String? emoji;

  /// Only set when a live start event was actually observed. A persisted tool
  /// result never establishes when the call started.
  final DateTime? startedAt;
  final DateTime? lastActivityAt;
  final GatewayToolTimeSource? lastActivityTimeSource;

  /// Where a live call sits among the chat's messages: the index of the last
  /// message that renders something (a user message, a stored tool result,
  /// or an assistant message with text or reasoning) when the call started.
  /// The chat places the call's row after that message until the server has
  /// stored the result, after which the stored order applies. `null` for
  /// stored calls and for calls with no known position.
  final int? anchorMessageIndex;

  /// The call did not fail and did not finish: the owner stopped the turn
  /// (or the form it waited on was closed by a stop) before it answered.
  final bool stopped;

  /// The gateway's concise purpose for the call ("Checking for an existing
  /// bug report"), when it sent one. Display only: the row leads with it and
  /// names the tool after it; [phase] stays the authoritative state.
  final String? purpose;

  /// [purpose] in the past tense ("Read gateway.log"), for the finished row.
  final String? purposeDone;

  /// The step this call belongs to: the model's sentence it ran under.
  final ToolStepInfo? step;

  /// The label a row shows: the finished form once the call is done.
  String? get rowPurpose => isTerminal ? (purposeDone ?? purpose) : purpose;

  /// The gateway's allowlisted action category, when it sent a valid one.
  final ToolActionCategory? actionCategory;

  /// The category the row's icon follows: the gateway's, else the one the
  /// tool alone establishes (`skill_view`, `vision_analyze`), else `null`.
  ToolActionCategory? get effectiveActionCategory =>
      actionCategory ?? ToolActionCategory.forTool(name);

  GatewayToolActivity({
    required this.name,
    required this.phase,
    this.toolId,
    String? identity,
    this.detail,
    this.summary,
    this.durationSeconds,
    this.emoji,
    this.startedAt,
    this.lastActivityAt,
    this.lastActivityTimeSource,
    this.anchorMessageIndex,
    this.stopped = false,
    this.purpose,
    this.purposeDone,
    this.step,
    this.actionCategory,
  }) : identity =
           identity ??
           (toolId != null && toolId.trim().isNotEmpty
               ? 'tool:$toolId'
               : 'local:${_nextLocalIdentity++}');

  bool get isTerminal =>
      phase == GatewayToolActivityPhase.completed ||
      phase == GatewayToolActivityPhase.failed;

  bool get isFailed => phase == GatewayToolActivityPhase.failed;

  String get displayName => displayNameOf(name);

  /// A tool's raw name as words: `read_file` becomes "Read file".
  static String displayNameOf(String name) {
    final words = name.replaceAll(RegExp(r'[_-]+'), ' ').trim();
    if (words.isEmpty) return 'Tool';
    return words[0].toUpperCase() + words.substring(1);
  }

  /// The row's title line: the tool name plus its semantic summary, e.g.
  /// "Read file: lib/core/theme/hermes_theme.dart".
  String get displayTitle =>
      summary == null ? displayName : '$displayName: $summary';

  String get statusLabel {
    switch (phase) {
      case GatewayToolActivityPhase.running:
        return 'Running';
      case GatewayToolActivityPhase.generating:
        return 'Preparing';
      case GatewayToolActivityPhase.progress:
        return 'Working';
      case GatewayToolActivityPhase.completed:
        return durationSeconds == null
            ? 'Completed'
            : 'Completed in ${_formatDuration(durationSeconds!)}';
      case GatewayToolActivityPhase.failed:
        return durationSeconds == null
            ? 'Failed'
            : 'Failed after ${_formatDuration(durationSeconds!)}';
    }
  }

  static GatewayToolActivity? fromGatewayEvent(
    String eventType,
    Map<String, dynamic> data, {
    DateTime? observedAt,
  }) {
    if (!eventType.startsWith('tool.')) return null;

    final toolId = _firstText(data, const [
      'tool_id',
      'toolCallId',
      'tool_call_id',
      'id',
    ]);
    final rawName = _firstText(data, const ['name', 'tool', 'label']) ?? 'tool';
    final name = _normalizeText(rawName, _maxNameLength) ?? 'tool';
    final durationSeconds = _duration(data['duration_s']);
    final error = _normalizeText(
      _firstText(data, const ['error']),
      _maxDetailLength,
    );

    final phase = _phaseFor(eventType, data['status']?.toString(), error);
    final detail = switch (phase) {
      GatewayToolActivityPhase.failed => error,
      GatewayToolActivityPhase.completed => _normalizeText(
        _firstText(data, const ['summary']),
        _maxDetailLength,
      ),
      GatewayToolActivityPhase.progress => _normalizeText(
        _firstText(data, const ['preview', 'detail']),
        _maxDetailLength,
      ),
      GatewayToolActivityPhase.generating => _normalizeText(
        _firstText(data, const ['preview', 'detail']),
        _maxDetailLength,
      ),
      GatewayToolActivityPhase.running => _normalizeText(
        _firstText(data, const ['context', 'detail']),
        _maxDetailLength,
      ),
    };

    // The summary is phrased from the raw args when the gateway ships them
    // (WS tool.start/tool.complete and stored rows). On the REST streaming
    // path only a redacted `label` preview arrives — use it, unless it is just
    // the tool name again. `context` is deliberately not a fallback here: on
    // the WS path it is already the row's [detail] line.
    final args = data['args'] is Map
        ? (data['args'] as Map).cast<String, dynamic>()
        : null;
    final labelPreview = _normalizeText(
      _firstText(data, const ['label']),
      _maxSummaryLength,
    );
    final labelSummary =
        labelPreview != null && labelPreview.toLowerCase() != name.toLowerCase()
        ? previewSummary(name, labelPreview)
        : null;
    final summary = toolActivitySummary(name, args) ?? labelSummary;
    final display = ToolCallDisplay.fromMap(data);

    return GatewayToolActivity(
      toolId: toolId,
      name: name,
      phase: phase,
      detail: detail,
      summary: summary,
      durationSeconds: durationSeconds,
      emoji: _normalizeText(_firstText(data, const ['emoji']), 8),
      startedAt:
          eventType == 'tool.start' && phase == GatewayToolActivityPhase.running
          ? observedAt
          : null,
      lastActivityAt: observedAt,
      lastActivityTimeSource: observedAt == null
          ? null
          : GatewayToolTimeSource.observed,
      purpose: display?.purpose,
      purposeDone: display?.purposeDone,
      step: display?.step,
      actionCategory: display?.category,
    );
  }

  /// Whether [eventType] reports a change of the call's state. Any other
  /// `tool.*` frame (an enrichment that arrives after the call) only carries
  /// display fields and must not move a finished call back to running.
  static bool isPhaseEvent(String eventType, Map<String, dynamic> data) =>
      const {
        'tool.start',
        'tool.generating',
        'tool.progress',
        'tool.complete',
      }.contains(eventType) ||
      data['status'] is String;

  /// API message timestamps are Unix seconds (possibly fractional), not the
  /// time this device fetched the history. Missing/invalid values stay unknown.
  static DateTime? storedResultTime(dynamic timestamp) {
    if (timestamp is! num || !timestamp.isFinite || timestamp <= 0) {
      return null;
    }
    try {
      return DateTime.fromMillisecondsSinceEpoch(
        (timestamp * 1000).round(),
        isUtc: true,
      );
    } on RangeError {
      return null;
    }
  }

  factory GatewayToolActivity.fromStoredResult({
    required String name,
    String? toolId,
    required dynamic timestamp,
    DateTime? observedStart,
    DateTime? observedLastActivity,
    Map<String, dynamic>? args,
    String? contextPreview,
    String? resultContent,
    ToolCallDisplay? display,
  }) {
    final resultTime = storedResultTime(timestamp);
    return GatewayToolActivity(
      name: name,
      toolId: toolId,
      phase: GatewayToolActivityPhase.completed,
      stopped: storedResultWasStopped(name, resultContent),
      summary:
          toolActivitySummary(name, args) ??
          previewSummary(
            name,
            _normalizeText(contextPreview, _maxSummaryLength),
          ),
      startedAt: observedStart,
      lastActivityAt: resultTime ?? observedLastActivity,
      lastActivityTimeSource: resultTime != null
          ? GatewayToolTimeSource.storedResult
          : observedLastActivity != null
          ? GatewayToolTimeSource.observed
          : null,
      purpose: display?.purpose,
      purposeDone: display?.purposeDone,
      step: display?.step,
      actionCategory: display?.category,
    );
  }

  /// [update] applied to this call. With [phaseChange] false (a display-only
  /// frame, see [isPhaseEvent]) the call keeps its state and details and
  /// takes only the update's display fields and newer time.
  GatewayToolActivity merge(
    GatewayToolActivity update, {
    bool phaseChange = true,
  }) {
    if (!phaseChange) {
      return GatewayToolActivity(
        toolId: toolId ?? update.toolId,
        identity: identity,
        name: name,
        phase: phase,
        detail: detail,
        summary: summary ?? update.summary,
        durationSeconds: durationSeconds,
        emoji: emoji ?? update.emoji,
        startedAt: startedAt,
        lastActivityAt: lastActivityAt,
        lastActivityTimeSource: lastActivityTimeSource,
        anchorMessageIndex: anchorMessageIndex,
        stopped: stopped,
        purpose: update.purpose ?? purpose,
        purposeDone: update.purpose != null ? update.purposeDone : purposeDone,
        step: update.step ?? step,
        actionCategory: update.actionCategory ?? actionCategory,
      );
    }
    return GatewayToolActivity(
      toolId: update.toolId ?? toolId,
      identity: identity,
      name: update.name == 'tool' && name != 'tool' ? name : update.name,
      phase: update.phase,
      detail: update.detail ?? detail,
      summary: update.summary ?? summary,
      durationSeconds: update.durationSeconds ?? durationSeconds,
      emoji: update.emoji ?? emoji,
      startedAt: startedAt ?? update.startedAt,
      lastActivityAt: update.lastActivityAt ?? lastActivityAt,
      lastActivityTimeSource:
          update.lastActivityTimeSource ?? lastActivityTimeSource,
      anchorMessageIndex: anchorMessageIndex ?? update.anchorMessageIndex,
      purpose: update.purpose ?? purpose,
      purposeDone: update.purpose != null ? update.purposeDone : purposeDone,
      step: update.step ?? step,
      actionCategory: update.actionCategory ?? actionCategory,
    );
  }

  /// This activity ended without a `tool.complete` reaching the chat: the
  /// turn was stopped, or what it waited for is over. [failed] says it did
  /// not finish its work; [stopped] says it was cut short on purpose, which
  /// is not a failure.
  GatewayToolActivity settled({required bool failed, bool stopped = false}) =>
      isTerminal
      ? this
      : GatewayToolActivity(
          toolId: toolId,
          identity: identity,
          name: name,
          phase: failed && !stopped
              ? GatewayToolActivityPhase.failed
              : GatewayToolActivityPhase.completed,
          stopped: stopped,
          detail: detail,
          summary: summary,
          durationSeconds: durationSeconds,
          emoji: emoji,
          startedAt: startedAt,
          lastActivityAt: lastActivityAt,
          lastActivityTimeSource: lastActivityTimeSource,
          anchorMessageIndex: anchorMessageIndex,
          purpose: purpose,
          purposeDone: purposeDone,
          step: step,
          actionCategory: actionCategory,
        );

  /// This activity placed after message [index] of the chat.
  GatewayToolActivity anchoredAt(int? index) => GatewayToolActivity(
    toolId: toolId,
    identity: identity,
    name: name,
    phase: phase,
    detail: detail,
    summary: summary,
    durationSeconds: durationSeconds,
    emoji: emoji,
    startedAt: startedAt,
    lastActivityAt: lastActivityAt,
    lastActivityTimeSource: lastActivityTimeSource,
    anchorMessageIndex: index,
    stopped: stopped,
    purpose: purpose,
    purposeDone: purposeDone,
    step: step,
    actionCategory: actionCategory,
  );

  static GatewayToolActivityPhase _phaseFor(
    String eventType,
    String? legacyStatus,
    String? error,
  ) {
    if (eventType == 'tool.complete') {
      return error == null
          ? GatewayToolActivityPhase.completed
          : GatewayToolActivityPhase.failed;
    }
    if (eventType == 'tool.generating') {
      return GatewayToolActivityPhase.generating;
    }
    if (eventType == 'tool.progress') {
      return GatewayToolActivityPhase.progress;
    }

    switch (legacyStatus?.trim().toLowerCase()) {
      case 'completed':
      case 'complete':
      case 'finished':
      case 'done':
        return GatewayToolActivityPhase.completed;
      case 'failed':
      case 'error':
        return GatewayToolActivityPhase.failed;
      case 'generating':
      case 'preparing':
        return GatewayToolActivityPhase.generating;
      case 'progress':
      case 'working':
        return GatewayToolActivityPhase.progress;
      default:
        return GatewayToolActivityPhase.running;
    }
  }

  static String? _firstText(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return null;
  }

  static String? _normalizeText(String? value, int maxLength) {
    if (value == null) return null;
    final normalized = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) return null;
    return normalized.length <= maxLength
        ? normalized
        : '${normalized.substring(0, maxLength - 1)}…';
  }

  static double? _duration(dynamic value) {
    if (value is num && value.isFinite && value >= 0) {
      return value.toDouble();
    }
    return null;
  }

  static String _formatDuration(double value) {
    if (value < 1) return '${(value * 1000).round()} ms';
    return '${value.toStringAsFixed(value < 10 ? 1 : 0)} s';
  }
}

class GatewayTurnStatus {
  static const _maxTextLength = 240;

  final String kind;
  final String text;

  const GatewayTurnStatus({required this.kind, required this.text});

  /// Only explicit phase changes drive the visible compaction indicator.
  /// Older gateways send manual completion as a plain "ready" status.
  static bool? compactionPhase(String eventType, Map<String, dynamic> data) {
    if (eventType != 'status.update') return null;
    return switch (data['kind']) {
      'compacting' || 'compressing' => true,
      'compacted' || 'ready' => false,
      'status' when data['text'] == 'ready' => false,
      _ => null,
    };
  }

  static GatewayTurnStatus? fromGatewayEvent(
    String eventType,
    Map<String, dynamic> data,
  ) {
    if (eventType != 'status.update' && eventType != 'thinking.delta') {
      return null;
    }

    final kind = eventType == 'thinking.delta'
        ? 'thinking'
        : _normalize(data['kind']?.toString(), 40) ?? 'status';
    final rawText = _normalize(data['text']?.toString(), _maxTextLength);
    final text = rawText ?? _fallbackText(kind);
    if (text == null) return null;
    return GatewayTurnStatus(kind: kind, text: text);
  }

  static String? _fallbackText(String kind) {
    switch (kind) {
      case 'compacting':
        return 'Compacting conversation context…';
      case 'compacted':
        return 'Conversation context compacted';
      default:
        return null;
    }
  }

  static String? _normalize(String? value, int maxLength) {
    if (value == null) return null;
    final normalized = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) return null;
    return normalized.length <= maxLength
        ? normalized
        : '${normalized.substring(0, maxLength - 1)}…';
  }
}

/// Whether a stored tool result says the owner stopped the turn while the
/// call waited. History keeps no per-call stop flag, but a form (`ui_ask`)
/// records why it closed unanswered in its own result
/// (`{"answered": false, "reason": "interrupted"}`), so a reopened chat
/// reads Stopped where it read Stopped live, not Completed. Anything that
/// is not that exact shape, including malformed JSON, is not a stop.
bool storedResultWasStopped(String name, String? content) {
  if (name != 'ui_ask' || content == null) return false;
  final text = content.trim();
  if (!text.startsWith('{')) return false;
  try {
    final decoded = jsonDecode(text);
    return decoded is Map &&
        decoded['answered'] == false &&
        decoded['reason'] == 'interrupted';
  } on FormatException {
    return false;
  }
}
