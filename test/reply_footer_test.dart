import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/chat_density_preference.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/message_selection_area.dart';
import 'package:hermes_android/core/widgets/reply_footer.dart';
import 'package:hermes_android/core/widgets/reply_line_icon.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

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
      expect(find.byIcon(HermesIcons.travelExplore), findsNothing);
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
      expect(
        _replyPainter(tester).color,
        Theme.of(context).colorScheme.primary,
      );
      // Copy has no selected state to announce.
      expect(
        tester.getSemantics(find.byKey(ReplyFooter.copyKey)),
        isSemantics(hasSelectedState: false),
      );
      handle.dispose();
    });
  });

  group('Reply glyph is the approved constant-stroke line arrow (hmy-0zx)', () {
    testWidgets('Reply draws the line arrow in the 18dp box; Copy and Branch '
        'keep their Material glyphs', (tester) async {
      await tester.pumpWidget(
        _app(ReplyFooter(onCopy: () {}, onBranch: () {}, onReply: () {})),
      );
      final reply = find.byKey(ReplyFooter.replyKey);
      // No filled, tapered Material reply silhouette anywhere.
      // The Reply glyph is the custom Lucide drawing, not an icon font.
      expect(find.byIcon(Icons.reply_rounded), findsNothing);
      expect(find.byIcon(Icons.reply), findsNothing);
      expect(find.byIcon(HermesIcons.reply), findsNothing);
      expect(
        find.descendant(of: reply, matching: find.byType(Icon)),
        findsNothing,
      );
      final glyph = find.descendant(
        of: reply,
        matching: find.byType(ReplyLineIcon),
      );
      expect(glyph, findsOneWidget);
      expect(tester.getSize(glyph), const Size.square(18));
      expect(tester.getSize(reply), const Size.square(48));
      expect(find.byIcon(HermesIcons.contentCopy), findsOneWidget);
      expect(find.byIcon(HermesIcons.callSplit), findsOneWidget);

      // Lucide reply on its 24-unit grid: two open strokes, nominal 2.
      final paint = _replyPainter(tester).strokePaint();
      expect(paint.style, PaintingStyle.stroke);
      expect(paint.strokeWidth, ReplyLinePainter.gridStrokeWidth);
      expect(paint.strokeCap, StrokeCap.round);
      expect(paint.strokeJoin, StrokeJoin.round);
      expect(ReplyLinePainter.gridStrokeWidth, 2);
      expect(ReplyLinePainter.strokeWidthFor(18), 1.5);
      final path = ReplyLinePainter.gridPath();
      final contours = path.computeMetrics().toList();
      expect(contours, hasLength(2));
      expect(contours.every((c) => !c.isClosed), isTrue);
      final bounds = path.getBounds();
      expect(bounds.left, closeTo(4, 0.01));
      expect(bounds.top, closeTo(7, 0.01));
      expect(bounds.right, closeTo(20, 0.01));
      expect(bounds.bottom, closeTo(18, 0.01));
      // Shaft: v-2 (2) + quarter arc r4 (2π) + H4 (12); head: two 5√2 legs.
      // (Path metrics flatten the arc slightly short of 2π.)
      final shaft = contours[0];
      expect(shaft.length, closeTo(2 + 2 * 3.14159265 + 12, 0.25));
      // The elbow is the short quarter turn about (16, 16), up and to the
      // right of its centre, not a three-quarter loop.
      final elbow = shaft
          .getTangentForOffset(2 + (shaft.length - 14) / 2)!
          .position;
      expect((elbow - const Offset(16, 16)).distance, closeTo(4, 0.05));
      expect(elbow.dx, greaterThan(16));
      expect(elbow.dy, lessThan(16));
      expect(contours[1].length, closeTo(2 * 5 * 1.41421356, 0.01));
    });

    testWidgets('unselected Reply is muted like Copy; selected uses primary', (
      tester,
    ) async {
      Future<void> pump({required bool selected}) => tester.pumpWidget(
        _app(
          ReplyFooter(onCopy: () {}, onReply: () {}, replySelected: selected),
        ),
      );
      await pump(selected: false);
      final context = tester.element(find.byKey(ReplyFooter.replyKey));
      final muted = HermesTokens.of(context).muted;
      expect(_replyPainter(tester).color, muted);
      expect(
        tester.widget<Icon>(find.byIcon(HermesIcons.contentCopy)).color ??
            IconTheme.of(
              tester.element(find.byIcon(HermesIcons.contentCopy)),
            ).color,
        muted,
      );
      await pump(selected: true);
      await tester.pumpAndSettle();
      expect(
        _replyPainter(tester).color,
        Theme.of(context).colorScheme.primary,
      );
    });

    testWidgets('paints an open stroke, not the filled arrowhead', (
      tester,
    ) async {
      // At 48px the grid scale is 2: grid point (x, y) is pixel (2x, 2y).
      const side = 48;
      final image = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        const ReplyLinePainter(
          color: Color.fromARGB(255, 255, 255, 255),
        ).paint(ui.Canvas(recorder), const Size.square(48));
        final picture = recorder.endRecording();
        final raster = await picture.toImage(side, side);
        return raster.toByteData(format: ui.ImageByteFormat.rawRgba);
      });
      int alpha(double gx, double gy) {
        final x = (gx * 2).floor();
        final y = (gy * 2).floor();
        return image!.getUint8((y * side + x) * 4 + 3);
      }

      // On the strokes: shaft, elbow, the tip and both chevron legs.
      expect(alpha(12, 12), greaterThan(200));
      expect(alpha(20, 17), greaterThan(200));
      expect(alpha(4.5, 12), greaterThan(200));
      expect(alpha(6.5, 9.5), greaterThan(200));
      expect(alpha(6.5, 14.5), greaterThan(200));
      // Inside the head and under the shaft, where the filled Material
      // silhouette is solid, the line arrow leaves the background.
      expect(alpha(8.5, 10), 0);
      expect(alpha(8.5, 14), 0);
      expect(alpha(14, 15), 0);
    });

    for (final direction in TextDirection.values) {
      testWidgets('${direction.name}: same target, glyph placement and '
          'mirroring as the Material reply icon it replaces', (tester) async {
        var replied = 0;
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _app(
            Directionality(
              textDirection: direction,
              child: MessageBubble(
                content: 'The build passed.',
                isUser: false,
                showReplyFooter: true,
                replyTimestamp: DateTime(2026, 11, 29, 9, 30),
                onBranch: () {},
                onReply: () => replied++,
              ),
            ),
          ),
        );
        final rtl = direction == TextDirection.rtl;
        final reply = find.byKey(ReplyFooter.replyKey);
        final target = tester.getRect(reply);
        final glyph = tester.getRect(find.byType(ReplyLineIcon));
        final branch = tester.getRect(find.byKey(ReplyFooter.branchKey));
        // Baseline (Icons.reply_rounded at 8ef4a595): 48dp target, an 18dp
        // glyph 13dp below its top and drawn 1dp from its left edge (the
        // third glyph's 2×7dp tightening), in both text directions; Reply
        // follows Branch in reading order.
        expect(target.size, const Size.square(48));
        expect(glyph.size, const Size.square(18));
        expect(glyph.top - target.top, closeTo(ReplyFooter.glyphTop, 0.01));
        expect(glyph.left - target.left, closeTo(1, 0.01));
        expect(target.overlaps(branch), isFalse);
        expect(
          rtl ? target.right <= branch.left : target.left >= branch.right,
          isTrue,
        );
        // Mirrored in right-to-left text, as matchTextDirection did.
        expect(_replyPainter(tester).mirrored, rtl);
        // Local tooltip, accessible name and tap.
        expect(find.byTooltip('Reply'), findsOneWidget);
        expect(
          tester.getSemantics(reply),
          isSemantics(tooltip: 'Reply', isButton: true, hasTapAction: true),
        );
        await tester.tap(reply);
        expect(replied, 1);
        handle.dispose();
      });
    }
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
        final icon = tester.getRect(find.byIcon(HermesIcons.contentCopy));
        expect(icon.left, closeTo(text.left, 0.01));
        expect(icon.top, greaterThan(text.bottom));
        final branch = tester.getRect(find.byIcon(HermesIcons.callSplit));
        final search = tester.getRect(find.byType(ReplyLineIcon));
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
        final copy = tester.getRect(find.byIcon(HermesIcons.contentCopy));
        final search = tester.getRect(find.byType(ReplyLineIcon));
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
      final copy = tester.getRect(find.byIcon(HermesIcons.contentCopy));
      final search = tester.getRect(find.byType(ReplyLineIcon));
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
      final copy = tester.getRect(find.byIcon(HermesIcons.contentCopy));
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
  group('press glow sits on its glyph (hermes-agent-4x0)', () {
    Widget footer(TextDirection direction) => _app(
      Directionality(
        textDirection: direction,
        child: ReplyFooter(
          onCopy: () {},
          onBranch: () {},
          onReply: () {},
          timestamp: DateTime(2026, 11, 29, 9, 30),
          now: () => DateTime(2026, 11, 29, 12),
        ),
      ),
    );
    final glyphs = {
      ReplyFooter.copyKey: find.byIcon(HermesIcons.contentCopy),
      ReplyFooter.branchKey: find.byIcon(HermesIcons.callSplit),
      ReplyFooter.replyKey: find.byType(ReplyLineIcon),
    };

    // Recorded from the approved placement (12809ca1) before the glow fix;
    // the fix must not move a glyph, a target or the time.
    const baseline = {
      TextDirection.ltr: (
        glyphs: [Offset(24, 22), Offset(65, 22), Offset(106, 22)],
        targets: [
          Rect.fromLTRB(0, 0, 48, 48),
          Rect.fromLTRB(48, 0, 96, 48),
          Rect.fromLTRB(96, 0, 144, 48),
        ],
        time: Rect.fromLTRB(148, 14, 225.9, 30),
      ),
      TextDirection.rtl: (
        glyphs: [Offset(776, 22), Offset(721, 22), Offset(666, 22)],
        targets: [
          Rect.fromLTRB(752, 0, 800, 48),
          Rect.fromLTRB(704, 0, 752, 48),
          Rect.fromLTRB(656, 0, 704, 48),
        ],
        time: Rect.fromLTRB(574.1, 14, 652, 30),
      ),
    };

    for (final direction in TextDirection.values) {
      testWidgets('${direction.name}: glyphs, targets and time keep their '
          'approved placement', (tester) async {
        await tester.pumpWidget(footer(direction));
        final expected = baseline[direction]!;
        final keys = glyphs.keys.toList();
        for (var i = 0; i < keys.length; i++) {
          expect(tester.getCenter(glyphs[keys[i]]!), expected.glyphs[i]);
          expect(tester.getRect(find.byKey(keys[i])), expected.targets[i]);
        }
        final time = tester.getRect(find.byKey(ReplyFooter.timeKey));
        expect(time.left, closeTo(expected.time.left, 0.05));
        expect(time.top, expected.time.top);
        expect(time.right, closeTo(expected.time.right, 0.05));
        expect(time.bottom, expected.time.bottom);
      });

      testWidgets(
        '${direction.name}: each press glow (highlight and splash) is a '
        'circle centred on its own glyph and bounded clear of its neighbours',
        (tester) async {
          await tester.pumpWidget(footer(direction));
          for (final MapEntry(key: key, value: glyph) in glyphs.entries) {
            final target = find.byKey(key);
            final ink = find.descendant(
              of: target,
              matching: find.byWidgetPredicate((widget) => widget is InkWell),
            );
            // Ink paints on, and is clipped to, the nearest Material.
            final host = find
                .ancestor(of: ink, matching: find.byType(Material))
                .first;
            final glyphCenter = tester.getCenter(glyph);

            // Press at the target's centre and hold. Tap-down waits out the
            // press timeout; then the highlight fades in and the splash grows.
            final gesture = await tester.startGesture(tester.getCenter(target));
            await tester.pump(kPressTimeout);
            await tester.pump(const Duration(milliseconds: 300));
            // Every ink fill (the translucent highlight and the sparkle): a
            // filled path, or a rect drawn under a clip path; the clip and
            // the rect both bound what shows. Ink features record in
            // different frames, so follow the canvas translation; fills are
            // collected in the host's coordinates.
            final fills = <Rect>[];
            var origin = Offset.zero;
            Rect? clip;
            final saved = <(Offset, Rect?)>[];
            expect(
              tester.renderObject(host),
              paints..everything((method, args) {
                switch (method) {
                  case #save || #saveLayer:
                    saved.add((origin, clip));
                  case #restore:
                    (origin, clip) = saved.removeLast();
                  case #translate:
                    origin += Offset(args[0] as double, args[1] as double);
                  case #transform:
                    final shift = MatrixUtils.getAsTranslation(
                      Matrix4.fromFloat64List(args[0] as Float64List),
                    );
                    // Only the mirrored RTL glyph scales; ink only moves.
                    origin += shift ?? Offset.zero;
                  case #clipPath:
                    clip = (args[0] as Path).getBounds().shift(origin);
                  case #drawRect || #drawPath:
                    final paint = args[1] as Paint;
                    final translucent =
                        paint.style == PaintingStyle.fill &&
                        paint.color.a > 0 &&
                        paint.color.a < 1;
                    if (method == #drawPath && translucent) {
                      fills.add((args[0] as Path).getBounds().shift(origin));
                    } else if (method == #drawRect &&
                        clip != null &&
                        (translucent || paint.shader != null)) {
                      fills.add(
                        clip!.intersect((args[0] as Rect).shift(origin)),
                      );
                    }
                }
                return true;
              }),
            );
            await gesture.up();
            await tester.pumpAndSettle();
            expect(fills, isNotEmpty, reason: '$key painted no ink');
            final hostRect = tester.getRect(host);
            for (final fill in fills.map((f) => f.shift(hostRect.topLeft))) {
              expect(fill.center, glyphCenter, reason: '$key ink centre');
              expect(fill.width, fill.height, reason: '$key ink is round');
              // Wider than the glyph, narrower than the 41dp pitch, so it
              // never reaches the next glyph's glow.
              expect(fill.width, greaterThan(18));
              expect(fill.width, lessThan(ReplyFooter.glyphPitch));
              // Not cut off by the Material that hosts the ink.
              expect(
                hostRect.intersect(fill),
                fill,
                reason: '$key ink clipped by its host',
              );
            }
          }
        },
      );
    }
  });
}

/// The painter of the single Reply glyph on screen.
ReplyLinePainter _replyPainter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(ReplyLineIcon),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as ReplyLinePainter;
