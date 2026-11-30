import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/chat_density_preference.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/message_selection_area.dart';
import 'package:hermes_android/core/widgets/reply_footer.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

Widget _app(
  Widget child, {
  Locale locale = const Locale('en'),
  double scale = 1,
}) => MaterialApp(
  theme: hermesTheme(Brightness.light),
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: Scaffold(body: ListView(children: [child])),
);

void main() {
  group('timestamps', () {
    test('parse seconds, milliseconds, ISO and DateTime; never invent', () {
      final at = DateTime.utc(2026, 11, 29, 9, 30);
      final seconds = at.millisecondsSinceEpoch / 1000;
      expect(replyTimestampOf(seconds), at.toLocal());
      expect(replyTimestampOf(at.millisecondsSinceEpoch), at.toLocal());
      expect(replyTimestampOf(at.toIso8601String()), at.toLocal());
      expect(replyTimestampOf('$seconds'), at.toLocal());
      expect(replyTimestampOf(null), isNull);
      expect(replyTimestampOf(''), isNull);
      expect(replyTimestampOf('soon'), isNull);
      expect(replyTimestampOf(0), isNull);
    });

    test('today shows time only; an earlier local day adds the date', () async {
      await initializeDateFormatting();
      String f(DateTime t, DateTime now, String locale) => formatReplyTimestamp(
        t,
        now,
        locale,
      ).replaceAll(RegExp('[\u00a0\u202f]'), ' ');
      final now = DateTime(2026, 11, 29, 0, 10);
      // 23:50 yesterday is 20 minutes ago but an earlier calendar day.
      final lateYesterday = DateTime(2026, 11, 28, 23, 50);
      final earlyToday = DateTime(2026, 11, 29, 0, 5);
      expect(f(earlyToday, now, 'en'), '12:05 AM');
      expect(f(lateYesterday, now, 'en'), 'Nov 28, 11:50 PM');
      expect(f(DateTime(2025, 3, 4, 14, 0), now, 'en'), 'Mar 4, 2025, 2:00 PM');
      // Locale-specific formats.
      expect(f(earlyToday, now, 'de'), '00:05');
    });
  });

  testWidgets('footer: actions reachable at large text and narrow width; '
      'missing time shows none', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(280, 800);
    addTearDown(tester.view.reset);
    var copied = 0;
    var branched = 0;
    await tester.pumpWidget(
      _app(
        ReplyFooter(
          timestamp: DateTime(2026, 11, 29, 9, 30),
          now: () => DateTime(2026, 11, 29, 12),
          onCopy: () => copied++,
          onBranch: () => branched++,
        ),
        scale: 2,
      ),
    );
    for (final key in [
      ReplyFooter.copyKey,
      ReplyFooter.branchKey,
      ReplyFooter.searchKey,
    ]) {
      final size = tester.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    expect(find.byKey(ReplyFooter.timeKey), findsOneWidget);
    expect(find.byTooltip('Copy message'), findsOneWidget);
    expect(find.byTooltip('Branch in new chat'), findsOneWidget);
    expect(find.byTooltip('Search the web'), findsOneWidget);
    await tester.tap(find.byKey(ReplyFooter.copyKey));
    await tester.tap(find.byKey(ReplyFooter.branchKey));
    expect((copied, branched), (1, 1));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_app(ReplyFooter(onCopy: () {})));
    expect(find.byKey(ReplyFooter.timeKey), findsNothing);
  });

  group('Search the web', () {
    Future<List<Uri>> open(WidgetTester tester) async {
      final opened = <Uri>[];
      await tester.pumpWidget(
        _app(
          ReplyFooter(
            onCopy: () {},
            openExternal: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
        ),
      );
      await tester.tap(find.byKey(ReplyFooter.searchKey));
      await tester.pumpAndSettle();
      return opened;
    }

    testWidgets('starts empty; cancel and Back send nothing', (tester) async {
      final opened = await open(tester);
      final field = tester.widget<TextField>(
        find.byKey(const Key('web-search-field')),
      );
      expect(field.controller!.text, isEmpty);
      // Submit is disabled until there is a query.
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('web-search-submit')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('web-search-cancel')));
      await tester.pumpAndSettle();
      expect(opened, isEmpty);

      await tester.tap(find.byKey(ReplyFooter.searchKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('web-search-field')), 'x');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(opened, isEmpty);
    });

    testWidgets('submit opens only the encoded HTTPS query', (tester) async {
      final opened = await open(tester);
      await tester.enterText(
        find.byKey(const Key('web-search-field')),
        '  flutter & dart?#x  ',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('web-search-submit')));
      await tester.pumpAndSettle();
      expect(opened, hasLength(1));
      final uri = opened.single;
      expect(uri.scheme, 'https');
      expect(uri.host, 'www.google.com');
      expect(uri.path, '/search');
      expect(uri.queryParameters, {'q': 'flutter & dart?#x'});
      expect(uri.fragment, isEmpty);
      expect(uri.toString(), contains('q=flutter+%26+dart%3F%23x'));
    });
  });

  group('in the chat bubble', () {
    for (final density in ChatDensity.values) {
      testWidgets('first action glyph aligns with ${density.name} prose', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            MessageBubble(
              content: 'The build passed.',
              isUser: false,
              density: density,
              showReplyFooter: true,
              onBranch: () {},
            ),
          ),
        );
        final text = tester.getRect(find.byType(MessageSelectionArea));
        final icon = tester.getRect(find.byIcon(Icons.content_copy_rounded));
        expect(icon.left, closeTo(text.left, 0.01));
        expect(icon.top, greaterThan(text.bottom));
        final branch = tester.getRect(find.byIcon(Icons.call_split_rounded));
        final search = tester.getRect(
          find.byIcon(Icons.travel_explore_rounded),
        );
        // Midpoint: glyphs repeat every 43dp (was 45dp).
        expect(branch.left - icon.left, closeTo(43, 0.01));
        expect(search.left - branch.left, closeTo(43, 0.01));
        final targets = [
          ReplyFooter.copyKey,
          ReplyFooter.branchKey,
          ReplyFooter.searchKey,
        ].map((key) => tester.getRect(find.byKey(key))).toList();
        for (final rect in targets) {
          expect(rect.size, const Size(48, 48));
          expect(rect.top, closeTo(targets.first.top, 0.01));
        }
        expect(targets[0].overlaps(targets[1]), isFalse);
        expect(targets[1].overlaps(targets[2]), isFalse);
        // Each painted glyph stays inside its own target.
        for (final (glyph, target) in [
          (icon, targets[0]),
          (branch, targets[1]),
          (search, targets[2]),
        ]) {
          expect(target.contains(glyph.topLeft), isTrue);
          expect(
            target.contains(glyph.bottomRight - const Offset(1, 1)),
            isTrue,
          );
        }
      });

      testWidgets('${density.name}: footer sits nearer the reply than the '
          'next item, and the turn grows no taller', (tester) async {
        Widget reply({required bool footer}) => MessageBubble(
          content: 'The build passed.',
          isUser: false,
          density: density,
          showReplyFooter: footer,
          replyTimestamp: DateTime(2026, 11, 29, 9, 30),
          onBranch: () {},
        );
        await tester.pumpWidget(
          _app(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                reply(footer: true),
                MessageBubble(
                  content: 'Next question',
                  isUser: true,
                  density: density,
                ),
              ],
            ),
          ),
        );
        final prose = tester.getRect(find.byType(MessageSelectionArea).first);
        final copy = tester.getRect(find.byIcon(Icons.content_copy_rounded));
        final search = tester.getRect(
          find.byIcon(Icons.travel_explore_rounded),
        );
        final target = tester.getRect(find.byKey(ReplyFooter.copyKey));
        final time = tester.getRect(find.byKey(ReplyFooter.timeKey));
        final next = tester.getRect(
          find
              .descendant(
                of: find.byType(MessageBubble).last,
                matching: find.byType(DecoratedBox),
              )
              .first,
        );

        // The target begins at the reply's last line, never over its text.
        expect(target.top, closeTo(prose.bottom, 0.01));
        final above = copy.top - prose.bottom;
        final below = next.top - copy.bottom;
        expect(above, closeTo(ReplyFooter.glyphTop, 0.01));
        expect(
          below,
          closeTo(
            48 -
                ReplyFooter.glyphTop -
                18 +
                ReplyFooter.bottomGap +
                density.bubbleMargin.top,
            0.01,
          ),
        );
        // Visibly attached to the reply: well over half again as much space
        // below the actions as above them.
        expect(below, greaterThan(above * 1.5));
        // The time is centred on the glyphs, 27dp after the last one.
        expect(time.center.dy, closeTo(copy.center.dy, 0.5));
        expect(time.left - search.right, closeTo(27, 0.01));
        expect(time.top, greaterThan(prose.bottom));
        expect(time.bottom, lessThan(next.top));

        // Moving whitespace below the footer does not lengthen the turn:
        // the old layout stacked a 48dp footer under the full bubble.
        final withFooter = tester.getSize(find.byType(MessageBubble).first);
        await tester.pumpWidget(_app(reply(footer: false)));
        final bare = tester.getSize(find.byType(MessageBubble));
        expect(withFooter.height, lessThanOrEqualTo(bare.height + 48));
      });
    }

    testWidgets('hidden Branch keeps the 43dp rhythm and the time gap', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          MessageBubble(
            content: 'The build passed.',
            isUser: false,
            showReplyFooter: true,
            replyTimestamp: DateTime(2026, 11, 29, 9, 30),
          ),
        ),
      );
      expect(find.byKey(ReplyFooter.branchKey), findsNothing);
      final copy = tester.getRect(find.byIcon(Icons.content_copy_rounded));
      final search = tester.getRect(find.byIcon(Icons.travel_explore_rounded));
      final time = tester.getRect(find.byKey(ReplyFooter.timeKey));
      expect(search.left - copy.left, closeTo(43, 0.01));
      expect(time.left - search.right, closeTo(27, 0.01));
      final copyTarget = tester.getRect(find.byKey(ReplyFooter.copyKey));
      final searchTarget = tester.getRect(find.byKey(ReplyFooter.searchKey));
      expect(copyTarget.overlaps(searchTarget), isFalse);
      expect(time.left, greaterThanOrEqualTo(searchTarget.right));
    });

    testWidgets('large text on a narrow screen: separate targets, no overlap '
        'with the reply or the time', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(280, 800);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          MessageBubble(
            content: 'The build passed.',
            isUser: false,
            showReplyFooter: true,
            replyTimestamp: DateTime(2025, 3, 4, 14),
            onBranch: () {},
          ),
          scale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      final prose = tester.getRect(find.byType(MessageSelectionArea));
      final copy = tester.getRect(find.byIcon(Icons.content_copy_rounded));
      expect(copy.top - prose.bottom, closeTo(ReplyFooter.glyphTop, 0.01));
      final targets = [
        ReplyFooter.copyKey,
        ReplyFooter.branchKey,
        ReplyFooter.searchKey,
      ].map((key) => tester.getRect(find.byKey(key))).toList();
      final time = tester.getRect(find.byKey(ReplyFooter.timeKey));
      for (final rect in targets) {
        expect(rect.size, const Size(48, 48));
        expect(rect.top, greaterThanOrEqualTo(prose.bottom - 0.01));
        expect(rect.overlaps(time), isFalse);
      }
      expect(targets[0].overlaps(targets[1]), isFalse);
      expect(targets[1].overlaps(targets[2]), isFalse);
    });

    Future<void> pump(WidgetTester tester, {required bool footer}) =>
        tester.pumpWidget(
          _app(
            MessageBubble(
              content: 'The build passed.',
              isUser: false,
              showReplyFooter: footer,
              replyTimestamp: DateTime.now(),
              onBranch: () {},
            ),
          ),
        );

    testWidgets('Copy copies the reply', (tester) async {
      String? clip;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clip = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      await pump(tester, footer: true);
      await tester.tap(find.byKey(ReplyFooter.copyKey));
      await tester.pump();
      expect(clip, 'The build passed.');
    });

    testWidgets('a reply without the footer (streaming, user) shows no '
        'actions', (tester) async {
      await pump(tester, footer: false);
      expect(find.byType(ReplyFooter), findsNothing);
      await tester.pumpWidget(
        _app(
          const MessageBubble(
            content: 'Hi',
            isUser: true,
            showReplyFooter: true,
          ),
        ),
      );
      expect(find.byType(ReplyFooter), findsNothing);
    });
  });
}
