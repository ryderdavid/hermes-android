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

enum TitleTrailingKind { project, reconnecting, disconnected }

@immutable
class TitleLine {
  const TitleLine({required this.name, this.trailing, this.trailingKind});

  final String name;
  final String? trailing;
  final TitleTrailingKind? trailingKind;
}

TitleLine composeTitleLine({
  required String chatName,
  required String? project,
  required HeaderConnection connection,
}) {
  if (connection == HeaderConnection.reconnecting) {
    return TitleLine(
      name: chatName,
      trailingKind: TitleTrailingKind.reconnecting,
    );
  }
  if (connection == HeaderConnection.disconnected) {
    return TitleLine(
      name: chatName,
      trailingKind: TitleTrailingKind.disconnected,
    );
  }
  final trimmedProject = project?.trim();
  return TitleLine(
    name: chatName,
    trailing: trimmedProject == null || trimmedProject.isEmpty
        ? null
        : trimmedProject,
    trailingKind: trimmedProject == null || trimmedProject.isEmpty
        ? null
        : TitleTrailingKind.project,
  );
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

TitleLineFit fitTitleLine({
  required double available,
  required double nameWidth,
  required double sepWidth,
  required double trailingWidth,
  required bool trailingIsStatus,
  double minProjectWidth = 56,
}) {
  final width = math.max(0.0, available);
  if (trailingWidth <= 0) {
    return TitleLineFit(
      showTrailing: false,
      trailingMaxWidth: 0,
      nameMaxWidth: width,
    );
  }
  if (trailingIsStatus) {
    return TitleLineFit(
      showTrailing: true,
      trailingMaxWidth: trailingWidth,
      nameMaxWidth: math.max(0.0, width - sepWidth - trailingWidth),
    );
  }
  final remaining = width - nameWidth - sepWidth;
  if (remaining < minProjectWidth) {
    return TitleLineFit(
      showTrailing: false,
      trailingMaxWidth: 0,
      nameMaxWidth: width,
    );
  }
  return TitleLineFit(
    showTrailing: true,
    trailingMaxWidth: math.min(trailingWidth, remaining),
    nameMaxWidth: math.min(nameWidth, width),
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
class TitleSemanticsStrings {
  const TitleSemanticsStrings({
    required this.threadsCount,
    required this.needYou,
    required this.failed,
    required this.reconnecting,
    required this.disconnected,
    required this.project,
    required this.showThreads,
  });

  final String Function(int count) threadsCount;
  final String Function(int count) needYou;
  final String Function(int count) failed;
  final String reconnecting;
  final String disconnected;
  final String Function(String name) project;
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
      final trimmedProject = project?.trim();
      if (trimmedProject != null && trimmedProject.isNotEmpty) {
        parts.add(strings.project(trimmedProject));
      }
    case HeaderConnection.reconnecting:
      parts.add(strings.reconnecting);
    case HeaderConnection.disconnected:
      parts.add(strings.disconnected);
  }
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
