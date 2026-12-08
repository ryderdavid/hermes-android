import 'dart:convert';

enum GatewayReasoningEventMode { append, replace }

class GatewayReasoningUpdate {
  static const _maxTextLength = 20000;

  final String text;
  final GatewayReasoningEventMode mode;
  final bool verbose;

  const GatewayReasoningUpdate({
    required this.text,
    required this.mode,
    required this.verbose,
  });

  static GatewayReasoningUpdate? fromGatewayEvent(
    String eventType,
    Map<String, dynamic> data,
  ) {
    if (eventType != 'reasoning.delta' && eventType != 'reasoning.available') {
      return null;
    }
    final text = _safeText(data['text']?.toString(), _maxTextLength);
    if (text == null) return null;
    return GatewayReasoningUpdate(
      text: text,
      mode: eventType == 'reasoning.available'
          ? GatewayReasoningEventMode.replace
          : GatewayReasoningEventMode.append,
      verbose: data['verbose'] == true,
    );
  }

  String applyTo(String current) {
    final combined = mode == GatewayReasoningEventMode.replace
        ? text
        : '$current$text';
    if (combined.length <= _maxTextLength) return combined;
    return '${combined.substring(0, _maxTextLength - 1)}…';
  }

  static String? _safeText(String? value, int maxLength) {
    if (value == null) return null;
    final safe = value.replaceAll('\u0000', '');
    if (safe.trim().isEmpty) return null;
    return safe.length <= maxLength
        ? safe
        : '${safe.substring(0, maxLength - 1)}…';
  }
}

class GatewayInterimTransition {
  final String sealedText;
  final bool startsNewMessage;

  const GatewayInterimTransition({
    required this.sealedText,
    required this.startsNewMessage,
  });

  factory GatewayInterimTransition.resolve({
    required String currentText,
    required String interimText,
    required bool alreadyStreamed,
  }) {
    final safeInterim = interimText.replaceAll('\u0000', '');
    var sealed = currentText;
    if (safeInterim.isNotEmpty &&
        currentText != safeInterim &&
        !currentText.endsWith(safeInterim)) {
      if (!alreadyStreamed) {
        sealed = '$currentText$safeInterim';
      } else if (currentText.isEmpty || safeInterim.startsWith(currentText)) {
        sealed = safeInterim;
      }
    }
    return GatewayInterimTransition(
      sealedText: sealed,
      startsNewMessage: sealed.trim().isNotEmpty,
    );
  }
}

/// [route]: a model route's one-line note in the chat (openspec
/// gemini-chat-routes GR4, GR15): Antigravity started a fresh session, or a
/// Gemini API budget notice.
enum GatewayNoticeKind { background, review, route }

class GatewayNotice {
  static const _maxTextLength = 4000;
  static const _maxTaskIdLength = 120;

  final GatewayNoticeKind kind;
  final String text;
  final String? taskId;

  /// The transcript row that was newest when this notice arrived, so the
  /// chat keeps the notice in that slot for good: a stored message's row id
  /// (`message:<id>`, see `messageRowId` in chat_display_items.dart) or a
  /// tool call's key (`call:<tool_call_id>`, see [callAnchor]), which both
  /// the live tool row and its stored result row carry. `null` when nothing
  /// on screen had a stable key yet; [receivedAt] then places it by time.
  /// The anchor is fixed at arrival and never moves to a later row.
  final String? anchorMessageId;

  /// When the app received the notice: the fallback slot when [anchorMessageId]
  /// is `null` or not in the loaded history.
  final DateTime? receivedAt;

  /// The gateway's per-session event sequence number (`params.seq`, stamped
  /// on every event frame and restored verbatim when the gateway replays
  /// its ring after a reconnect). The only stable identity a
  /// `review.summary` frame carries: the same `seq` is the same event
  /// delivered again, a different `seq` is a different event even when the
  /// wording is identical. `null` from gateways or paths that do not stamp
  /// it; see `_isNoticeReplay` in chat_screen.dart for that fallback.
  final int? gatewaySeq;

  /// The review's stable id (`review_id` on a `review.summary` frame from a
  /// gateway that persists reviews). When present it is the notice's whole
  /// [identity]: a replay, a reconnect or a reopened chat with the same id is
  /// the same review, and two reviews with identical wording stay two.
  final String? reviewId;

  /// A short headline of what Hermes learned ("Name your fork as the merge
  /// destination"), grounded by the gateway in the applied change. `null`
  /// from older gateways or when no grounded lesson is available; the card
  /// then leads with the verified receipt ([reviewSummary]) instead.
  final String? headline;

  /// One or two sentences on what changed and why, shown when the card is
  /// opened, above the receipt. `null` when the gateway has none.
  final String? explanation;

