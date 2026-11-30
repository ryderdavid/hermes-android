import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/hermes_theme.dart';
import '../utils/chat_header.dart';

class ChatTitleBlock extends StatelessWidget {
  const ChatTitleBlock({
    required this.chatName,
    required this.project,
    required this.connection,
    required this.counts,
    this.onTap,
    this.expanded = false,
    this.onToolbarHeightChanged,
    super.key,
  });

  final String chatName;
  final String? project;
  final HeaderConnection connection;
  final ThreadCounts? counts;
  final VoidCallback? onTap;
  final bool expanded;
  final ValueChanged<double>? onToolbarHeightChanged;

  static const double baseToolbarHeight = 64;

  /// Folder icon before the project label on line two.
  static const double projectIconSize = 16;
  static const double projectIconGap = 4;

  /// Plain space between the project group and the first counter (no `•`).
  static const double projectGroupGap = 12;

  /// Thread-status counters on line two: glyph, a hairline gap, the count;
  /// counters are set apart by [counterGap] (approved mock v3).
  static const double counterIconSize = 16;
  static const double counterIconGap = 2;
  static const double counterGap = 6;
  static const double caretSize = 20;

  /// Stable key fragment of a counter (`chat-thread-counter-<name>`).
  static String counterKeyName(ThreadSummaryKind kind) => switch (kind) {
    ThreadSummaryKind.working => 'working',
    ThreadSummaryKind.needsYou => 'needs-you',
    ThreadSummaryKind.failed => 'failed',
    ThreadSummaryKind.finished => 'finished',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final l10n = context.l10n;
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final line = composeTitleLine(chatName: chatName, connection: connection);
    final projectName = headerProjectName(project);
    final nameStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final statusStyle = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
      color: switch (connection) {
        HeaderConnection.reconnecting => tokens.warning,
        HeaderConnection.disconnected => tokens.danger,
        HeaderConnection.normal => scheme.onSurfaceVariant,
      },
    );
    final status = switch (line.trailingKind) {
      TitleTrailingKind.reconnecting => l10n.chat_connection_reconnecting,
      TitleTrailingKind.disconnected => l10n.chat_connection_disconnected,
      null => null,
    };
    final separatorStyle = statusStyle?.copyWith(
      fontWeight: FontWeight.w400,
      color: scheme.outlineVariant,
    );
    final threadStyle = theme.textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w500,
      color: scheme.onSurfaceVariant,
    );
    // Counter numbers are neutral; only the glyphs carry state colour.
    final countStyle = threadStyle?.copyWith(
      fontWeight: FontWeight.w600,
      color: scheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final projectLabel = projectName ?? l10n.unassigned;

    double measure(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        maxLines: 1,
        textScaler: textScaler,
        textDirection: textDirection,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    double lineHeight(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        maxLines: 1,
        textScaler: textScaler,
        textDirection: textDirection,
      )..layout();
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final counts = this.counts;
    final segments = counts == null
        ? const <ThreadSummarySegment>[]
        : threadSummarySegments(counts);
    double counterWidth(ThreadSummarySegment segment) =>
        counterIconSize +
        counterIconGap +
        measure('${segment.count}', countStyle);

    // One counter: state glyph plus neutral count, laid out as a single
    // unit so it never splits across rows or truncates.
    Widget counter(ThreadSummarySegment segment) {
      final kind = counterKeyName(segment.kind);
      final Widget glyph = switch (segment.kind) {
        // The running arc of the thread rows; still under reduced motion.
        // Its own layer: the spinning arc must not repaint the title block.
        ThreadSummaryKind.working => RepaintBoundary(
          child: Padding(
            padding: const EdgeInsets.all(1.5),
            child: reduceMotion
                ? CircularProgressIndicator(
                    key: const Key('chat-thread-counter-working-static'),
                    value: 0.75,
                    strokeWidth: 2,
                    color: scheme.primary,
                  )
                : CircularProgressIndicator(
                    key: const Key('chat-thread-counter-working-spinner'),
                    strokeWidth: 2,
                    color: scheme.primary,
                  ),
          ),
        ),
        ThreadSummaryKind.needsYou => Icon(
          Icons.help_outline,
          size: counterIconSize,
          color: tokens.warning,
        ),
        ThreadSummaryKind.failed => Icon(
          Icons.error_outline,
          size: counterIconSize,
          color: tokens.danger,
        ),
        ThreadSummaryKind.finished => Icon(
          Icons.check_circle_outline,
          size: counterIconSize,
          color: tokens.success,
        ),
      };
      return Row(
        key: ValueKey('chat-thread-counter-$kind'),
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            key: ValueKey('chat-thread-counter-$kind-icon'),
            dimension: counterIconSize,
            child: glyph,
          ),
          const SizedBox(width: counterIconGap),
          Text(
            '${segment.count}',
            key: ValueKey('chat-thread-counter-$kind-count'),
            maxLines: 1,
            softWrap: false,
            style: countStyle,
          ),
        ],
      );
    }

    final semantics = titleBlockSemanticsLabel(
      TitleSemanticsStrings(
        working: l10n.chat_header_working,
        needsYou: l10n.chat_header_needs_you,
        failed: l10n.chat_header_failed,
        finished: l10n.chat_header_finished,
        reconnecting: l10n.chat_connection_reconnecting,
        disconnected: l10n.chat_connection_disconnected,
        project: l10n.chat_title_project,
        unassigned: l10n.unassigned,
        showThreads: l10n.chat_title_show_threads,
      ),
      chatName: chatName,
      project: project,
      connection: connection,
      counts: counts,
    );
    final effectiveOnTap = counts == null ? null : onTap;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = math.max(0.0, constraints.maxWidth - 16.0);
        final titleFit = fitTitleLine(
          available: available,
          sepWidth: measure(' • ', separatorStyle),
          statusWidth: status == null ? 0 : measure(status, statusStyle),
        );
        final summaryFit = fitSummaryLine(
          available: available,
          projectWidth: measure(projectLabel, threadStyle),
          iconWidth: 0,
          segmentWidths: [
            for (final segment in segments) counterWidth(segment),
          ],
          sepWidth: counterGap,
          caretWidth: caretSize,
          projectIconWidth: projectIconSize + projectIconGap,
          projectGap: projectGroupGap,
          caretOnly: counts != null && segments.isEmpty,
        );
        final firstLineHeight = math.max(
          lineHeight(line.name, nameStyle),
          status == null ? 0 : lineHeight(status, statusStyle),
        );
        final summaryLineHeight = lineHeight(projectLabel, threadStyle);
        final lineTwoRows = math.max(1, summaryFit.rows.length);
        final preferredHeight = math.max(
          52.0,
          firstLineHeight + 2.0 + summaryLineHeight * lineTwoRows + 8.0,
        );
        final toolbarHeight = math
            .max(baseToolbarHeight, preferredHeight + 12.0)
            .toDouble();
        final heightCallback = onToolbarHeightChanged;
        if (heightCallback != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            heightCallback(toolbarHeight);
          });
        }

        // Caps, not fixed widths: a short name keeps its own width so the
        // separator and status word sit right after it.
        final lineOne = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: titleFit.nameMaxWidth),
              child: Text(
                line.name,
                key: const Key('chat-title-name'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: nameStyle,
              ),
            ),
            if (status != null && titleFit.showTrailing) ...[
              Text(' • ', style: separatorStyle),
              Text(
                status,
                key: const Key('chat-title-status'),
                maxLines: 1,
                overflow: TextOverflow.visible,
                softWrap: false,
                style: statusStyle,
              ),
            ],
          ],
        );

        final projectText = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_outlined,
              key: const Key('chat-title-project-icon'),
              size: projectIconSize,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: projectIconGap),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: summaryFit.projectMaxWidth),
              child: Text(
                projectLabel,
                key: Key(
                  projectName == null
                      ? 'chat-title-unassigned'
                      : 'chat-title-project',
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: threadStyle,
              ),
            ),
          ],
        );

        final caret = AnimatedRotation(
          turns: expanded ? 0.5 : 0,
          duration: const Duration(milliseconds: 200),
          child: Icon(
            Icons.arrow_drop_down,
            key: const Key('chat-thread-summary-caret'),
            size: caretSize,
            color: scheme.onSurfaceVariant,
          ),
        );

        Widget summaryRow(List<int> row, {required bool first}) {
          final leadsWithProject = first && summaryFit.showProject;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadsWithProject) ...[
                projectText,
                const SizedBox(width: projectGroupGap),
              ],
              for (var position = 0; position < row.length; position += 1) ...[
                if (position > 0) const SizedBox(width: counterGap),
                counter(segments[row[position]]),
              ],
              if (first && summaryFit.showCaret) caret,
            ],
          );
        }

        final lineTwo = Column(
          key: const Key('chat-title-line-two'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (summaryFit.rows.isEmpty)
              // Queued or stopped threads only: the caret alone opens the
              // picker. Without threads, the project stands alone.
              summaryFit.showCaret
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [projectText, caret],
                    )
                  : projectText
            else
              for (var index = 0; index < summaryFit.rows.length; index += 1)
                summaryRow(summaryFit.rows[index], first: index == 0),
          ],
        );

        return Semantics(
          container: true,
          button: effectiveOnTap != null,
          label: semantics,
          excludeSemantics: true,
          onTap: effectiveOnTap,
          child: InkWell(
            key: const Key('chat-title-block'),
            onTap: effectiveOnTap,
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(HermesRadius.md),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    lineOne,
                    const SizedBox(height: 2),
                    if (counts == null)
                      lineTwo
                    else
                      KeyedSubtree(
                        key: const Key('chat-thread-summary'),
                        child: lineTwo,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
