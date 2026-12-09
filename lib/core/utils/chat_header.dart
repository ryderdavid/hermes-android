import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/agent_thread.dart';
import '../models/chat_connection_status.dart';
import '../theme/hermes_theme.dart';

enum HeaderConnection { normal, reconnecting, disconnected }

HeaderConnection headerConnectionOf(ChatConnectionStatus status) {
  return switch (status) {
    ChatConnectionStatus.connecting ||
    ChatConnectionStatus.connected => HeaderConnection.normal,
    ChatConnectionStatus.reconnecting => HeaderConnection.reconnecting,
    ChatConnectionStatus.offline => HeaderConnection.disconnected,
  };
}

/// The chat's thread roster, as the header counters show it.
///
/// [total] counts every thread, so a roster of only queued or stopped
/// threads still opens the picker; those two states have no counter.
@immutable
class ThreadCounts {
  const ThreadCounts({
    required this.total,
    this.running = 0,
    this.needYou = 0,
    this.failed = 0,
    this.done = 0,
  }) : assert(total >= running + needYou + failed + done);

  final int total;
  final int running;
  final int needYou;
  final int failed;

  /// Finished successfully (native `done` status only).
  final int done;
}

ThreadCounts threadCountsOf(Iterable<AgentThreadState> states) {
  var total = 0;
  var running = 0;
  var needYou = 0;
  var failed = 0;
  var done = 0;
  for (final state in states) {
    total += 1;
    switch (state) {
      case AgentThreadState.running:
        running += 1;
      case AgentThreadState.needsYou:
        needYou += 1;
      case AgentThreadState.failed:
        failed += 1;
      case AgentThreadState.done:
        done += 1;
      case AgentThreadState.queued:
      case AgentThreadState.stopped:
        break;
    }
  }
  return ThreadCounts(
    total: total,
    running: running,
    needYou: needYou,
    failed: failed,
    done: done,
  );
}

enum TitleTrailingKind { reconnecting, disconnected }

/// Line one of the title block: the chat name, plus the connection status
/// word while the connection is degraded. The project lives on line two.
@immutable
class TitleLine {
  const TitleLine({required this.name, this.trailingKind});

  final String name;
  final TitleTrailingKind? trailingKind;
}

TitleLine composeTitleLine({
  required String chatName,
  required HeaderConnection connection,
}) {
  return TitleLine(
    name: chatName,
    trailingKind: switch (connection) {
      HeaderConnection.normal => null,
      HeaderConnection.reconnecting => TitleTrailingKind.reconnecting,
      HeaderConnection.disconnected => TitleTrailingKind.disconnected,
    },
  );
}