  const GatewayNotice({
    required this.kind,
    required this.text,
    this.taskId,
    this.anchorMessageId,
    this.receivedAt,
    this.gatewaySeq,
    this.reviewId,
    this.headline,
    this.explanation,
  });

  static const _maxReviewIdLength = 120;
  static const _maxHeadlineLength = 160;
  static const _maxExplanationLength = 600;

  /// The anchor key of the tool call [toolCallId].
  static String callAnchor(String toolCallId) => 'call:$toolCallId';

  GatewayNotice withAnchor(String? anchor) => GatewayNotice(
    kind: kind,
    text: text,
    taskId: taskId,
    anchorMessageId: anchor,
    receivedAt: receivedAt,
    gatewaySeq: gatewaySeq,
    reviewId: reviewId,
    headline: headline,
    explanation: explanation,
  );

  GatewayNotice withReceivedAt(DateTime at) => GatewayNotice(
    kind: kind,
    text: text,
    taskId: taskId,
    anchorMessageId: anchorMessageId,
    receivedAt: at,
    gatewaySeq: gatewaySeq,
    reviewId: reviewId,
    headline: headline,
    explanation: explanation,
  );

  GatewayNotice withGatewaySeq(int? seq) => GatewayNotice(
    kind: kind,
    text: text,
    taskId: taskId,
    anchorMessageId: anchorMessageId,
    receivedAt: receivedAt,
    gatewaySeq: seq,
    reviewId: reviewId,
    headline: headline,
    explanation: explanation,
  );

  /// Same kind, task and raw gateway text.
  bool sameWording(GatewayNotice other) =>
      kind == other.kind && taskId == other.taskId && text == other.text;

  /// Keyed on the raw gateway [text], so hiding a prefix for display never
  /// merges or splits notices. The anchor is part of it: the same frame
  /// delivered again at the same place is one notice, while a review with
  /// the same wording after later activity is a review of its own.
  ///
  /// The gateway's [gatewaySeq], when present, is part of it too: two
  /// review events with identical wording at the same place stay two rows
  /// (and two keys) instead of collapsing into one.
  ///
  /// A gateway [reviewId] replaces all of that: it is the review's identity
  /// wherever and however often it is delivered.
  String get identity => reviewId != null
      ? '${kind.name}|id:$reviewId'
      : [
          '${kind.name}|${taskId ?? ''}|$text',
          if (anchorMessageId != null) '@$anchorMessageId',
          if (gatewaySeq != null) '#$gatewaySeq',
        ].join('|');

  /// Whether both notices carry a gateway [reviewId] and it is the same.
  bool sameReview(GatewayNotice other) =>
      reviewId != null && reviewId == other.reviewId;

  /// The leading marker the gateway writes on every review summary: the
  /// agent's `display.review.summary_callback` string is
  /// `"💾 <localized label>: {summary}"` in every locale. The chat draws its
  /// own review icon in the row's leading slot, so the emoji is dropped there.
  /// An optional U+FE0F variation selector is tolerated.
  static final _reviewMarker = RegExp('^\u{1F4BE}\u{FE0F}?\\s+');

  /// [text] as the chat shows it. Only a review notice loses the generated
  /// `💾 ` marker, and only at the very start; any other emoji, a 💾 later in
  /// the text, and every other notice kind are kept verbatim. Falls back to
  /// [text] when nothing would remain.
  String get displayText {
    if (kind != GatewayNoticeKind.review) return text;
    final stripped = text.replaceFirst(_reviewMarker, '');
    return stripped.isEmpty ? text : stripped;
  }

  /// `"<label>: <summary>"`, the shape of `display.review.summary_callback`
  /// after the marker, with the ASCII or full-width colon (zh).
  static final _reviewLabelled = RegExp(r'^([^:：\n]{1,80})[:：]\s*(\S[\s\S]*)$');

  /// The gateway's own label of a review ("Self-improvement review" in its
  /// locale), or `null` when the text does not carry one.
  String? get reviewLabel {
    if (kind != GatewayNoticeKind.review) return null;
    return _reviewLabelled.firstMatch(displayText)?.group(1)?.trim();
  }

  /// What the review changed, as the gateway summarized it: the text after
  /// [reviewLabel], else the whole [displayText].
  String get reviewSummary {
    final match = kind == GatewayNoticeKind.review
        ? _reviewLabelled.firstMatch(displayText)
        : null;
    return (match?.group(2) ?? displayText).trim();
  }

  /// The review's outcomes one per line, split where the gateway joined its
  /// successful actions with `" · "`. Each line is the gateway's text.
  List<String> get reviewOutcomes => [
    for (final part in reviewSummary.split(' · '))
      if (part.trim().isNotEmpty) part.trim(),
  ];

  String get title => switch (kind) {
    GatewayNoticeKind.background =>
      taskId == null
          ? 'Background task completed'
          : 'Background task $taskId completed',
    GatewayNoticeKind.review => 'Hermes review',
    GatewayNoticeKind.route => '',
  };

