/// Convert Hermes/OpenAI message content into displayable text.
///
/// Legacy messages carry a String. Multimodal messages carry a list of typed
/// parts such as `{type: text, text: ...}` and `{type: image_url, ...}`.
/// Keep rendering resilient when the gateway adds new part types.
String messageContentToText(dynamic content) {
  if (content == null) return '';
  if (content is String) {
    return stripOutOfBandMarkers(normaliseDisplayText(content));
  }

  if (content is List) {
    return stripOutOfBandMarkers(
      normaliseDisplayText(
        content
            .map(_contentPartToText)
            .where((part) => part.isNotEmpty)
            .join('\n\n'),
      ),
    );
  }

  return stripOutOfBandMarkers(
    normaliseDisplayText(_contentPartToText(content)),
  );
}

/// Remove the harness's out-of-band user-message wrapper from display text.
///
/// Mid-turn steering arrives wrapped in
/// `[OUT-OF-BAND USER MESSAGE — …] … [/OUT-OF-BAND USER MESSAGE]`; the gateway
/// can store that verbatim, so without this the raw marker block renders in
/// the bubble. The inner text is the user's actual message and is kept.
String stripOutOfBandMarkers(String text) {
  final stripped = text.replaceAllMapped(
    RegExp(
      r'\[OUT-OF-BAND USER MESSAGE\b[^\]]*\]([\s\S]*?)\[/OUT-OF-BAND USER MESSAGE\]',
    ),
    (m) => m.group(1) ?? '',
  );
  // A lone half of the wrapper (truncated history) still shouldn't render.
  return stripped
      .replaceAll(RegExp(r'\[/?OUT-OF-BAND USER MESSAGE\b[^\]]*\]'), '')
      .trim();
}

/// Normalise common JSON-escaped line endings that can survive one decode layer.
///
/// Hermes tool result payloads may contain nested JSON strings, so the outer
/// `jsonDecode` leaves literal two-character `\\n` sequences in the message
/// content. Markdown needs real newline characters to render paragraphs, lists,
/// and headings correctly.
String normaliseDisplayText(String text) {
  if (!text.contains(r'\n') && !text.contains(r'\r')) return text;
  return text
      .replaceAll(r'\r\n', '\n')
      .replaceAll(r'\n', '\n')
      .replaceAll(r'\r', '\n');
}

/// True when a stored message is a tool result rather than user-visible chat.
bool isToolResultMessage(Map<String, dynamic> message) {
  final role = (message['role']?.toString() ?? '').trim().toLowerCase();
  if (role == 'tool' ||
      role == 'tool_result' ||
      role == 'tool-result' ||
      role == 'function' ||
      role.contains('tool')) {
    return true;
  }
  // The gateway's report of a finished background process is a user row
  // whatever its text looks like.
  if (isProcessCompleteRow(message)) return false;

  return looksLikeToolResultText(messageContentToText(message['content']));
}

/// `display_kind` of the user row the gateway writes to wake the agent when
/// a background process it watched has ended
/// (`tools/process_registry_notifications.py` `PROCESS_COMPLETE_DISPLAY_KIND`).
abstract final class ProcessDisplayKind {
  static const complete = 'process_complete';
}

/// True when the gateway typed [message] as a background-process completion.
/// Only the annotation counts, never the text.
bool isProcessCompleteRow(Map<String, dynamic> message) =>
    message['role'] == 'user' &&
    message['display_kind'] == ProcessDisplayKind.complete;

/// `display_kind` of the display-only assistant row the gateway stores for a
/// finished background self-improvement review (`agent/review_lesson.py`
/// `REVIEW_DISPLAY_KIND`). Its `display_metadata` is the same record the live
/// `review.summary` frame carried (`review_id`, `text`, `receipt`, optional
/// `headline` / `explanation`); its content is the legacy receipt.
abstract final class ReviewDisplayKind {
  static const summary = 'review_summary';
}

/// True when the gateway typed [message] as a stored review record. It is an
/// improvement card, never an assistant reply. Only the annotation counts.
bool isReviewSummaryRow(Map<String, dynamic> message) =>
    (message['role'] == 'assistant' || message['role'] == 'agent') &&
    message['display_kind'] == ReviewDisplayKind.summary;

/// True when message text contains Hermes' raw tool-result wrapper.
bool looksLikeToolResultText(String text) {
  final trimmed = text.trimLeft();
  return trimmed.startsWith('<untrusted_tool_result') ||
      trimmed.contains('<untrusted_tool_result') ||
      trimmed.startsWith('{"tool_call_id"') ||
      trimmed.startsWith('{"toolCallId"');
}

/// Remove embedded raw tool-result blocks from assistant text.
///
/// If the whole message is tool output, this returns an empty string so the chat
/// screen can suppress the bubble and show only the compact tool progress card.
String stripToolResultText(String text) {
  final normalised = normaliseDisplayText(text);
  final stripped = normalised
      .replaceAll(
        RegExp(
          r'<untrusted_tool_result\b[^>]*>[\s\S]*?</untrusted_tool_result>',
          multiLine: true,
        ),
        '',
      )
      .trim();

  if (looksLikeToolResultText(stripped)) return '';
  return stripped;
}

String _contentPartToText(dynamic part) {
  if (part == null) return '';
  if (part is String) return normaliseDisplayText(part);
  if (part is! Map) return part.toString();

  final text = part['text'];
  if (text is String && text.isNotEmpty) return normaliseDisplayText(text);

  final type = part['type']?.toString() ?? 'unknown';
  // Text extraction only. A resolvable raster is drawn from the original
  // parts in the bubble; this placeholder is the copy/select fallback.
  if (type.contains('image') || part.containsKey('image_url')) {
    return '[Image]';
  }
  if (type.contains('file') || part.containsKey('file')) {
    return '[File]';
  }

  return '[Unsupported content: $type]';
}
