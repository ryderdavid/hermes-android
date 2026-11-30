import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../theme/hermes_theme.dart';

/// The time a stored or live message carries: unix seconds or milliseconds,
/// an ISO 8601 string, or a [DateTime]. Null when absent or unreadable; a
/// missing time is never made up.
DateTime? replyTimestampOf(Object? value) {
  if (value is DateTime) return value.toLocal();
  if (value is num) {
    if (value <= 0 || !value.isFinite) return null;
    final ms = value > 1e12 ? value.toDouble() : value * 1000.0;
    return DateTime.fromMillisecondsSinceEpoch(ms.round()).toLocal();
  }
  if (value is String && value.trim().isNotEmpty) {
    final parsed = num.tryParse(value.trim());
    if (parsed != null) return replyTimestampOf(parsed);
    return DateTime.tryParse(value.trim())?.toLocal();
  }
  return null;
}

/// The footer stamp: the time alone for a reply from the device's current
/// local day, the date and time for an earlier one. Days are compared as
/// local calendar dates, not as elapsed hours.
String formatReplyTimestamp(DateTime time, DateTime now, String locale) {
  final local = time.toLocal();
  final today = now.toLocal();
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  final clock = DateFormat.jm(locale).format(local);
  if (sameDay) return clock;
  final date = local.year == today.year
      ? DateFormat.MMMd(locale).format(local)
      : DateFormat.yMMMd(locale).format(local);
  return '$date, $clock';
}

/// The approved web search address for an explicit [query]: HTTPS, one
/// encoded `q` parameter and nothing else.
Uri webSearchUri(String query) =>
    Uri.https('www.google.com', '/search', {'q': query.trim()});

/// Opens [uri] outside the app. Tests inject a recorder.
typedef ExternalUriOpener = Future<bool> Function(Uri uri);

