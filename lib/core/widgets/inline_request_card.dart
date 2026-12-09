import 'package:material_ui/material_ui.dart';

import '../theme/hermes_theme.dart';
import '../expressive/loading.dart';

/// The shared shell of every request Hermes puts in the transcript for the
/// owner to answer (hmy-ksqj.1, hmy-yxf8, hmy-v3iy): command approvals,
/// clarify questions and secret prompts.
///
/// Pending, the card is tonal (surfaceContainerHigh) so it reads as
/// something waiting on the owner. Once settled it stays where it was,
/// outlined with no fill, so the transcript reads past it.
class InlineRequestSurface extends StatelessWidget {
  const InlineRequestSurface({
    super.key,
    required this.pending,
    required this.children,
    this.surfaceKey,
    this.compact = false,
    this.semanticsLabel,
  });

  /// Whether the request still waits on the owner.
  final bool pending;

  /// A settled card drawn when it was already settled (a reopened chat)
  /// uses tighter vertical padding.
  final bool compact;
  final Key? surfaceKey;
  final String? semanticsLabel;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final surface = DecoratedBox(
      key: surfaceKey,
      decoration: ShapeDecoration(
        color: pending ? scheme.surfaceContainerHigh : null,
        shape: RoundedRectangleBorder(
          borderRadius: HermesRadius.card,
          side: pending
              ? BorderSide.none
              : BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          HermesSpacing.lg,
          compact ? 14 : HermesSpacing.lg,
          HermesSpacing.lg,
          compact ? 14 : HermesSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Semantics(container: true, label: semanticsLabel, child: surface),
    );
  }
}

/// The round avatar at the start of a request card's header: on
/// primaryContainer while the request waits, quiet once it is settled.
class InlineRequestAvatar extends StatelessWidget {
  const InlineRequestAvatar({
    super.key,
    required this.icon,
    required this.pending,
    this.large = true,
  });

  final IconData icon;
  final bool pending;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = large ? 40.0 : 32.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: pending ? scheme.primaryContainer : scheme.surfaceContainerLow,
      ),
      child: Icon(
        icon,
        size: large ? 22 : 18,
        color: pending ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      ),
    );
  }
}

/// A request card's header: the avatar, a small eyebrow naming who asks
/// ("Hermes is asking"), the request itself as the title, and an optional
/// line under it.
class InlineRequestHeader extends StatelessWidget {
  const InlineRequestHeader({
    super.key,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.pending,
    this.subtitle,
    this.footnote,
    this.titleKey,
    this.selectableTitle = false,
  });

  /// A small line under the subtitle (where a secret goes).
  final String? footnote;

  final IconData icon;
  final String eyebrow;
  final String title;
  final String? subtitle;
  final bool pending;
  final Key? titleKey;

  /// A question the owner may want to copy is selectable.
  final bool selectableTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final titleStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InlineRequestAvatar(icon: icon, pending: pending),
        const SizedBox(width: HermesSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                eyebrow,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Semantics(
                header: true,
                child: selectableTitle
                    ? SelectableText(title, key: titleKey, style: titleStyle)
                    : Text(title, key: titleKey, style: titleStyle),
              ),
              if (subtitle case final String line
                  when line.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  line,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (footnote case final String note
                  when note.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  note,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// How an outcome chip is tinted.
enum InlineOutcomeTone {
  /// Approved, answered, saved: primaryContainer.
  positive,

  /// Denied: errorContainer.
  negative,

  /// Skipped, expired, withdrawn, unknown: a neutral container.
  neutral,
}

/// The outcome of a settled request: a chip that takes the place of the
/// card's actions, and "by you · `time`" beside it for the owner's own
/// answers.
class InlineOutcomeChip extends StatelessWidget {
  const InlineOutcomeChip({
    super.key,
    required this.text,
    required this.tone,
    this.icon,
    this.byYou,
    this.chipKey,
    this.byYouKey,
  });

  final String text;
  final InlineOutcomeTone tone;

  /// Drawn before the text; `null` for none.
  final IconData? icon;

  /// "by you · 19:05", or `null` when the owner did not answer here.
  final String? byYou;
  final Key? chipKey;
  final Key? byYouKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (fill, ink) = switch (tone) {
      InlineOutcomeTone.positive => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      InlineOutcomeTone.negative => (
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      InlineOutcomeTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };
    final glyph = icon;
    final chip = Container(
      key: chipKey,
      constraints: const BoxConstraints(minHeight: 36),
      padding: EdgeInsetsDirectional.fromSTEB(
        glyph != null ? 10 : 14,
        6,
        14,
        6,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(Radius.circular(18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (glyph != null) ...[
            Icon(glyph, size: 18, color: ink),
            const SizedBox(width: HermesSpacing.sm),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      liveRegion: true,
      container: true,
      child: Wrap(
        spacing: 10,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          chip,
          if (byYou case final String line)
            Text(
              line,
              key: byYouKey,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Skip (text) and the filled commit action, right-aligned, as on every
/// request card that takes typed input.
class InlineRequestActions extends StatelessWidget {
  const InlineRequestActions({
    super.key,
    required this.skipLabel,
    required this.commitLabel,
    required this.onSkip,
    required this.onCommit,
    this.sending = false,
    this.skipKey,
    this.commitKey,
  });

  final String skipLabel;
  final String commitLabel;
  final VoidCallback? onSkip;

  /// `null` while there is nothing to commit yet.
  final VoidCallback? onCommit;
  final bool sending;
  final Key? skipKey;
  final Key? commitKey;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: HermesSpacing.sm,
      runSpacing: HermesSpacing.xs,
      children: [
        TextButton(
          key: skipKey,
          onPressed: sending ? null : onSkip,
          style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
          child: Text(skipLabel),
        ),
        FilledButton(
          key: commitKey,
          onPressed: sending ? null : onCommit,
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          child: sending
              ? const SizedBox.square(
                  dimension: 18,
                  child: ExpressiveLoadingIndicator(contained: false),
                )
              : Text(commitLabel),
        ),
      ],
    );
  }
}

/// "by you · 19:05" for [at], in the device's clock format.
String inlineDecidedAt(BuildContext context, DateTime at) =>
    TimeOfDay.fromDateTime(at.toLocal()).format(context);