/// The trimmed project name, or null when the chat has no project (it then
/// shows the Unassigned label on line two).
String? headerProjectName(String? project) {
  final trimmed = project?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

@immutable
class TitleLineFit {
  const TitleLineFit({
    required this.showTrailing,
    required this.trailingMaxWidth,
    required this.nameMaxWidth,
  });

  final bool showTrailing;
  final double trailingMaxWidth;
  final double nameMaxWidth;
}

/// Fits line one. The status word (when present) never truncates; the chat
/// name ellipsizes instead.
TitleLineFit fitTitleLine({
  required double available,
  required double sepWidth,
  required double statusWidth,
}) {
  final width = math.max(0.0, available);
  if (statusWidth <= 0) {
    return TitleLineFit(
      showTrailing: false,
      trailingMaxWidth: 0,
      nameMaxWidth: width,
    );
  }
  return TitleLineFit(
    showTrailing: true,
    trailingMaxWidth: statusWidth,
    nameMaxWidth: math.max(0.0, width - sepWidth - statusWidth),
  );
}

/// The line-two counters, in display order.
enum ThreadSummaryKind { working, needsYou, failed, finished }

@immutable
class ThreadSummarySegment {
  const ThreadSummarySegment(this.kind, this.count);

  final ThreadSummaryKind kind;
  final int count;
}

/// Working, Needs you, Failed, Finished — each only when its count is
/// above zero. Queued and stopped threads have no counter.
List<ThreadSummarySegment> threadSummarySegments(ThreadCounts counts) {
  return [
    if (counts.running > 0)
      ThreadSummarySegment(ThreadSummaryKind.working, counts.running),
    if (counts.needYou > 0)
      ThreadSummarySegment(ThreadSummaryKind.needsYou, counts.needYou),
    if (counts.failed > 0)
      ThreadSummarySegment(ThreadSummaryKind.failed, counts.failed),
    if (counts.done > 0)
      ThreadSummarySegment(ThreadSummaryKind.finished, counts.done),
  ];
}

@immutable
class ThreadLineFit {
  const ThreadLineFit({required this.showCaret, required this.rows});

  final bool showCaret;
  final List<List<int>> rows;
}

ThreadLineFit fitThreadLine({
  required double available,
  required double iconWidth,
  required List<double> segmentWidths,
  required double sepWidth,
  required double caretWidth,
}) {
  if (segmentWidths.isEmpty) {
    return const ThreadLineFit(showCaret: false, rows: []);
  }
  final contentWidth =
      iconWidth +
      segmentWidths.fold<double>(0, (sum, width) => sum + width) +
      sepWidth * (segmentWidths.length - 1);
  if (contentWidth + caretWidth <= available) {
    return ThreadLineFit(
      showCaret: true,
      rows: [List<int>.generate(segmentWidths.length, (index) => index)],
    );
  }
  if (contentWidth <= available) {
    return ThreadLineFit(
      showCaret: false,
      rows: [List<int>.generate(segmentWidths.length, (index) => index)],
    );
  }

  final rows = <List<int>>[];
  var row = <int>[];
  var rowWidth = 0.0;
  for (var index = 0; index < segmentWidths.length; index += 1) {
    final segmentWidth = segmentWidths[index];
    final leadingWidth = rows.isEmpty ? iconWidth : 0.0;
    final separator = row.isEmpty ? 0.0 : sepWidth;
    final candidate = rowWidth + separator + segmentWidth;
    if (row.isNotEmpty && leadingWidth + candidate > available) {
      rows.add(row);
      row = <int>[];
      rowWidth = segmentWidth;
    } else {
      rowWidth = candidate;
    }
    row.add(index);
  }
  if (row.isNotEmpty) rows.add(row);
  return ThreadLineFit(showCaret: false, rows: rows);
}

@immutable
class SummaryLineFit {
  const SummaryLineFit({
    required this.showProject,
    required this.projectMaxWidth,
    required this.showCaret,
    required this.rows,
  });

  /// Whether the project (or Unassigned) label leads line two.
  final bool showProject;
  final double projectMaxWidth;
  final bool showCaret;

  /// Thread segment indices per visual row; empty when the chat has no
  /// threads.
  final List<List<int>> rows;
}

/// Fits line two:
/// `[folder] project  [arc] 3 [?] 1 [!] 1 [✓] 5 ▾`.
///
/// Each segment is one whole counter (icon plus count); [sepWidth] is the
/// gap between counters and [iconWidth] any leading glyph before the first
/// one. The project group (folder icon of [projectIconWidth] plus the label)
/// is set apart from the counters by a plain [projectGap], not a `•`.
/// [projectWidth] and the returned [SummaryLineFit.projectMaxWidth] cover the
/// label only.
///
/// Gives way in this order: the caret drops first, then the project (it may
/// ellipsize down to [minProjectWidth] before it hides, together with its
/// folder icon), then whole counters wrap. Counters never split or
/// truncate. Without counters the line is the project alone and simply
/// ellipsizes; with [caretOnly] (threads exist, but none has a counter) the
/// caret stays after the project as the picker's only cue.
SummaryLineFit fitSummaryLine({
  required double available,
  required double projectWidth,
  required double iconWidth,
  required List<double> segmentWidths,
  required double sepWidth,
  required double caretWidth,
  double projectIconWidth = 0,
  double? projectGap,
  double minProjectWidth = 72,
  bool caretOnly = false,
}) {
  final width = math.max(0.0, available);
  final gap = projectGap ?? sepWidth;
  if (segmentWidths.isEmpty) {
    final caret = caretOnly ? caretWidth : 0.0;
    return SummaryLineFit(
      showProject: true,
      projectMaxWidth: math.max(
        0.0,
        math.min(projectWidth, width - projectIconWidth - caret),
      ),
      showCaret: caretOnly,
      rows: const [],
    );
  }
  final threadsWidth =
      iconWidth +
      segmentWidths.fold<double>(0, (sum, value) => sum + value) +
      sepWidth * (segmentWidths.length - 1);
  final allSegments = List<int>.generate(segmentWidths.length, (i) => i);
  final projectFloor = math.min(minProjectWidth, projectWidth);
  for (final caret in [true, false]) {
    final room =
        width -
        projectIconWidth -
        threadsWidth -
        gap -
        (caret ? caretWidth : 0);
    if (room >= projectFloor) {
      return SummaryLineFit(
        showProject: true,
        projectMaxWidth: math.min(projectWidth, room),
        showCaret: caret,
        rows: [allSegments],
      );
    }
  }
  final threads = fitThreadLine(
    available: width,
    iconWidth: iconWidth,
    segmentWidths: segmentWidths,
    sepWidth: sepWidth,
    caretWidth: double.infinity,
  );
  return SummaryLineFit(
    showProject: false,
    projectMaxWidth: 0,
    showCaret: false,
    rows: threads.rows,
  );
}

@immutable
class TitleSemanticsStrings {
  const TitleSemanticsStrings({
    required this.working,
    required this.needsYou,
    required this.failed,
    required this.finished,
    required this.reconnecting,
    required this.disconnected,
    required this.project,
    required this.unassigned,
    required this.showThreads,
    this.binding,
  });

  final String Function(int count) working;
  final String Function(int count) needsYou;
  final String Function(int count) failed;
  final String Function(int count) finished;
  final String reconnecting;
  final String disconnected;
  final String Function(String name) project;

  /// Read for a chat without a project ("Quick chat").
  final String unassigned;
  final String showThreads;

  /// "Binding to `project`", read while the chat binds to its project.
  final String Function(String name)? binding;
}

String titleBlockSemanticsLabel(
  TitleSemanticsStrings strings, {
  required String chatName,
  required String? project,
  required HeaderConnection connection,
  required ThreadCounts? counts,
  bool binding = false,
}) {
  final parts = <String>[chatName];
  switch (connection) {
    case HeaderConnection.normal:
      break;
    case HeaderConnection.reconnecting:
      parts.add(strings.reconnecting);
    case HeaderConnection.disconnected:
      parts.add(strings.disconnected);
  }
  final projectName = headerProjectName(project);
  final bindingLabel = strings.binding;
  parts.add(
    projectName == null
        ? strings.unassigned
        : binding && bindingLabel != null
        ? bindingLabel(projectName)
        : strings.project(projectName),
  );
  if (counts != null) {
    for (final segment in threadSummarySegments(counts)) {
      parts.add(switch (segment.kind) {
        ThreadSummaryKind.working => strings.working(segment.count),
        ThreadSummaryKind.needsYou => strings.needsYou(segment.count),
        ThreadSummaryKind.failed => strings.failed(segment.count),
        ThreadSummaryKind.finished => strings.finished(segment.count),
      });
    }
    parts.add(strings.showThreads);
  }
  return parts.join(', ');
}

(Color fill, Color ink)? connectionMarkColors(
  HeaderConnection connection,
  ColorScheme scheme,
  HermesTokens tokens,
) {
  return switch (connection) {
    HeaderConnection.normal => null,
    HeaderConnection.reconnecting => (tokens.warning, scheme.surface),
    HeaderConnection.disconnected => (tokens.danger, scheme.onError),
  };
}
