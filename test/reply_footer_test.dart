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
    var replied = 0;
    await tester.pumpWidget(
      _app(
        ReplyFooter(
          timestamp: DateTime(2026, 11, 29, 9, 30),
          now: () => DateTime(2026, 11, 29, 12),
          onCopy: () => copied++,
          onBranch: () => branched++,
          onReply: () => replied++,
        ),
        scale: 2,
      ),
    );
    for (final key in [
      ReplyFooter.copyKey,
      ReplyFooter.branchKey,
      ReplyFooter.replyKey,
    ]) {
      final size = tester.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    expect(find.byKey(ReplyFooter.timeKey), findsOneWidget);
    expect(find.byTooltip('Copy message'), findsOneWidget);
    expect(find.byTooltip('Branch in new chat'), findsOneWidget);
    expect(find.byTooltip('Reply'), findsOneWidget);
    // Icons only: no visible label beside Reply.
    expect(find.text('Reply'), findsNothing);
    await tester.tap(find.byKey(ReplyFooter.copyKey));
    await tester.tap(find.byKey(ReplyFooter.branchKey));
    await tester.tap(find.byKey(ReplyFooter.replyKey));
    expect((copied, branched, replied), (1, 1, 1));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_app(ReplyFooter(onCopy: () {})));
    expect(find.byKey(ReplyFooter.timeKey), findsNothing);
  });

  group('Reply', () {
    testWidgets('replaces Search the web in place, after Copy and Branch', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          ReplyFooter(
            onCopy: () {},
            onBranch: () {},
            onReply: () {},
            timestamp: DateTime(2026, 11, 29, 9, 30),
            now: () => DateTime(2026, 11, 29, 12),
          ),
        ),
      );
      expect(find.byTooltip('Search the web'), findsNothing);
      expect(find.byIcon(Icons.travel_explore_rounded), findsNothing);
      final copy = tester.getRect(find.byKey(ReplyFooter.copyKey));
      final branch = tester.getRect(find.byKey(ReplyFooter.branchKey));
      final reply = tester.getRect(find.byKey(ReplyFooter.replyKey));
      final time = tester.getRect(find.byKey(ReplyFooter.timeKey));
      expect(copy.left, lessThan(branch.left));
      expect(branch.left, lessThan(reply.left));
      expect(reply.right, lessThanOrEqualTo(time.left));
    });

    testWidgets('localized accessible names; selection is announced', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      Future<void> pump(Locale locale, {bool selected = false}) =>
          tester.pumpWidget(
            _app(
              ReplyFooter(
                onCopy: () {},
                onReply: () {},
                replySelected: selected,
              ),
              locale: locale,
            ),
          );
      await pump(const Locale('de'));
      expect(find.byTooltip('Antworten'), findsOneWidget);
      await pump(const Locale('en'), selected: true);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byKey(ReplyFooter.replyKey)),
        matchesSemantics(
          tooltip: 'Reply',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasFocusAction: true,
          hasTapAction: true,
        ),
      );
      final context = tester.element(find.byKey(ReplyFooter.replyKey));
      final glyph = tester.widget<RichText>(
        find.descendant(
          of: find.byKey(ReplyFooter.replyKey),
          matching: find.byType(RichText),
        ),
      );
      expect(glyph.text.style?.color, Theme.of(context).colorScheme.primary);
      // Copy has no selected state to announce.
      expect(
        tester.getSemantics(find.byKey(ReplyFooter.copyKey)),
        isSemantics(hasSelectedState: false),
      );
      handle.dispose();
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
              onReply: () {},
            ),
          ),
        );
        final text = tester.getRect(find.byType(MessageSelectionArea));
        final icon = tester.getRect(find.byIcon(Icons.content_copy_rounded));
        expect(icon.left, closeTo(text.left, 0.01));
        expect(icon.top, greaterThan(text.bottom));
        final branch = tester.getRect(find.byIcon(Icons.call_split_rounded));
        final search = tester.getRect(find.byIcon(Icons.reply_rounded));
        // Mock v4: glyphs repeat every 41dp (was 43dp).
        expect(ReplyFooter.glyphPitch, 41);
        expect(branch.left - icon.left, closeTo(41, 0.01));
        expect(search.left - branch.left, closeTo(41, 0.01));
        final targets = [
          ReplyFooter.copyKey,
          ReplyFooter.branchKey,
          ReplyFooter.replyKey,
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
          onReply: () {},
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
        final search = tester.getRect(find.byIcon(Icons.reply_rounded));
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
        // The time is centred on the glyphs, 33dp after Reply: more room
        // than between two glyphs, so it reads apart from the actions.
        expect(time.center.dy, closeTo(copy.center.dy, 0.5));
        expect(time.left - search.right, closeTo(ReplyFooter.timeGap, 0.01));
        expect(ReplyFooter.timeGap, 33);
        expect(
          time.left - search.right,
          greaterThan(ReplyFooter.glyphPitch - 18),
        );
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

    testWidgets('hidden Branch keeps the 41dp rhythm and the time gap', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          MessageBubble(
            content: 'The build passed.',
            isUser: false,
            showReplyFooter: true,
            replyTimestamp: DateTime(2026, 11, 29, 9, 30),
            onReply: () {},
          ),
        ),
      );
      expect(find.byKey(ReplyFooter.branchKey), findsNothing);
      final copy = tester.getRect(find.byIcon(Icons.content_copy_rounded));
      final search = tester.getRect(find.byIcon(Icons.reply_rounded));
      final time = tester.getRect(find.byKey(ReplyFooter.timeKey));
      expect(search.left - copy.left, closeTo(41, 0.01));
      expect(time.left - search.right, closeTo(33, 0.01));
      final copyTarget = tester.getRect(find.byKey(ReplyFooter.copyKey));
      final searchTarget = tester.getRect(find.byKey(ReplyFooter.replyKey));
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
            onReply: () {},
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
        ReplyFooter.replyKey,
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
