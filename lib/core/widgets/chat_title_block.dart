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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final l10n = context.l10n;
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final line = composeTitleLine(
      chatName: chatName,
      project: project,
      connection: connection,
    );
    final nameStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final projectStyle = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w500,
      color: scheme.onSurfaceVariant,
    );
    final statusStyle = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
      color: switch (connection) {
        HeaderConnection.reconnecting => tokens.warning,
        HeaderConnection.disconnected => tokens.danger,
        HeaderConnection.normal => scheme.onSurfaceVariant,
      },
    );
    final trailing = switch (line.trailingKind) {
      TitleTrailingKind.reconnecting => l10n.chat_connection_reconnecting,
      TitleTrailingKind.disconnected => l10n.chat_connection_disconnected,
      TitleTrailingKind.project => line.trailing,
      null => null,
    };
    final trailingStyle = connection == HeaderConnection.normal
        ? projectStyle
        : statusStyle;
    final separatorStyle = projectStyle?.copyWith(color: scheme.outlineVariant);
    final threadStyle = theme.textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w500,
      color: scheme.onSurfaceVariant,
    );
    final attentionStyle = threadStyle?.copyWith(
      fontWeight: FontWeight.w600,
      color: tokens.warning,
    );
    final failedStyle = threadStyle?.copyWith(
      fontWeight: FontWeight.w600,
      color: tokens.danger,
    );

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
    String segmentLabel(ThreadSummarySegment segment) {
      return switch (segment.kind) {
        ThreadSummaryKind.threads => l10n.chat_header_threads_count(
          segment.count,
        ),
        ThreadSummaryKind.needYou => l10n.chat_header_need_you(segment.count),
        ThreadSummaryKind.failed => l10n.chat_header_failed(segment.count),
      };
    }

    TextStyle? segmentStyle(ThreadSummarySegment segment) {
      return switch (segment.kind) {
        ThreadSummaryKind.threads => threadStyle,
        ThreadSummaryKind.needYou => attentionStyle,
        ThreadSummaryKind.failed => failedStyle,
      };
    }

    final semantics = titleBlockSemanticsLabel(
      TitleSemanticsStrings(
        threadsCount: l10n.chat_header_threads_count,
        needYou: l10n.chat_header_need_you,
        failed: l10n.chat_header_failed,
        reconnecting: l10n.chat_connection_reconnecting,
        disconnected: l10n.chat_connection_disconnected,
        project: l10n.chat_title_project,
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
        final separatorWidth = measure(' • ', separatorStyle);
        final titleFit = fitTitleLine(
          available: available,
          nameWidth: measure(line.name, nameStyle),
          sepWidth: separatorWidth,
          trailingWidth: trailing == null
              ? 0
              : measure(trailing, trailingStyle),
          trailingIsStatus: connection != HeaderConnection.normal,
        );
        final threadFit = fitThreadLine(
          available: available,
          iconWidth: 20,
          segmentWidths: [
            for (final segment in segments)
              measure(segmentLabel(segment), segmentStyle(segment)),
          ],
          sepWidth: measure(' • ', threadStyle),
          caretWidth: 20,
        );
        final firstLineHeight = math.max(
          lineHeight(line.name, nameStyle),
          trailing == null ? 0 : lineHeight(trailing, trailingStyle),
        );
        final summaryLineHeight = counts == null
            ? 0.0
            : lineHeight(segmentLabel(segments.first), threadStyle);
        final preferredHeight = math.max(
          52.0,
          firstLineHeight +
              (counts == null
                  ? 0.0
                  : 2.0 + summaryLineHeight * threadFit.rows.length) +
              8.0,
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
        // separator and project/status sit right after it.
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
            if (trailing != null && titleFit.showTrailing) ...[
              Text(' • ', style: separatorStyle),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: titleFit.trailingMaxWidth,
                ),
                child: Text(
                  trailing,
                  key: Key(
                    connection == HeaderConnection.normal
                        ? 'chat-title-project'
                        : 'chat-title-status',
                  ),
                  maxLines: 1,
                  overflow: connection == HeaderConnection.normal
                      ? TextOverflow.ellipsis
                      : TextOverflow.visible,
                  softWrap: false,
                  style: trailingStyle,
                ),
              ),
            ],
          ],
        );

        Widget summaryRow(List<int> row, {required bool first}) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (first) ...[
                Icon(Icons.hub_outlined, size: 16, color: scheme.primary),
                const SizedBox(width: 4),
              ],
              for (var position = 0; position < row.length; position += 1) ...[
                if (position > 0) Text(' • ', style: threadStyle),
                Text(
                  segmentLabel(segments[row[position]]),
                  maxLines: 1,
                  softWrap: false,
                  style: segmentStyle(segments[row[position]]),
                ),
              ],
              if (first && threadFit.showCaret)
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.arrow_drop_down,
                    key: const Key('chat-thread-summary-caret'),
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          );
        }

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
                    if (counts != null) ...[
                      const SizedBox(height: 2),
                      Column(
                        key: const Key('chat-thread-summary'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (
                            var index = 0;
                            index < threadFit.rows.length;
                            index += 1
                          )
                            summaryRow(
                              threadFit.rows[index],
                              first: index == 0,
                            ),
                        ],
                      ),
                    ],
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
