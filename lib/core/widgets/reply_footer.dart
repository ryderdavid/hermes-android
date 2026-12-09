import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../theme/hermes_theme.dart';
import 'reply_line_icon.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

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

/// Subtle actions below a completed assistant reply: Copy, Branch in new
/// chat and Reply, as icons with localized accessible names, beside the
/// reply's local time. It sits outside the reply's selectable text, so it
/// never competes with selection. Reply only quotes this reply into the
/// composer; it never sends (mock: reply-to-message-v4).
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
    this.onReply,
    this.replySelected = false,
    this.contentInset = _glyphInset,
    this.now,
    super.key,
  });

  /// The reply's time, or null to show none.
  final DateTime? timestamp;
  final VoidCallback onCopy;

  /// Distance from the message row's left edge to its prose column.
  final double contentInset;

  /// Null hides Branch in new chat (no session to branch from).
  final VoidCallback? onBranch;

  /// Quotes this reply into the composer; null hides Reply.
  final VoidCallback? onReply;

  /// This reply is the one currently quoted in the composer.
  final bool replySelected;

  /// The clock; defaults to now. Tests pin it.
  final DateTime Function()? now;

  static const copyKey = Key('reply-footer-copy');
  static const branchKey = Key('reply-footer-branch');
  static const replyKey = Key('reply-footer-reply');
  static const timeKey = Key('reply-footer-time');
  static const _targetSize = 48.0;
  static const _iconSize = 18.0;
  static const _glyphInset = (_targetSize - _iconSize) / 2;

  /// Each later glyph is drawn this much further left inside its own
  /// target, so painted glyphs repeat every [glyphPitch] while the 48dp
  /// targets stay separate and never overlap.
  static const _visualTightening = 7.0;

  /// Painted distance from one glyph to the next (mock v4: 41dp).
  static const glyphPitch = _targetSize - _visualTightening;

  /// Painted distance from the reply's last line to the top of the glyphs.
  static const glyphTop = 13.0;

  /// Painted distance from the last glyph to the start of the time: more
  /// than the pitch's gap between glyphs, so the time reads apart from the
  /// actions.
  static const timeGap = 33.0;

  /// Space below the targets, before the next transcript item's own margin.
  static const bottomGap = 6.0;

  /// Diameter of each press glow, centred on its glyph: the Material 3 state
  /// layer, less than [glyphPitch] so neighbouring glows never touch.
  static const glowSize = 40.0;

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
    Widget action(
      Key key,
      Widget icon,
      String label,
      VoidCallback onTap, {
      bool? selected,
    }) {
      // Draw the icons a little closer without shrinking or overlapping the
      // tap targets. The first icon still defines the prose alignment.
      final alignment = Alignment(
        -actionIndex++ * _visualTightening / _glyphInset,
        glyphAlignmentY,
      );
      final color = selected ?? false
          ? Theme.of(context).colorScheme.primary
          : tokens.muted;
      // Not an IconButton: its ink fills, and is clipped to, its own 48dp
      // box, so the glow sat off-centre from a raised, tightened glyph. The
      // ink here is a circle on the glyph, painted on the footer's Material;
      // the 48dp target is unchanged (hermes-agent-4x0).
      return Semantics(
        key: key,
        container: true,
        button: true,
        enabled: true,
        // Only Reply has a selected state (the reply quoted in the
        // composer); screen readers hear it with the button.
        selected: selected,
        child: Tooltip(
          message: label,
          child: _GlyphInkWell(
            glyphAlignment: alignment,
            onTap: onTap,
            // The state layer IconButton.styleFrom(foregroundColor:) gave.
            overlayColor: WidgetStateProperty<Color?>.fromMap({
              WidgetState.pressed: color.withValues(alpha: 0.1),
              WidgetState.hovered: color.withValues(alpha: 0.08),
              WidgetState.focused: color.withValues(alpha: 0.1),
            }),
            child: SizedBox.square(
              dimension: _targetSize,
              child: Align(
                alignment: alignment,
                child: IconTheme.merge(
                  data: IconThemeData(size: _iconSize, color: color),
                  child: icon,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Distance from the last glyph's painted edge to its target's trailing
    // edge; the time's padding makes up the rest of [timeGap], so the gap
    // is the same whichever actions are shown.
    final actionCount =
        1 + (onBranch == null ? 0 : 1) + (onReply == null ? 0 : 1);
    final lastGlyphTrailing =
        _glyphInset + (actionCount - 1) * _visualTightening;

    final footer = Padding(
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
            const Icon(HermesIcons.contentCopy),
            l10n.copy_message,
            onCopy,
          ),
          if (onBranch != null)
            action(
              branchKey,
              const Icon(HermesIcons.callSplit),
              l10n.reply_branch_new_chat,
              onBranch!,
            ),
          if (onReply != null)
            action(
              replyKey,
              // A constant-stroke line arrow, matching the even weight of
              // Copy and Branch (hmy-0zx); same 18dp box, tint and mirroring.
              const ReplyLineIcon(),
              l10n.reply_to_message,
              onReply!,
              selected: replySelected,
            ),
          if (time != null)
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: math.max(0, timeGap - lastGlyphTrailing),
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
    // Hosts the actions' ink, so a glow may reach past its own target.
    return Material(type: MaterialType.transparency, child: footer);
  }
}

/// An [InkWell] whose highlight and splash are a [ReplyFooter.glowSize]
/// circle centred on the glyph that [glyphAlignment] places in its target,
/// rather than the whole target. The circle may reach past the target into
/// the footer's Material; taps still land on the target alone.
class _GlyphInkWell extends InkWell {
  const _GlyphInkWell({
    required this.glyphAlignment,
    super.onTap,
    super.overlayColor,
    super.child,
  }) : super(customBorder: const CircleBorder());

  final Alignment glyphAlignment;

  @override
  RectCallback getRectCallback(RenderBox referenceBox) =>
      () => Rect.fromCircle(
        center: glyphAlignment
            .inscribe(
              const Size.square(ReplyFooter._iconSize),
              Offset.zero & referenceBox.size,
            )
            .center,
        radius: ReplyFooter.glowSize / 2,
      );
}
