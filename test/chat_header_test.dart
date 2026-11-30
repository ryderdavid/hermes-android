import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/models/chat_connection_status.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_header.dart';
import 'package:hermes_android/l10n/app_localizations_en.dart';

TitleSemanticsStrings _strings(AppLocalizationsEn l10n) {
  return TitleSemanticsStrings(
    working: l10n.chat_header_working,
    needsYou: l10n.chat_header_needs_you,
    failed: l10n.chat_header_failed,
    finished: l10n.chat_header_finished,
    reconnecting: l10n.chat_connection_reconnecting,
    disconnected: l10n.chat_connection_disconnected,
    project: l10n.chat_title_project,
    unassigned: l10n.unassigned,
    showThreads: l10n.chat_title_show_threads,
  );
}

double _relativeLuminance(Color color) {
  double channel(double value) {
    return value <= 0.04045
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrast(Color a, Color b) {
  final first = _relativeLuminance(a);
  final second = _relativeLuminance(b);
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('first connect and connected both map to normal', () {
    expect(
      headerConnectionOf(ChatConnectionStatus.connecting),
      HeaderConnection.normal,
    );
    expect(
      headerConnectionOf(ChatConnectionStatus.connected),
      HeaderConnection.normal,
    );
    expect(
      headerConnectionOf(ChatConnectionStatus.reconnecting),
      HeaderConnection.reconnecting,
    );
    expect(
      headerConnectionOf(ChatConnectionStatus.offline),
      HeaderConnection.disconnected,
    );
  });

  test('queued and stopped count only toward the total', () {
    final counts = threadCountsOf(const [
      AgentThreadState.queued,
      AgentThreadState.running,
      AgentThreadState.needsYou,
      AgentThreadState.failed,
      AgentThreadState.stopped,
      AgentThreadState.done,
    ]);
    expect(counts.total, 6);
    expect(counts.running, 1);
    expect(counts.needYou, 1);
    expect(counts.failed, 1);
    expect(counts.done, 1);
  });

  test('each roster state lands in at most one counter', () {
    final counts = threadCountsOf(const [
      AgentThreadState.running,
      AgentThreadState.running,
      AgentThreadState.running,
      AgentThreadState.needsYou,
      AgentThreadState.failed,
      AgentThreadState.done,
      AgentThreadState.done,
      AgentThreadState.queued,
      AgentThreadState.stopped,
    ]);
    expect(counts.total, 9);
    expect(
      counts.running + counts.needYou + counts.failed + counts.done,
      7,
      reason: 'queued and stopped are not misclassified into a counter',
    );
  });

  test('counters run working, needs you, failed, finished', () {
    final segments = threadSummarySegments(
      const ThreadCounts(total: 10, running: 3, needYou: 1, failed: 1, done: 5),
    );
    expect(segments.map((segment) => segment.kind), [
      ThreadSummaryKind.working,
      ThreadSummaryKind.needsYou,
      ThreadSummaryKind.failed,
      ThreadSummaryKind.finished,
    ]);
    expect(segments.map((segment) => segment.count), [3, 1, 1, 5]);
  });

  test('zero counters are omitted', () {
    expect(
      threadSummarySegments(
        const ThreadCounts(total: 10, done: 10),
      ).map((segment) => (segment.kind, segment.count)),
      [(ThreadSummaryKind.finished, 10)],
    );
    expect(
      threadSummarySegments(
        const ThreadCounts(total: 3, running: 1, failed: 2),
      ).map((segment) => segment.kind),
      [ThreadSummaryKind.working, ThreadSummaryKind.failed],
    );
  });

  test('queued or stopped threads alone give no counter', () {
    expect(threadSummarySegments(const ThreadCounts(total: 2)), isEmpty);
    final counts = threadCountsOf(const [
      AgentThreadState.queued,
      AgentThreadState.stopped,
    ]);
    expect(counts.total, 2);
    expect(threadSummarySegments(counts), isEmpty);
  });

  test('caret-only line two keeps the caret and fits the project', () {
    final fit = fitSummaryLine(
      available: 120,
      projectWidth: 200,
      iconWidth: 0,
      segmentWidths: const [],
      sepWidth: 6,
      caretWidth: 20,
      projectIconWidth: 20,
      projectGap: 12,
      caretOnly: true,
    );
    expect(fit.showProject, isTrue);
    expect(fit.showCaret, isTrue);
    expect(fit.rows, isEmpty);
    expect(fit.projectMaxWidth, 80);
  });

  test('line one is the chat name alone while connected', () {
    final line = composeTitleLine(
      chatName: 'Release',
      connection: HeaderConnection.normal,
    );
    expect(line.name, 'Release');
    expect(line.trailingKind, isNull);
    expect(
      composeTitleLine(
        chatName: 'Release',
        connection: HeaderConnection.reconnecting,
      ).trailingKind,
      TitleTrailingKind.reconnecting,
    );
    expect(
      composeTitleLine(
        chatName: 'Release',
        connection: HeaderConnection.disconnected,
      ).trailingKind,
      TitleTrailingKind.disconnected,
    );
  });

  test('blank project names count as unassigned', () {
    for (final project in <String?>[null, '', '   ']) {
      expect(headerProjectName(project), isNull);
    }
    expect(headerProjectName('  Hermes '), 'Hermes');
  });

  test('connection status always receives its full width', () {
    final fit = fitTitleLine(available: 140, sepWidth: 12, statusWidth: 92);
    expect(fit.showTrailing, isTrue);
    expect(fit.trailingMaxWidth, 92);
    expect(fit.nameMaxWidth, 36);

    final plain = fitTitleLine(available: 140, sepWidth: 12, statusWidth: 0);
    expect(plain.showTrailing, isFalse);
    expect(plain.nameMaxWidth, 140);
  });

  test('line two without threads is the project alone', () {
    final fit = fitSummaryLine(
      available: 80,
      projectWidth: 200,
      iconWidth: 20,
      segmentWidths: const [],
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(fit.showProject, isTrue);
    expect(fit.projectMaxWidth, 80);
    expect(fit.showCaret, isFalse);
    expect(fit.rows, isEmpty);
  });

  test('line two drops the caret, then the project, then wraps', () {
    // threads = 20 + 60 + 50 + 40 + 2 * 10 = 190; project 80, sep 10.
    List<double> widths() => const [60, 50, 40];
    final full = fitSummaryLine(
      available: 304,
      projectWidth: 80,
      iconWidth: 20,
      segmentWidths: widths(),
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(full.showProject, isTrue);
    expect(full.projectMaxWidth, 80);
    expect(full.showCaret, isTrue);
    expect(full.rows, const [
      [0, 1, 2],
    ]);

    // Project ellipsizes (down to 72px) while the caret still fits.
    final squeezed = fitSummaryLine(
      available: 300,
      projectWidth: 80,
      iconWidth: 20,
      segmentWidths: widths(),
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(squeezed.showProject, isTrue);
    expect(squeezed.projectMaxWidth, 76);
    expect(squeezed.showCaret, isTrue);

    final noCaret = fitSummaryLine(
      available: 276,
      projectWidth: 80,
      iconWidth: 20,
      segmentWidths: widths(),
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(noCaret.showProject, isTrue);
    expect(noCaret.projectMaxWidth, 76);
    expect(noCaret.showCaret, isFalse);
    expect(noCaret.rows, const [
      [0, 1, 2],
    ]);

    final noProject = fitSummaryLine(
      available: 200,
      projectWidth: 80,
      iconWidth: 20,
      segmentWidths: widths(),
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(noProject.showProject, isFalse);
    expect(noProject.showCaret, isFalse);
    expect(noProject.rows, const [
      [0, 1, 2],
    ]);

    final wrapped = fitSummaryLine(
      available: 90,
      projectWidth: 80,
      iconWidth: 20,
      segmentWidths: widths(),
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(wrapped.showProject, isFalse);
    expect(wrapped.showCaret, isFalse);
    expect(wrapped.rows, const [
      [0],
      [1],
      [2],
    ]);
  });

  test('the folder icon and plain project gap count toward the fit', () {
    // threads = 190; folder 20; gap 12 (no separator); caret 24.
    List<double> widths() => const [60, 50, 40];
    final full = fitSummaryLine(
      available: 326,
      projectWidth: 80,
      iconWidth: 20,
      segmentWidths: widths(),
      sepWidth: 10,
      caretWidth: 24,
      projectIconWidth: 20,
      projectGap: 12,
    );
    expect(full.showProject, isTrue);
    expect(full.projectMaxWidth, 80);
    expect(full.showCaret, isTrue);

    final squeezed = fitSummaryLine(
      available: 320,
      projectWidth: 80,
      iconWidth: 20,
      segmentWidths: widths(),
      sepWidth: 10,
      caretWidth: 24,
      projectIconWidth: 20,
      projectGap: 12,
    );
    expect(squeezed.projectMaxWidth, 74);
    expect(squeezed.showCaret, isTrue);

    final alone = fitSummaryLine(
      available: 80,
      projectWidth: 200,
      iconWidth: 20,
      segmentWidths: const [],
      sepWidth: 10,
      caretWidth: 24,
      projectIconWidth: 20,
      projectGap: 12,
    );
    expect(alone.showProject, isTrue);
    expect(alone.projectMaxWidth, 60);
  });

  test('a short project keeps its full width as the floor', () {
    // A 40px project never hides while 40px of room remains.
    final fit = fitSummaryLine(
      available: 240,
      projectWidth: 40,
      iconWidth: 20,
      segmentWidths: const [60, 50, 40],
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(fit.showProject, isTrue);
    expect(fit.projectMaxWidth, 40);
    expect(fit.showCaret, isFalse);
  });

  test('caret drops before the thread line wraps', () {
    final oneRow = fitThreadLine(
      available: 214,
      iconWidth: 20,
      segmentWidths: const [60, 50, 40],
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(oneRow.showCaret, isTrue);
    expect(oneRow.rows, const [
      [0, 1, 2],
    ]);

    final noCaret = fitThreadLine(
      available: 195,
      iconWidth: 20,
      segmentWidths: const [60, 50, 40],
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(noCaret.showCaret, isFalse);
    expect(noCaret.rows, const [
      [0, 1, 2],
    ]);
  });

  test('wrapping retains every count and has no edge separators', () {
    final fit = fitThreadLine(
      available: 90,
      iconWidth: 20,
      segmentWidths: const [60, 50, 40],
      sepWidth: 10,
      caretWidth: 24,
    );
    expect(fit.showCaret, isFalse);
    expect(fit.rows, const [
      [0],
      [1],
      [2],
    ]);
    expect(fit.rows.expand((row) => row), containsAllInOrder([0, 1, 2]));
    for (final row in fit.rows) {
      expect(row, isNotEmpty);
    }
  });

  test('semantics list the counters in visual order', () {
    final l10n = AppLocalizationsEn();
    final strings = _strings(l10n);
    expect(
      titleBlockSemanticsLabel(
        strings,
        chatName: 'Planning',
        project: 'Hermes',
        connection: HeaderConnection.normal,
        counts: const ThreadCounts(
          total: 10,
          running: 3,
          needYou: 1,
          failed: 1,
          done: 5,
        ),
      ),
      'Planning, Project Hermes, 3 working, 1 needs you, 1 failed, '
      '5 finished, Show threads',
    );
    expect(
      titleBlockSemanticsLabel(
        strings,
        chatName: 'Planning',
        project: 'Hermes',
        connection: HeaderConnection.normal,
        counts: const ThreadCounts(total: 2),
      ),
      'Planning, Project Hermes, Show threads',
    );
    expect(
      titleBlockSemanticsLabel(
        strings,
        chatName: 'Planning',
        project: 'Hermes',
        connection: HeaderConnection.normal,
        counts: const ThreadCounts(total: 3, needYou: 3),
      ),
      'Planning, Project Hermes, 3 need you, Show threads',
    );
    expect(
      titleBlockSemanticsLabel(
        strings,
        chatName: 'Planning',
        project: 'Hermes',
        connection: HeaderConnection.reconnecting,
        counts: null,
      ),
      'Planning, Reconnecting, Project Hermes',
    );
    expect(
      titleBlockSemanticsLabel(
        strings,
        chatName: 'Planning',
        project: null,
        connection: HeaderConnection.disconnected,
        counts: const ThreadCounts(total: 3, done: 1, failed: 2),
      ),
      'Planning, Disconnected, Unassigned, 2 failed, 1 finished, Show threads',
    );
  });

  for (final brightness in Brightness.values) {
    test('connection mark colours use theme roles in $brightness', () {
      final scheme = hermesColorScheme(brightness);
      final tokens = HermesTokens.fromScheme(scheme);
      expect(
        connectionMarkColors(HeaderConnection.normal, scheme, tokens),
        isNull,
      );

      final reconnecting = connectionMarkColors(
        HeaderConnection.reconnecting,
        scheme,
        tokens,
      )!;
      expect(reconnecting.$1, same(tokens.warning));
      expect(reconnecting.$2, same(scheme.surface));
      expect(
        _contrast(reconnecting.$1, reconnecting.$2),
        greaterThanOrEqualTo(4.5),
      );

      final disconnected = connectionMarkColors(
        HeaderConnection.disconnected,
        scheme,
        tokens,
      )!;
      expect(disconnected.$1, same(tokens.danger));
      expect(disconnected.$2, same(scheme.onError));
      expect(
        _contrast(disconnected.$1, disconnected.$2),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
}
