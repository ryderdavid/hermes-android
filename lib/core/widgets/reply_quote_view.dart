import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../utils/reply_quote.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// A quoted Hermes reply: a tonal bubble with a classic straight bar inset
/// inside it (not on its outer edge), a "Replying to Hermes" label and a
/// bounded preview of the quoted text (mock: reply-to-message-v4).
///
/// The preview is only visual: long quotes are cut to [maxLines] with an
/// ellipsis, while the whole quote still travels with the message.
///
/// In the composer pass [onRemove] for the removable quote above the draft;
/// in a sent bubble leave it null.
class ReplyQuoteView extends StatelessWidget {
  const ReplyQuoteView({
    required this.quote,
    this.onRemove,
    this.maxLines = 3,
    this.background,
    this.foreground,
    super.key,
  });

  final ReplyQuote quote;

  /// Removes the quote; null shows no remove control.
  final VoidCallback? onRemove;

  /// Lines of quoted text shown before the preview ellipsizes.
  final int maxLines;

  /// Bubble and text colours; default to the primary container pair.
  final Color? background;
  final Color? foreground;

  static const composerKey = Key('composer-reply-quote');
  static const removeKey = Key('composer-reply-quote-remove');
  static const sentKey = Key('sent-reply-quote');
  static const barKey = Key('reply-quote-bar');

  /// Width of the inset bar.
  static const double barWidth = 3;

  /// Space between the bubble's leading edge and the bar.
  static const double barInset = 10;

  static const double radius = 13;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final fg = foreground ?? scheme.onPrimaryContainer;
    final label = l10n.reply_quote_label;
    return Semantics(
      container: true,
      label: label,
      value: quote.text,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background ?? scheme.primaryContainer,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: barInset,
            top: onRemove == null ? 8 : 4,
            bottom: onRemove == null ? 8 : 4,
            end: onRemove == null ? 10 : 2,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: onRemove == null ? 1 : 5,
                  ),
                  child: DecoratedBox(
                    key: barKey,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: const SizedBox(width: barWidth),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: ExcludeSemantics(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: onRemove == null ? 0 : 4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            quote.text,
                            maxLines: maxLines,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: fg.withValues(alpha: 0.86),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (onRemove != null)
                  Align(
                    alignment: Alignment.topCenter,
                    child: IconButton(
                      key: removeKey,
                      onPressed: onRemove,
                      tooltip: l10n.reply_quote_remove,
                      iconSize: 20,
                      style: IconButton.styleFrom(
                        fixedSize: const Size.square(48),
                        foregroundColor: fg,
                      ),
                      icon: const Icon(HermesIcons.close),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