  /// The gateway's route notes, by their fixed openings
  /// (`agent/antigravity_chat.py` FRESH_SESSION_NOTE, `agent/gemini_route.py`
  /// budget notices). Any other status line stays a transient status.
  static const _routeNoticeOpenings = [
    'Antigravity started a fresh session',
    'Gemini API budget',
  ];

  /// A route note from a `status.update` frame, or null.
  static GatewayNotice? _routeNotice(Map<String, dynamic> data) {
    final text = safeLine(data['text']?.toString(), _maxTextLength);
    if (text == null) return null;
    final trimmed = text.trim();
    if (!_routeNoticeOpenings.any(trimmed.startsWith)) return null;
    return GatewayNotice(kind: GatewayNoticeKind.route, text: trimmed);
  }

  static GatewayNotice? fromGatewayEvent(
    String eventType,
    Map<String, dynamic> data,
  ) {
    if (eventType == 'status.update') return _routeNotice(data);
    if (eventType != 'background.complete' && eventType != 'review.summary') {
      return null;
    }
    final review = eventType == 'review.summary';
    final headline = review
        ? _oneLine(data['headline'], _maxHeadlineLength)
        : null;
    // `text` is the verified receipt every gateway sends; a review frame
    // that carries only a headline still renders, as that headline.
    final text = safeLine(data['text']?.toString(), _maxTextLength) ?? headline;
    if (text == null) return null;
    return GatewayNotice(
      kind: review ? GatewayNoticeKind.review : GatewayNoticeKind.background,
      text: text,
      taskId: review
          ? null
          : safeLine(data['task_id']?.toString(), _maxTaskIdLength),
      reviewId: review ? _oneLine(data['review_id'], _maxReviewIdLength) : null,
      headline: headline,
      explanation: review
          ? safeLine(_string(data['explanation']), _maxExplanationLength)
          : null,
    );
  }

  /// The review a stored `review_summary` row records (see
  /// `isReviewSummaryRow`), or `null` for any other row or one with nothing
  /// usable. The row's `display_metadata` (a map, or the JSON text an older
  /// store serves) is the record the live `review.summary` frame carried; a
  /// row without one falls back to its content, the legacy receipt. The
  /// notice is anchored to its own row ([rowAnchor]), so a record without a
  /// review id still has a stable identity.
  static GatewayNotice? fromStoredReviewRow(
    Map<String, dynamic> row, {
    String? rowAnchor,
  }) {
    final role = row['role'];
    if ((role != 'assistant' && role != 'agent') ||
        row['display_kind'] != 'review_summary') {
      return null;
    }
    Object? metadata = row['display_metadata'];
    if (metadata is String && metadata.trimLeft().startsWith('{')) {
      try {
        metadata = jsonDecode(metadata);
      } on FormatException {
        metadata = null;
      }
    }
    final record = <String, dynamic>{
      if (metadata is Map)
        for (final entry in metadata.entries) '${entry.key}': entry.value,
    };
    final content = row['content'] ?? row['text'];
    if (record['text'] is! String && content is String) {
      record['text'] = content;
    }
    final notice = fromGatewayEvent(
      'review.summary',
      record,
    )?.withAnchor(rowAnchor);
    final at = _storedTime(row['timestamp']);
    return at == null ? notice : notice?.withReceivedAt(at);
  }

  static DateTime? _storedTime(Object? raw) {
    if (raw is! num || raw <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch((raw * 1000).round());
  }

  /// The gateway's own transcript anchor for a review (`anchor_message_id`),
  /// as a chat row id (`message:<id>`, see `messageRowId`), or `null`.
  static String? gatewayAnchorOf(Map<String, dynamic> data) {
    final raw = data['anchor_message_id'];
    if (raw is num) return 'message:$raw';
    final id = _oneLine(raw, _maxReviewIdLength);
    return id == null ? null : 'message:$id';
  }

  static String? _string(Object? raw) => raw is String ? raw : null;

  static String? _oneLine(Object? raw, int maxLength) =>
      safeLine(_string(raw)?.replaceAll(RegExp(r'\s+'), ' '), maxLength);

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'text': text,
    'task_id': ?taskId,
    'anchor': ?anchorMessageId,
    'received_at': ?receivedAt?.toUtc().toIso8601String(),
    'seq': ?gatewaySeq,
    'review_id': ?reviewId,
    'headline': ?headline,
    'explanation': ?explanation,
  };

