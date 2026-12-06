import 'package:flutter/foundation.dart';

/// The first line of a message that replies to one Hermes reply
/// (assistant-reply-actions: Reply to a specific reply).
///
/// The quote travels in the prompt text the gateway already accepts, so no
/// new wire field is needed and every client and the model read the same
/// thing: this header, the quoted reply as a Markdown blockquote with every
/// line prefixed, a blank line, then the user's own words. Nothing in the
/// gateway or app acts on it as a command; it only decides how a user
/// bubble is drawn.
const String kReplyQuoteHeader = '[replying to Hermes]';

/// One completed Hermes reply the next message answers.
///
/// [text] is the reply's text exactly as Copy would give it, without
/// leading blank lines or trailing whitespace; it is never shortened, so the
/// model receives the whole quoted context. [sourceId] is the reply's
/// stored row id when known. It only marks which footer's Reply is
/// selected and is never sent.
@immutable
class ReplyQuote {
  const ReplyQuote({required this.text, this.sourceId});

  /// The quote for a reply whose displayed text is [content].
  factory ReplyQuote.ofReply(String content, {Object? sourceId}) => ReplyQuote(
    text: normalizeReplyQuoteText(content),
    sourceId: sourceId?.toString(),
  );

  final String text;
  final String? sourceId;

  /// Whether this quote was taken from the reply with [content] and [id].
  /// The stored id decides when both have one; otherwise the text does.
  bool isFrom(String content, Object? id) {
    final other = id?.toString();
    if (sourceId != null && other != null) return sourceId == other;
    return text == normalizeReplyQuoteText(content);
  }

  @override
  bool operator ==(Object other) =>
      other is ReplyQuote && other.text == text && other.sourceId == sourceId;

  @override
  int get hashCode => Object.hash(text, sourceId);

  @override
  String toString() => 'ReplyQuote(${text.length} chars, id: $sourceId)';
}

/// [content] without leading blank lines or trailing whitespace. Inner
/// lines, indentation and Markdown are kept as they are.
String normalizeReplyQuoteText(String content) =>
    content.replaceFirst(RegExp(r'^(?:[ \t]*\r?\n)+'), '').trimRight();

/// The text sent for [text] replying to [quote]: the header, the quoted
/// reply with every line prefixed `> ` (a blank line as a bare `>`), a
/// blank line and the user's words. No quote, or an empty one, returns
/// [text] unchanged, so ordinary prompts are untouched.
String attachReplyQuote(String text, ReplyQuote? quote) {
  if (quote == null || quote.text.isEmpty) return text;
  final quoted = quote.text
      .split('\n')
      .map((line) => line.isEmpty ? '>' : '> $line')
      .join('\n');
  final head = '$kReplyQuoteHeader\n$quoted';
  return text.isEmpty ? head : '$head\n\n$text';
}

/// A user message split into the reply it quotes and the user's own words.
typedef QuotedMessage = ({ReplyQuote? quote, String body});

/// Splits [text] written by [attachReplyQuote] back into its quote and
/// body. Only that exact shape is recognised: the header alone on the first
/// line, then one or more lines that start `> ` (or are a bare `>`), then
/// either the end of the text or a blank line before the body. At least one
/// quoted line must have more than whitespace, since [attachReplyQuote]
/// never sends an empty quote. Anything else is returned whole as the body
/// with no quote, so a message that merely mentions the header, contains a
/// blockquote or quotes only blank lines is drawn and edited as written.
QuotedMessage splitReplyQuote(String text) {
  const prefix = '$kReplyQuoteHeader\n';
  final literal = (quote: null, body: text);
  if (!text.startsWith(prefix)) return literal;
  final lines = <String>[];
  QuotedMessage finish(String body) =>
      lines.any((line) => line.trim().isNotEmpty)
      ? (quote: ReplyQuote(text: lines.join('\n')), body: body)
      : literal;
  var offset = prefix.length;
  while (offset <= text.length) {
    final end = text.indexOf('\n', offset);
    final line = text.substring(offset, end < 0 ? text.length : end);
    if (line == '>') {
      lines.add('');
    } else if (line.startsWith('> ')) {
      lines.add(line.substring(2));
    } else {
      // The blockquote has ended: a blank line must separate it from the
      // body.
      if (line.isNotEmpty) return literal;
      return finish(end < 0 ? '' : text.substring(end + 1));
    }
    if (end < 0) return finish('');
    offset = end + 1;
  }
  return literal;
}
