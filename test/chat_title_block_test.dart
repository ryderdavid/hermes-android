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
  parts.add(switch (connection) {
    HeaderConnection.normal => 'Project $project',
    HeaderConnection.reconnecting => 'Reconnecting',
    HeaderConnection.disconnected => 'Disconnected',
  });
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
        if (connection == HeaderConnection.normal) {
          expect(find.byKey(const Key('chat-title-project')), findsOneWidget);
          expect(find.text('Hermes'), findsOneWidget);
          expect(find.byKey(const Key('chat-title-status')), findsNothing);
        } else {
          final status = connection == HeaderConnection.reconnecting
              ? 'Reconnecting'
              : 'Disconnected';
          expect(find.byKey(const Key('chat-title-project')), findsNothing);
          final statusText = tester.widget<Text>(
            find.byKey(const Key('chat-title-status')),
          );
          expect(statusText.data, status);
          expect(find.text('Hermes'), findsNothing);
          expect(
            statusText.style?.color,
            connection == HeaderConnection.reconnecting
                ? tokens.warning
                : tokens.danger,
          );
        }

        final summary = find.byKey(const Key('chat-thread-summary'));
        final caret = find.byKey(const Key('chat-thread-summary-caret'));
        if (counts == null) {
          expect(summary, findsNothing);
          expect(caret, findsNothing);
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

  testWidgets('project ellipsizes then hides before the chat name', (
    tester,
  ) async {
    const name = 'Release';
    const project = 'A very long project name that must give way first';
    await _pump(tester, width: 280, chatName: name, project: project);
    expect(find.byKey(const Key('chat-title-project')), findsOneWidget);
    expect(find.text(name), findsOneWidget);

    await _pump(tester, width: 100, chatName: name, project: project);
    expect(find.byKey(const Key('chat-title-project')), findsNothing);
    expect(find.text(name), findsOneWidget);
    expect(find.textContaining('•'), findsNothing);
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

  for (final connection in HeaderConnection.values) {
    testWidgets('${connection.name}: trailing sits right after a short name', (
      tester,
    ) async {
      await _pump(tester, connection: connection, width: 600);
      final trailingKey = Key(
        connection == HeaderConnection.normal
            ? 'chat-title-project'
            : 'chat-title-status',
      );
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

  testWidgets('line two drops caret then wraps without edge separators', (
    tester,
  ) async {
    const counts = ThreadCounts(total: 4, needYou: 1, failed: 2);
    await _pump(tester, counts: counts, width: 600);
    final originalHeight = tester
        .getRect(find.byKey(const Key('chat-thread-summary')))
        .height;
    var sawCaretDrop = false;
    var sawWrap = false;

    for (final width in [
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
      if (caret.evaluate().isEmpty) sawCaretDrop = true;
      if (height > originalHeight) {
        sawWrap = true;
        expect(sawCaretDrop, isTrue);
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
