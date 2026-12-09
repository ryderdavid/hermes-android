// Sequence (openspec hermes-catalog-v1-1, design C3-D7, task 6.2): drawn
// from real A2UI payloads by the real renderer.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog_checks.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_sequence.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/catalog_payloads.dart';
import 'support/sequence_payloads.dart';

Future<A2uiProbe> _pump(
  WidgetTester tester,
  SurfaceEnvelope surface, {
  Size size = const Size(412, 892),
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final probe = await pumpA2ui(tester, surface);
  await tester.pump();
  return probe;
}

void _expectDrawn(WidgetTester tester, A2uiProbe probe) {
  expect(probe.failures, isEmpty);
  expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
  expect(tester.takeException(), isNull);
}

/// The painter of message row [index] in the grid with [grid] key.
HermesSequenceRowPainter _row(
  WidgetTester tester,
  int index, {
  String grid = 'surface-sequence-grid',
}) {
  final paint = tester.widget<CustomPaint>(
    find
        .descendant(
          of: find.descendant(
            of: find.byKey(Key(grid)),
            matching: find.byKey(Key('surface-sequence-message-$index')),
          ),
          matching: find.byType(CustomPaint),
        )
        .first,
  );
  return paint.painter! as HermesSequenceRowPainter;
}

void main() {
  group('Sequence', () {
    testWidgets('protocol handshake: three lifelines and six arrows in order, '
        'a self loop and dashed replies', (tester) async {
      final probe = await _pump(tester, handshakeSequenceSurface());
      _expectDrawn(tester, probe);
      for (final actor in ['Phone', 'Gateway', 'Model']) {
        expect(find.text(actor), findsOneWidget);
      }
      final labels = [
        'prompt',
        'check limits',
        'request',
        'streamed reply',
        'surface parts',
        'turn done',
      ];
      // Rows in order, top to bottom.
      final tops = [for (final l in labels) tester.getTopLeft(find.text(l)).dy];
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i], greaterThan(tops[i - 1]), reason: labels[i]);
      }
      expect(_row(tester, 0).lifelines, hasLength(3));
      expect(
        [for (var i = 0; i < 6; i++) _row(tester, i).message!.kind],
        [
          HermesSequenceKind.sync,
          HermesSequenceKind.self,
          HermesSequenceKind.sync,
          HermesSequenceKind.reply,
          HermesSequenceKind.async,
          HermesSequenceKind.reply,
        ],
      );
      // The loop is on the gateway's lifeline; the reply runs back to it.
      final gateway = _row(tester, 0).lifelines[1];
      expect(_row(tester, 1).from, gateway);
      expect(_row(tester, 1).to, gateway);
      expect(_row(tester, 3).to, gateway);
      expect(_row(tester, 3).from, greaterThan(gateway));
      // Everything fits: no hint, no expand control.
      expect(find.byKey(const Key('surface-sequence-more')), findsNothing);
      expect(find.byKey(const Key('surface-sequence-expand')), findsNothing);
    });

    testWidgets('a screen reader hears the summary, the actors, then each '
        'message in order', (tester) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, handshakeSequenceSurface());
      _expectDrawn(tester, probe);
      final heard = <String>[];
      void walk(SemanticsNode node) {
        if (node.label.isNotEmpty) heard.add(node.label);
        node.visitChildren((child) {
          walk(child);
          return true;
        });
      }

      walk(
        tester.getSemantics(
          find.bySemanticsLabel(RegExp('^The phone sends a prompt')),
        ),
      );
      expect(heard, [
        startsWith('The phone sends a prompt'),
        'Actors: Phone, Gateway, Model',
        '1. Phone to Gateway: prompt',
        '2. Gateway, to itself: check limits',
        '3. Gateway to Model: request',
        '4. Model replies to Gateway: streamed reply',
        '5. Gateway to Phone, without waiting: surface parts',
        '6. Gateway replies to Phone: turn done',
      ]);
      handle.dispose();
    });

    testWidgets('a heading too wide for its column is one ellipsized line, '
        'not a word broken mid-way (hmy-b9hc.3.11)', (tester) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, wideSequenceSurface());
      _expectDrawn(tester, probe);
      final grid = find.byKey(const Key('surface-sequence-grid'));
      Text heading(String label) => tester.widget<Text>(
        find.descendant(of: grid, matching: find.text(label)),
      );
      RenderParagraph paragraph(String label) =>
          tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.descendant(of: grid, matching: find.text(label)),
              matching: find.byType(RichText),
            ),
          );
      // "Payments" does not fit an 80dp column at 412dp.
      expect(heading('Payments').softWrap, isFalse);
      expect(heading('Payments').maxLines, 1);
      expect(heading('Payments').overflow, TextOverflow.ellipsis);
      // One line, as tall as a one-word heading that fits.
      expect(paragraph('Payments').size.height, paragraph('Cart').size.height);
      expect(paragraph('Payments').didExceedMaxLines, isTrue);
      // A heading that fits still wraps between words.
      expect(heading('Cart').softWrap, isTrue);
      expect(heading('Cart').maxLines, 2);
      // The full name is still heard.
      expect(
        find.bySemanticsLabel('Actors: App, API, Cart, Payments, Bank, Mailer'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('wide sequence on a 412dp phone: four columns and a "2 more '
        'actors" hint; the expanded view shows all six and scrolls '
        'sideways', (tester) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, wideSequenceSurface());
      _expectDrawn(tester, probe);
      for (final actor in ['App', 'API', 'Cart', 'Payments']) {
        expect(find.text(actor), findsOneWidget);
      }
      expect(find.text('Bank'), findsNothing);
      expect(find.text('Mailer'), findsNothing);
      expect(find.text('2 more actors'), findsOneWidget);
      expect(_row(tester, 0).lifelines, hasLength(4));
      // Messages to the hidden actors point into the end gutter.
      final gutter = _row(tester, 0).gutter!;
      expect(_row(tester, 4).to, gutter);
      expect(_row(tester, 5).from, gutter);
      // Every message stays a row, and every actor is still heard.
      expect(find.text('fraud check'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Actors: App, API, Cart, Payments, Bank, Mailer'),
        findsOneWidget,
      );
      // Nothing inline scrolls sideways.
      expect(
        find.descendant(
          of: find.byKey(const Key('surface-card-frame')),
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
          ),
        ),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('surface-sequence-expand')));
      await tester.pumpAndSettle();
      final expanded = find.byKey(const Key('surface-sequence-expanded-grid'));
      expect(expanded, findsOneWidget);
      for (final actor in ['Bank', 'Mailer']) {
        expect(
          find.descendant(of: expanded, matching: find.text(actor)),
          findsOneWidget,
        );
      }
      expect(
        _row(tester, 0, grid: 'surface-sequence-expanded-grid').lifelines,
        hasLength(6),
      );
      expect(
        _row(tester, 0, grid: 'surface-sequence-expanded-grid').gutter,
        isNull,
      );
      // Six columns of at least 120dp do not fit 412dp: it scrolls on one
      // axis.
      final scroll = find.byKey(const Key('surface-sequence-expanded-scroll'));
      final before = tester.getTopLeft(expanded).dx;
      await tester.drag(scroll, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(expanded).dx, lessThan(before - 100));

      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(expanded, findsNothing);
      handle.dispose();
    });

    testWidgets('unfolded at 884dp all six columns are inline', (tester) async {
      final probe = await _pump(
        tester,
        wideSequenceSurface(),
        size: const Size(884, 1000),
      );
      _expectDrawn(tester, probe);
      for (final actor in ['Bank', 'Mailer']) {
        expect(find.text(actor), findsOneWidget);
      }
      expect(_row(tester, 0).lifelines, hasLength(6));
      expect(_row(tester, 0).gutter, isNull);
      expect(find.byKey(const Key('surface-sequence-more')), findsNothing);
    });

    testWidgets('labels clamp to two lines inline; the expanded view has '
        'the full text', (tester) async {
      final probe = await _pump(tester, longLabelSequenceSurface());
      _expectDrawn(tester, probe);
      final long = find.textContaining('already failed twice');
      expect(tester.widget<Text>(long).maxLines, 2);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: long, matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isTrue);
      // A clamped label offers the expanded view, with no actor hint.
      expect(find.byKey(const Key('surface-sequence-more')), findsNothing);
      await tester.tap(find.byKey(const Key('surface-sequence-expand')));
      await tester.pumpAndSettle();
      final full = find.descendant(
        of: find.byKey(const Key('surface-sequence-expanded-grid')),
        matching: long,
      );
      expect(tester.widget<Text>(full).maxLines, isNull);
    });

    testWidgets('a broken sequence shows the fallback', (tester) async {
      Future<void> refused(Map<String, dynamic> component, String code) async {
        await tester.pumpWidget(const SizedBox.shrink());
        final probe = await _pump(
          tester,
          honestSurface('s_bad', 'Bad', [component]),
        );
        expect(probe.failures, ['invalid_payload:$code']);
        expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
      }

      // The gateway's refused fixture: a message to an actor not listed.
      await refused(
        sequenceComponent(
          'root',
          ['Client', 'Server'],
          [('a0', 'a1', 'hello', null), ('a1', 'proxy', 'hello back', 'reply')],
        ),
        'dangling_reference',
      );
      // A loop that names two actors, and a call to oneself not marked self.
      await refused(
        sequenceComponent('root', ['A', 'B'], [('a0', 'a1', 'x', 'self')]),
        'enum',
      );
      await refused(
        sequenceComponent('root', ['A', 'B'], [('a0', 'a0', 'x', null)]),
        'enum',
      );
      // Nine actors.
      await refused(
        sequenceComponent(
          'root',
          [for (var i = 0; i < 9; i++) 'A$i'],
          [('a0', 'a1', 'x', null)],
        ),
        'limit',
      );
      // A frame naming an id that is not there.
      await refused(
        sequenceComponent(
          'root',
          ['A', 'B'],
          [('a0', 'a1', 'x', null)],
          frames: [
            {
              'highlight': ['nowhere'],
              'note': 'n',
            },
          ],
        ),
        'dangling_reference',
      );
    });

    test('the checks follow the gateway', () {
      Map<String, Object?> sequence(
        List<Map<String, Object?>> messages, {
        List<String> actors = const ['a', 'b'],
        List<Map<String, Object?>>? frames,
      }) => {
        'component': 'Sequence',
        'actors': [
          for (final id in actors) {'id': id, 'label': id},
        ],
        'messages': messages,
        'summary': 's',
        'frames': ?frames,
      };
      expect(
        hermesComponentProblem(
          sequence(
            [
              {'from': 'a', 'to': 'b', 'label': 'x', 'id': 'm1'},
              {'from': 'b', 'to': 'b', 'label': 'y', 'kind': 'self'},
            ],
            frames: [
              {
                'highlight': ['a', 'm1'],
                'note': 'n',
              },
            ],
          ),
        ),
        isNull,
      );
      // Ids are unique across actors and messages.
      expect(
        hermesComponentProblem(
          sequence([
            {'from': 'a', 'to': 'b', 'label': 'x', 'id': 'a'},
          ]),
        ),
        'duplicate_id',
      );
      expect(
        hermesComponentProblem(
          sequence([
            {'from': 'a', 'to': 'b', 'label': 'x', 'kind': 'later'},
          ]),
        ),
        'enum',
      );
      expect(
        hermesComponentProblem(sequence(const [], actors: ['a', 'b'])),
        'limit',
      );
      expect(
        hermesComponentProblem(
          sequence(
            [
              {'from': 'a', 'to': 'a', 'label': 'x', 'kind': 'self'},
            ],
            actors: ['a'],
          ),
        ),
        'limit',
      );
      expect(
        hermesComponentProblem(
          sequence([
            for (var i = 0; i < 41; i++)
              {'from': 'a', 'to': 'b', 'label': '$i'},
          ]),
        ),
        'limit',
      );
    });
  });
}