Future<bool> _openExternally(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Subtle actions below a completed assistant reply: Copy, Branch in new
/// chat and Search the web, beside the reply's local time. It sits outside
/// the reply's selectable text, so it never competes with selection.
///
/// The caller places the footer's top edge right at the bottom of the
/// reply's last line ([MessageBubble] drops its trailing bubble space when
/// it shows a footer). The painted glyphs then sit [glyphTop] below the
/// reply, and the footer keeps the larger share of the whitespace below
/// itself, so the actions read as part of the reply rather than of the next
/// item.
class ReplyFooter extends StatelessWidget {
  const ReplyFooter({
    required this.onCopy,
    this.timestamp,
    this.onBranch,
    this.contentInset = _glyphInset,
    this.now,
    this.openExternal,
    super.key,
  });

  /// The reply's time, or null to show none.
  final DateTime? timestamp;
  final VoidCallback onCopy;

  /// Distance from the message row's left edge to its prose column.
  final double contentInset;

  /// Null hides Branch in new chat (no session to branch from).
  final VoidCallback? onBranch;

  /// The clock; defaults to now. Tests pin it.
  final DateTime Function()? now;
  final ExternalUriOpener? openExternal;

  static const copyKey = Key('reply-footer-copy');
  static const branchKey = Key('reply-footer-branch');
  static const searchKey = Key('reply-footer-search');
  static const timeKey = Key('reply-footer-time');
  static const _targetSize = 48.0;
  static const _iconSize = 18.0;
  static const _glyphInset = (_targetSize - _iconSize) / 2;

  /// Each later glyph is drawn this much further left inside its own
  /// target, so painted glyphs repeat every 43dp while the 48dp targets
  /// stay separate and never overlap.
  static const _visualTightening = 5.0;

  /// Painted distance from the reply's last line to the top of the glyphs.
  static const glyphTop = 13.0;

  /// Painted distance from the last glyph to the start of the time.
  static const _timeGap = 27.0;

  /// Space below the targets, before the next transcript item's own margin.
  static const bottomGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = HermesTokens.of(context);
    final time = timestamp;
    final locale = Localizations.localeOf(context).toLanguageTag();
    // Raise the glyph inside its target instead of moving the target up, so
    // the target never reaches into the reply's selectable text.
    const glyphAlignmentY = (glyphTop - _glyphInset) / _glyphInset;
    var actionIndex = 0;
    Widget action(Key key, IconData icon, String label, VoidCallback onTap) {
      // Draw the icons a little closer without shrinking or overlapping the
      // tap targets. The first icon still defines the prose alignment.
      final alignment = -actionIndex++ * _visualTightening / _glyphInset;
      return IconButton(
        key: key,
        tooltip: label,
        onPressed: onTap,
        iconSize: _iconSize,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(_targetSize),
          visualDensity: VisualDensity.standard,
          padding: EdgeInsets.zero,
          alignment: Alignment(alignment, glyphAlignmentY),
        ),
        color: tokens.muted,
        icon: Icon(icon),
      );
    }

    // Distance from the last glyph's painted edge to its target's trailing
    // edge; the time's padding makes up the rest of [_timeGap], so the gap
    // is the same whether or not Branch is shown.
    final actionCount = onBranch == null ? 2 : 3;
    final lastGlyphTrailing =
        _glyphInset + (actionCount - 1) * _visualTightening;

    return Padding(
      // Align the painted icon, not the start of its larger tap target.
      padding: EdgeInsets.only(
        left: contentInset - _glyphInset,
        bottom: bottomGap,
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.start,
        children: [
          action(
            copyKey,
            Icons.content_copy_rounded,
            l10n.copy_message,
            onCopy,
          ),
          if (onBranch != null)
            action(
              branchKey,
              Icons.call_split_rounded,
              l10n.reply_branch_new_chat,
              onBranch!,
            ),
          action(
            searchKey,
            Icons.travel_explore_rounded,
            l10n.reply_search_web,
            () => unawaited(
              showWebSearchDialog(
                context,
                openExternal: openExternal ?? _openExternally,
              ),
            ),
          ),
          if (time != null)
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: math.max(0, _timeGap - lastGlyphTrailing),
                end: 8,
              ),
              // Centre the time on the raised glyphs; a taller (large-text)
              // time grows the box instead of being clipped.
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 2 * glyphTop + _iconSize,
                ),
                child: Align(
                  widthFactor: 1,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    formatReplyTimestamp(time, (now ?? DateTime.now)(), locale),
                    key: timeKey,
                    style: tokens.typography.label.copyWith(
                      color: tokens.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Asks for a query in an initially empty, editable field and opens only
/// that query, encoded, after an explicit Search. Cancel, Back or an empty
/// query opens nothing; no reply or transcript text is ever filled in.
Future<void> showWebSearchDialog(
  BuildContext context, {
  required ExternalUriOpener openExternal,
}) async {
  final l10n = context.l10n;
  final query = await showDialog<String>(
    context: context,
    builder: (dialogContext) => _WebSearchDialog(
      title: l10n.reply_search_web,
      hint: l10n.reply_search_hint,
      cancel: l10n.cancel,
      submit: l10n.reply_search_submit,
    ),
  );
  final trimmed = query?.trim() ?? '';
  if (trimmed.isEmpty) return;
  await openExternal(webSearchUri(trimmed));
}

class _WebSearchDialog extends StatefulWidget {
  const _WebSearchDialog({
    required this.title,
    required this.hint,
    required this.cancel,
    required this.submit,
  });

  final String title;
  final String hint;
  final String cancel;
  final String submit;

  @override
  State<_WebSearchDialog> createState() => _WebSearchDialogState();
}

class _WebSearchDialogState extends State<_WebSearchDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('web-search-field'),
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          key: const Key('web-search-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancel),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => FilledButton(
            key: const Key('web-search-submit'),
            onPressed: _controller.text.trim().isEmpty ? null : _submit,
            child: Text(widget.submit),
          ),
        ),
      ],
    );
  }
}
