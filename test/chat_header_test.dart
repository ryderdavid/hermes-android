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
    threadsCount: l10n.chat_header_threads_count,
    needYou: l10n.chat_header_need_you,
    failed: l10n.chat_header_failed,
    reconnecting: l10n.chat_connection_reconnecting,
    disconnected: l10n.chat_connection_disconnected,
    project: l10n.chat_title_project,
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
    expect(counts.needYou, 1);
    expect(counts.failed, 1);
  });

  test('an unassigned chat has no trailing project or separator', () {
    for (final project in <String?>[null, '', '   ']) {
      final line = composeTitleLine(
        chatName: 'Release',
        project: project,
        connection: HeaderConnection.normal,
      );
      expect(line.name, 'Release');
      expect(line.trailing, isNull);
      expect(line.trailingKind, isNull);
    }
  });

  test('connection status always receives its full width', () {
    final fit = fitTitleLine(
      available: 140,
      nameWidth: 180,
      sepWidth: 12,
      trailingWidth: 92,
      trailingIsStatus: true,
    );
    expect(fit.showTrailing, isTrue);
    expect(fit.trailingMaxWidth, 92);
    expect(fit.nameMaxWidth, 36);
  });

  test('project hides below its 56px minimum and name takes the line', () {
    final shown = fitTitleLine(
      available: 220,
      nameWidth: 100,
      sepWidth: 12,
      trailingWidth: 200,
      trailingIsStatus: false,
    );
    expect(shown.showTrailing, isTrue);
    expect(shown.trailingMaxWidth, 108);
    expect(shown.nameMaxWidth, 100);

    final hidden = fitTitleLine(
      available: 160,
      nameWidth: 100,
      sepWidth: 12,
      trailingWidth: 200,
      trailingIsStatus: false,
    );
    expect(hidden.showTrailing, isFalse);
    expect(hidden.trailingMaxWidth, 0);
    expect(hidden.nameMaxWidth, 160);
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

  test('summary segments omit only zero optional counts', () {
    final segments = threadSummarySegments(
      const ThreadCounts(total: 4, needYou: 0, failed: 2),
    );
    expect(segments.map((segment) => segment.kind), [
      ThreadSummaryKind.threads,
      ThreadSummaryKind.failed,
    ]);
    expect(segments.map((segment) => segment.count), [4, 2]);
  });

  test('semantics use singular and plural English labels', () {
    final l10n = AppLocalizationsEn();
    final strings = _strings(l10n);
    expect(
      titleBlockSemanticsLabel(
        strings,
        chatName: 'Planning',
        project: 'Hermes',
        connection: HeaderConnection.normal,
        counts: const ThreadCounts(total: 1, needYou: 1, failed: 0),
      ),
      'Planning, Project Hermes, 1 thread, 1 need you, Show threads',
    );
    expect(
      titleBlockSemanticsLabel(
        strings,
        chatName: 'Planning',
        project: null,
        connection: HeaderConnection.disconnected,
        counts: const ThreadCounts(total: 3, needYou: 0, failed: 2),
      ),
      'Planning, Disconnected, 3 threads, 2 failed, Show threads',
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