  /// A saved notice, or `null` for an entry this build cannot read.
  static GatewayNotice? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = switch (json['kind']) {
      'review' => GatewayNoticeKind.review,
      'background' => GatewayNoticeKind.background,
      'route' => GatewayNoticeKind.route,
      _ => null,
    };
    final text = safeLine(json['text']?.toString(), _maxTextLength);
    if (kind == null || text == null) return null;
    final anchor = json['anchor'];
    final receivedAt = json['received_at'];
    final seq = json['seq'];
    return GatewayNotice(
      kind: kind,
      text: text,
      taskId: safeLine(json['task_id']?.toString(), _maxTaskIdLength),
      anchorMessageId: anchor is String && anchor.isNotEmpty ? anchor : null,
      receivedAt: receivedAt is String
          ? DateTime.tryParse(receivedAt)?.toLocal()
          : null,
      gatewaySeq: seq is int && seq > 0 ? seq : null,
      reviewId: kind == GatewayNoticeKind.review
          ? _oneLine(json['review_id'], _maxReviewIdLength)
          : null,
      headline: kind == GatewayNoticeKind.review
          ? _oneLine(json['headline'], _maxHeadlineLength)
          : null,
      explanation: kind == GatewayNoticeKind.review
          ? safeLine(_string(json['explanation']), _maxExplanationLength)
          : null,
    );
  }

  static String? safeLine(String? value, int maxLength) {
    if (value == null) return null;
    final safe = value.replaceAll('\u0000', '').trim();
    if (safe.isEmpty) return null;
    return safe.length <= maxLength
        ? safe
        : '${safe.substring(0, maxLength - 1)}…';
  }
}

enum GatewayNotificationLevel { info, success, warning, error }

class GatewayNotification {
  final String key;
  final String text;
  final GatewayNotificationLevel level;
  final Duration? ttl;

  const GatewayNotification({
    required this.key,
    required this.text,
    required this.level,
    this.ttl,
  });

  static GatewayNotification? fromEventData(Map<String, dynamic> data) {
    final text = GatewayNotice.safeLine(data['text']?.toString(), 1000);
    if (text == null) return null;
    final key =
        GatewayNotice.safeLine((data['key'] ?? data['id'])?.toString(), 120) ??
        'latest';
    final ttlMs = switch (data['ttl_ms']) {
      int value when value > 0 => value,
      num value when value > 0 => value.toInt(),
      _ => null,
    };
    return GatewayNotification(
      key: key,
      text: text,
      level: switch (data['level']?.toString()) {
        'success' => GatewayNotificationLevel.success,
        'warn' => GatewayNotificationLevel.warning,
        'error' => GatewayNotificationLevel.error,
        _ => GatewayNotificationLevel.info,
      },
      ttl: ttlMs == null ? null : Duration(milliseconds: ttlMs),
    );
  }
}

enum GatewaySubagentPhase { requested, running, thinking, tool, completed }

class GatewaySubagentActivity {
  final String id;
  final String goal;
  final String? model;
  final String? detail;
  final GatewaySubagentPhase phase;
  final int? taskIndex;
  final int? taskCount;

  const GatewaySubagentActivity({
    required this.id,
    required this.goal,
    required this.phase,
    this.model,
    this.detail,
    this.taskIndex,
    this.taskCount,
  });

  bool get isComplete => phase == GatewaySubagentPhase.completed;

  GatewaySubagentActivity merge(GatewaySubagentActivity next) {
    return GatewaySubagentActivity(
      id: id,
      goal: next.goal.isEmpty ? goal : next.goal,
      phase: next.phase,
      model: next.model ?? model,
      detail: next.detail ?? detail,
      taskIndex: next.taskIndex ?? taskIndex,
      taskCount: next.taskCount ?? taskCount,
    );
  }

  static GatewaySubagentActivity? fromGatewayEvent(
    String eventType,
    Map<String, dynamic> data,
  ) {
    if (!eventType.startsWith('subagent.')) return null;
    final id =
        GatewayNotice.safeLine(data['subagent_id']?.toString(), 120) ??
        'task-${data['task_index'] ?? 0}';
    final goal =
        GatewayNotice.safeLine(data['goal']?.toString(), 500) ??
        'Delegated task';
    final detail = GatewayNotice.safeLine(
      (data['summary'] ??
              data['text'] ??
              data['tool_preview'] ??
              data['tool_name'])
          ?.toString(),
      1000,
    );
    return GatewaySubagentActivity(
      id: id,
      goal: goal,
      model: GatewayNotice.safeLine(data['model']?.toString(), 120),
      detail: detail,
      taskIndex: (data['task_index'] as num?)?.toInt(),
      taskCount: (data['task_count'] as num?)?.toInt(),
      phase: switch (eventType) {
        'subagent.spawn_requested' => GatewaySubagentPhase.requested,
        'subagent.thinking' => GatewaySubagentPhase.thinking,
        'subagent.tool' => GatewaySubagentPhase.tool,
        'subagent.complete' => GatewaySubagentPhase.completed,
        _ => GatewaySubagentPhase.running,
      },
    );
  }
}
