import 'dart:math' as math;

import 'package:flutter/material.dart';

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

@immutable
class ThreadCounts {
  const ThreadCounts({
    required this.total,
    required this.needYou,
    required this.failed,
  });

  final int total;
  final int needYou;
  final int failed;
}

ThreadCounts threadCountsOf(Iterable<AgentThreadState> states) {
  var total = 0;
  var needYou = 0;
  var failed = 0;
  for (final state in states) {
    total += 1;
    if (state == AgentThreadState.needsYou) needYou += 1;
    if (state == AgentThreadState.failed) failed += 1;
  }
  return ThreadCounts(total: total, needYou: needYou, failed: failed);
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

enum ThreadSummaryKind { threads, needYou, failed }

@immutable
class ThreadSummarySegment {
  const ThreadSummarySegment(this.kind, this.count);

  final ThreadSummaryKind kind;
  final int count;
}

List<ThreadSummarySegment> threadSummarySegments(ThreadCounts counts) {
  return [
    ThreadSummarySegment(ThreadSummaryKind.threads, counts.total),
    if (counts.needYou > 0)
      ThreadSummarySegment(ThreadSummaryKind.needYou, counts.needYou),
    if (counts.failed > 0)
      ThreadSummarySegment(ThreadSummaryKind.failed, counts.failed),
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
/// `[folder] project  [threads icon] N threads • M need you • O failed ▾`.
///
/// The project group (folder icon of [projectIconWidth] plus the label) is
/// set apart from the threads icon by a plain [projectGap], not a `•`.
/// [projectWidth] and the returned [SummaryLineFit.projectMaxWidth] cover the
/// label only.
///
/// Gives way in this order: the caret drops first, then the project (it may
/// ellipsize down to [minProjectWidth] before it hides, together with its
/// folder icon), then the thread segments wrap. Thread counts never
/// truncate. Without threads the line is the project alone and simply
/// ellipsizes.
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
}) {
  final width = math.max(0.0, available);
  final gap = projectGap ?? sepWidth;
  if (segmentWidths.isEmpty) {
    return SummaryLineFit(
      showProject: true,
      projectMaxWidth: math.max(
        0.0,
        math.min(projectWidth, width - projectIconWidth),
      ),
      showCaret: false,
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
    required this.threadsCount,
    required this.needYou,
    required this.failed,
    required this.reconnecting,
    required this.disconnected,
    required this.project,
    required this.unassigned,
    required this.showThreads,
  });

  final String Function(int count) threadsCount;
  final String Function(int count) needYou;
  final String Function(int count) failed;
  final String reconnecting;
  final String disconnected;
  final String Function(String name) project;
  final String unassigned;
  final String showThreads;
}

String titleBlockSemanticsLabel(
  TitleSemanticsStrings strings, {
  required String chatName,
  required String? project,
  required HeaderConnection connection,
  required ThreadCounts? counts,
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
  parts.add(
    projectName == null ? strings.unassigned : strings.project(projectName),
  );
  if (counts != null) {
    parts.add(strings.threadsCount(counts.total));
    if (counts.needYou > 0) parts.add(strings.needYou(counts.needYou));
    if (counts.failed > 0) parts.add(strings.failed(counts.failed));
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
