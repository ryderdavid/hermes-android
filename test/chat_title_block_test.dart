import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_header.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

Future<void> _pump(
  WidgetTester tester, {
  HeaderConnection connection = HeaderConnection.normal,
  ThreadCounts? counts,
  double width = 600,
  double textScale = 1,
  String chatName = 'Release planning',
  String? project = 'Hermes',
  VoidCallback? onTap,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: ChatTitleBlock(
              chatName: chatName,
              project: project,
              connection: connection,
              counts: counts,
              onTap: onTap,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _semanticsLabel(
  HeaderConnection connection,
  ThreadCounts? counts, {
  String chatName = 'Release planning',
  String? project = 'Hermes',
}) {
  final parts = <String>[chatName];
  switch (connection) {
    case HeaderConnection.normal:
      break;
    case HeaderConnection.reconnecting:
      parts.add('Reconnecting');
    case HeaderConnection.disconnected:
      parts.add('Disconnected');
  }
  parts.add(project == null ? 'Unassigned' : 'Project $project');
  if (counts != null) {
    parts.add('${counts.total} ${counts.total == 1 ? 'thread' : 'threads'}');
    if (counts.needYou > 0) parts.add('${counts.needYou} need you');
    if (counts.failed > 0) parts.add('${counts.failed} failed');
    parts.add('Show threads');
  }
  return parts.join(', ');
}

void main() {
  const countVariants = <String, ThreadCounts?>{
    'none': null,
    'calm': ThreadCounts(total: 2, needYou: 0, failed: 0),
    'needs-you': ThreadCounts(total: 3, needYou: 1, failed: 0),
    'failed': ThreadCounts(total: 4, needYou: 0, failed: 2),
    'both': ThreadCounts(total: 4, needYou: 1, failed: 1),
  };

  for (final connection in HeaderConnection.values) {
    for (final variant in countVariants.entries) {
      testWidgets('${connection.name}: ${variant.key}', (tester) async {
        final counts = variant.value;
        var taps = 0;
        await _pump(
          tester,
          connection: connection,
          counts: counts,
          onTap: () => taps += 1,
        );
        final context = tester.element(find.byType(ChatTitleBlock));
        final scheme = Theme.of(context).colorScheme;
        final tokens = HermesTokens.of(context);

        expect(find.text('Release planning'), findsOneWidget);
        // v7: the project sits on line two in every connection state.
        expect(find.byKey(const Key('chat-title-project')), findsOneWidget);
        expect(find.text('Hermes'), findsOneWidget);
        final name = tester.getRect(find.byKey(const Key('chat-title-name')));
        final projectRect = tester.getRect(
          find.byKey(const Key('chat-title-project')),
        );
        expect(projectRect.top, greaterThanOrEqualTo(name.bottom - 0.5));
        // A folder icon leads the project label.
        final folder = find.byKey(const Key('chat-title-project-icon'));
        expect(folder, findsOneWidget);
        expect(tester.widget<Icon>(folder).icon, Icons.folder_outlined);
        final folderRect = tester.getRect(folder);
        expect(folderRect.right, lessThanOrEqualTo(projectRect.left));
        expect(
          folderRect.center.dy,
          moreOrLessEquals(projectRect.center.dy, epsilon: 2),
        );
        if (connection == HeaderConnection.normal) {
          expect(find.byKey(const Key('chat-title-status')), findsNothing);
        } else {
          final status = connection == HeaderConnection.reconnecting
              ? 'Reconnecting'
              : 'Disconnected';
          final statusText = tester.widget<Text>(
            find.byKey(const Key('chat-title-status')),
          );
          expect(statusText.data, status);
          expect(
            statusText.style?.color,
            connection == HeaderConnection.reconnecting
                ? tokens.warning
                : tokens.danger,
          );
          final statusRect = tester.getRect(
            find.byKey(const Key('chat-title-status')),
          );
          expect(
            statusRect.center.dy,
            moreOrLessEquals(name.center.dy, epsilon: 2),
          );
        }

        final summary = find.byKey(const Key('chat-thread-summary'));
        final caret = find.byKey(const Key('chat-thread-summary-caret'));
        if (counts == null) {
          expect(summary, findsNothing);
          expect(caret, findsNothing);
          expect(find.byIcon(Icons.hub_outlined), findsNothing);
          expect(
            find.textContaining('•'),
            connection == HeaderConnection.normal
                ? findsNothing
                : findsOneWidget,
          );
        } else {
          expect(summary, findsOneWidget);
          expect(caret, findsOneWidget);
          expect(
            find.text(
              '${counts.total} ${counts.total == 1 ? 'thread' : 'threads'}',
            ),
            findsOneWidget,
          );
          if (counts.needYou > 0) {
            expect(find.text('${counts.needYou} need you'), findsOneWidget);
          }
          if (counts.failed > 0) {
            final failed = tester.widget<Text>(
              find.text('${counts.failed} failed'),
            );
            expect(failed.style?.color, tokens.danger);
          }
          final icon = tester.widget<Icon>(find.byIcon(Icons.hub_outlined));
          expect(icon.color, scheme.primary);
          // Project leads line two, then the threads icon and counts, with
          // a plain gap (no separator) between project and threads icon.
          final hubRect = tester.getRect(find.byIcon(Icons.hub_outlined));
          expect(hubRect.left, greaterThan(projectRect.right));
          expect(
            hubRect.left - projectRect.right,
            moreOrLessEquals(ChatTitleBlock.projectGroupGap, epsilon: 0.5),
          );
          expect(
            hubRect.center.dy,
            moreOrLessEquals(projectRect.center.dy, epsilon: 2),
          );
          final separators = find.descendant(
            of: summary,
            matching: find.text(' • '),
          );
          expect(
            separators,
            findsNWidgets(
              (counts.needYou > 0 ? 1 : 0) + (counts.failed > 0 ? 1 : 0),
            ),
          );
          for (var i = 0; i < separators.evaluate().length; i += 1) {
            final rect = tester.getRect(separators.at(i));
            expect(rect.left, greaterThan(hubRect.right));
          }
          await tester.tap(find.byKey(const Key('chat-title-block')));
          expect(taps, 1);
        }

        final semantics = tester.ensureSemantics();
        final label = _semanticsLabel(connection, counts);
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node.getSemanticsData().label, label);
        expect(
          node.getSemanticsData().flagsCollection.isButton,
          counts != null,
        );
        if (counts == null) {
          await tester.tap(find.byKey(const Key('chat-title-block')));
          expect(taps, 0);
        }
        semantics.dispose();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('unassigned chat shows Unassigned on line two', (tester) async {
    await _pump(tester, project: null);
    expect(find.byKey(const Key('chat-title-project')), findsNothing);
    final label = tester.widget<Text>(
      find.byKey(const Key('chat-title-unassigned')),
    );
    expect(label.data, 'Unassigned');
    final folder = find.byKey(const Key('chat-title-project-icon'));
    expect(folder, findsOneWidget);
    expect(tester.widget<Icon>(folder).icon, Icons.folder_outlined);
    expect(
      tester.getRect(folder).right,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const Key('chat-title-unassigned'))).left,
      ),
    );
    final name = tester.getRect(find.byKey(const Key('chat-title-name')));
    expect(
      tester.getRect(find.byKey(const Key('chat-title-unassigned'))).top,
      greaterThanOrEqualTo(name.bottom - 0.5),
    );
    expect(find.textContaining('•'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unassigned chat with threads: folder, no separator', (
    tester,
  ) async {
    await _pump(
      tester,
      project: null,
      counts: const ThreadCounts(total: 2, needYou: 0, failed: 0),
    );
    final folder = tester.getRect(
      find.byKey(const Key('chat-title-project-icon')),
    );
    final label = tester.getRect(
      find.byKey(const Key('chat-title-unassigned')),
    );
    final hub = tester.getRect(find.byIcon(Icons.hub_outlined));
    expect(folder.right, lessThanOrEqualTo(label.left));
    expect(
      hub.left - label.right,
      moreOrLessEquals(ChatTitleBlock.projectGroupGap, epsilon: 0.5),
    );
    expect(find.textContaining('•'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long chat name gets the whole first line', (tester) async {
    const name = 'A very long release planning chat title that runs on';
    await _pump(tester, width: 600, chatName: name, project: 'Hermes');
    final nameText = tester.getRect(find.byKey(const Key('chat-title-name')));
    final block = tester.getRect(find.byKey(const Key('chat-title-block')));
    // Nothing shares line one, so the name fills the block's text width.
    expect(nameText.width, greaterThan(block.width - 24));
    expect(find.byKey(const Key('chat-title-project')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without threads a long project ellipsizes but stays', (
    tester,
  ) async {
    const project = 'A very long project name that must give way first';
    await _pump(tester, width: 120, chatName: 'Release', project: project);
    final text = tester.widget<Text>(
      find.byKey(const Key('chat-title-project')),
    );
    expect(text.overflow, TextOverflow.ellipsis);
    expect(
      tester.getRect(find.byKey(const Key('chat-title-project'))).right,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const Key('chat-title-block'))).right,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('disconnected status never truncates', (tester) async {
    await _pump(tester, width: 260, connection: HeaderConnection.disconnected);
    final status = tester.widget<Text>(
      find.byKey(const Key('chat-title-status')),
    );
    expect(status.data, 'Disconnected');
    expect(status.overflow, TextOverflow.visible);
    expect(
      tester.getRect(find.byKey(const Key('chat-title-status'))).right,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const Key('chat-title-block'))).right,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  for (final connection in [
    HeaderConnection.reconnecting,
    HeaderConnection.disconnected,
  ]) {
    testWidgets('${connection.name}: status sits right after a short name', (
      tester,
    ) async {
      await _pump(tester, connection: connection, width: 600);
      const trailingKey = Key('chat-title-status');
      final name = tester.getRect(find.byKey(const Key('chat-title-name')));
      final trailing = tester.getRect(find.byKey(trailingKey));
      final separator = tester.getRect(find.text(' • '));
      // The name box hugs the text, so name, separator and trailing are
      // contiguous rather than the trailing being pushed to the far edge.
      expect(separator.left, moreOrLessEquals(name.right, epsilon: 0.5));
      expect(trailing.left, moreOrLessEquals(separator.right, epsilon: 0.5));
      final block = tester.getRect(find.byKey(const Key('chat-title-block')));
      expect(block.right - trailing.right, greaterThan(100));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('line two drops caret, then project, then wraps cleanly', (
    tester,
  ) async {
    const counts = ThreadCounts(total: 4, needYou: 1, failed: 2);
    await _pump(tester, counts: counts, width: 600);
    expect(find.byKey(const Key('chat-thread-summary-caret')), findsOneWidget);
    expect(find.byKey(const Key('chat-title-project')), findsOneWidget);
    final originalHeight = tester
        .getRect(find.byKey(const Key('chat-thread-summary')))
        .height;
    var sawCaretDrop = false;
    var sawProjectDrop = false;
    var sawWrap = false;

    for (final width in [
      400.0,
      360.0,
      320.0,
      280.0,
      240.0,
      210.0,
      190.0,
      170.0,
      150.0,
      130.0,
      110.0,
      90.0,
      75.0,
    ]) {
      await _pump(tester, counts: counts, width: width);
      final caret = find.byKey(const Key('chat-thread-summary-caret'));
      final height = tester
          .getRect(find.byKey(const Key('chat-thread-summary')))
          .height;
      final project = find.byKey(const Key('chat-title-project'));
      if (caret.evaluate().isEmpty) sawCaretDrop = true;
      if (project.evaluate().isEmpty) {
        expect(sawCaretDrop, isTrue);
        expect(find.byKey(const Key('chat-title-project-icon')), findsNothing);
        sawProjectDrop = true;
      }
      if (height > originalHeight) {
        sawWrap = true;
        expect(sawCaretDrop, isTrue);
        expect(sawProjectDrop, isTrue);
        final rows = tester.widgetList<Row>(
          find.descendant(
            of: find.byKey(const Key('chat-thread-summary')),
            matching: find.byType(Row),
          ),
        );
        for (final row in rows) {
          final texts = row.children.whereType<Text>().toList();
          expect(texts.first.data, isNot(' • '));
          expect(texts.last.data, isNot(' • '));
        }
        break;
      }
    }
    expect(sawCaretDrop, isTrue);
    expect(sawProjectDrop, isTrue);
    expect(sawWrap, isTrue);
    expect(find.text('4 threads'), findsOneWidget);
    expect(find.text('1 need you'), findsOneWidget);
    expect(find.text('2 failed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('1.3x text grows the app bar instead of overflowing', (
    tester,
  ) async {
    var toolbarHeight = ChatTitleBlock.baseToolbarHeight;
    await tester.pumpWidget(
      MaterialApp(
        theme: hermesTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            appBar: AppBar(
              toolbarHeight: toolbarHeight,
              title: ChatTitleBlock(
                chatName: 'A long release planning chat title',
                project: 'A long project name',
                connection: HeaderConnection.normal,
                counts: const ThreadCounts(total: 4, needYou: 1, failed: 2),
                onToolbarHeightChanged: (height) {
                  if (height == toolbarHeight) return;
                  setState(() => toolbarHeight = height);
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      toolbarHeight,
      greaterThanOrEqualTo(ChatTitleBlock.baseToolbarHeight),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(AppBar)).height,
      greaterThanOrEqualTo(toolbarHeight),
    );
  });
}
