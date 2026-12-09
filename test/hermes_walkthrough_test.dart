// Walkthrough frames on Diagram and Sequence (openspec hermes-catalog-v1-1,
// design C3-D6, task 5.2): drawn from the gateway's fixtures by the real
// renderer.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog_checks.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_walkthrough.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/catalog_payloads.dart';
import 'support/l10n_test_utils.dart';
import 'support/sequence_payloads.dart';

const _diagramNotes = [
  'The owner sends a prompt from the phone.',
  'The gateway checks the turn against its limits.',
  'Over a limit, the turn is refused with a reason.',
  'Within them, the model writes the reply.',
  'The reply streams back to the phone as it is written.',
];

/// Pumps [surface] on a phone, with reduced motion and a screen reader as
/// asked.
Future<A2uiProbe> _pump(
  WidgetTester tester,
  SurfaceEnvelope surface, {
  bool reduced = false,
  bool screenReader = false,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(412, 1400);
  addTearDown(tester.view.reset);
  final probe = A2uiProbe();
  await tester.pumpWidget(
    testAppWithL10n(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduced,
            accessibleNavigation: screenReader,
          ),
          child: Scaffold(
            body: ListView(children: [a2uiSurfaceCard(surface, probe: probe)]),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  expect(probe.failures, isEmpty);
  expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
  return probe;
}

String _position(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('surface-frames-position'))).data!;

/// The note the stepper shows.
String _note(WidgetTester tester) {
  final stack = tester.widget<IndexedStack>(
    find.byKey(const Key('surface-frames-note')),
  );
  return (stack.children[stack.index!] as Text).data!;
}

double _nodeOpacity(WidgetTester tester, String id) => tester
    .widget<Opacity>(
      find
          .descendant(
            of: find.byKey(Key('surface-diagram-node-$id')),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

/// The opacity of message [index]'s label in the inline sequence.
double _messageOpacity(WidgetTester tester, int index) => tester
    .widget<Opacity>(
      find
          .descendant(
            of: find.descendant(
              of: find.byKey(const Key('surface-sequence-grid')),
              matching: find.byKey(Key('surface-sequence-message-$index')),
            ),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<IconButton>(find.byKey(Key(key))).onPressed != null;

void main() {
  group('Diagram frames', () {
    testWidgets('starts on the first frame: its nodes highlighted, the rest '
        'dimmed', (tester) async {
      await _pump(tester, framesDiagramSurface());
      expect(_position(tester), '1 / 5');
      expect(_note(tester), _diagramNotes[0]);
      expect(_nodeOpacity(tester, 'phone'), 1);
      for (final id in ['gateway', 'limits', 'model', 'refuse']) {
        expect(_nodeOpacity(tester, id), HermesFrameLimits.dimmed, reason: id);
      }
      expect(_enabled(tester, 'surface-frames-previous'), isFalse);
      expect(_enabled(tester, 'surface-frames-next'), isTrue);
    });

    testWidgets('next shows the second frame and sends no message', (
      tester,
    ) async {
      final probe = await _pump(tester, framesDiagramSurface());
      await tester.tap(find.byKey(const Key('surface-frames-next')));
      await tester.pumpAndSettle();
      expect(_position(tester), '2 / 5');
      expect(_note(tester), _diagramNotes[1]);
      expect(_nodeOpacity(tester, 'gateway'), 1);
      expect(_nodeOpacity(tester, 'limits'), 1);
      expect(_nodeOpacity(tester, 'phone'), HermesFrameLimits.dimmed);
      expect(probe.actions, isEmpty);

      await tester.tap(find.byKey(const Key('surface-frames-previous')));
      await tester.pumpAndSettle();
      expect(_position(tester), '1 / 5');
      expect(probe.actions, isEmpty);
    });

    testWidgets('never moves on by itself', (tester) async {
      await _pump(tester, framesDiagramSurface());
      await tester.pump(const Duration(minutes: 1));
      expect(_position(tester), '1 / 5');
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('stops at the last frame', (tester) async {
      await _pump(tester, framesDiagramSurface());
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const Key('surface-frames-next')));
        await tester.pumpAndSettle();
      }
      expect(_position(tester), '5 / 5');
      expect(_note(tester), _diagramNotes[4]);
      expect(_enabled(tester, 'surface-frames-next'), isFalse);
      expect(_nodeOpacity(tester, 'model'), 1);
      expect(_nodeOpacity(tester, 'phone'), 1);
    });

    testWidgets('a step keeps the card the same height', (tester) async {
      await _pump(tester, framesDiagramSurface());
      final card = find.byKey(const Key('surface-frames-note'));
      final height = tester.getSize(card).height;
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const Key('surface-frames-next')));
        await tester.pumpAndSettle();
        expect(tester.getSize(card).height, height);
      }
    });

    testWidgets('the highlight changes on a spring', (tester) async {
      await _pump(tester, framesDiagramSurface());
      expect(find.byKey(const Key('surface-frames-list')), findsNothing);
      await tester.tap(find.byKey(const Key('surface-frames-next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      final gateway = _nodeOpacity(tester, 'gateway');
      expect(gateway, greaterThan(HermesFrameLimits.dimmed));
      expect(gateway, lessThan(1));
      await tester.pumpAndSettle();
      expect(_nodeOpacity(tester, 'gateway'), 1);
    });

    testWidgets('reduced motion: highlights change at once and the notes are '
        'listed in order', (tester) async {
      await _pump(tester, framesDiagramSurface(), reduced: true);
      final list = find.byKey(const Key('surface-frames-list'));
      expect(list, findsOneWidget);
      final tops = [
        for (final (i, note) in _diagramNotes.indexed)
          tester
              .getTopLeft(
                find.descendant(
                  of: list,
                  matching: find.text('${i + 1}. $note'),
                ),
              )
              .dy,
      ];
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i], greaterThan(tops[i - 1]));
      }

      await tester.tap(find.byKey(const Key('surface-frames-next')));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      expect(_nodeOpacity(tester, 'gateway'), 1);
      expect(_nodeOpacity(tester, 'phone'), HermesFrameLimits.dimmed);
      expect(_position(tester), '2 / 5');
    });

    testWidgets('with a screen reader the notes are listed and a step is '
        'announced', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, framesDiagramSurface(), screenReader: true);
      expect(find.byKey(const Key('surface-frames-list')), findsOneWidget);
      await tester.tap(find.byKey(const Key('surface-frames-next')));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(
          find
              .ancestor(
                of: find.byKey(const Key('surface-frames-position')),
                matching: find.byType(Semantics),
              )
              .first,
        ),
        matchesSemantics(
          label: 'Step 2 of 5: ${_diagramNotes[1]}',
          isLiveRegion: true,
        ),
      );
      expect(find.byTooltip('Next step'), findsOneWidget);
      expect(find.byTooltip('Previous step'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the arrow keys step with focus on the stepper', (
      tester,
    ) async {
      final probe = await _pump(tester, framesDiagramSurface());
      Focus.of(
        tester.element(
          find.descendant(
            of: find.byKey(const Key('surface-frames-next')),
            matching: find.byType(Icon),
          ),
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(_position(tester), '2 / 5');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(_position(tester), '3 / 5');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(_position(tester), '2 / 5');
      // Enter on the focused next button steps too.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_position(tester), '3 / 5');
      expect(probe.actions, isEmpty);
    });

    testWidgets('a diagram without frames has no stepper', (tester) async {
      await _pump(tester, diagramSurface());
      expect(find.byKey(const Key('surface-frames-position')), findsNothing);
      expect(_nodeOpacity(tester, 'build'), 1);
    });
  });

  group('Sequence frames', () {
    testWidgets('steps through actors and messages, dimming the rest', (
      tester,
    ) async {
      final probe = await _pump(tester, handshakeSequenceSurface());
      expect(_position(tester), '1 / 3');
      expect(_note(tester), 'The turn starts on the phone.');
      // Frame 1: the phone and the prompt.
      expect(_messageOpacity(tester, 0), 1);
      expect(_messageOpacity(tester, 1), HermesFrameLimits.dimmed);

      await tester.tap(find.byKey(const Key('surface-frames-next')));
      await tester.pumpAndSettle();
      expect(_position(tester), '2 / 3');
      // Frame 2: the limits check.
      expect(_messageOpacity(tester, 1), 1);
      expect(_messageOpacity(tester, 0), HermesFrameLimits.dimmed);
      // A message without an id is never highlighted.
      expect(_messageOpacity(tester, 5), HermesFrameLimits.dimmed);

      await tester.tap(find.byKey(const Key('surface-frames-next')));
      await tester.pumpAndSettle();
      expect(_messageOpacity(tester, 3), 1);
      expect(_messageOpacity(tester, 4), 1);
      expect(_enabled(tester, 'surface-frames-next'), isFalse);
      expect(probe.actions, isEmpty);
    });

    testWidgets('reduced motion: no animation, notes listed', (tester) async {
      await _pump(tester, handshakeSequenceSurface(), reduced: true);
      expect(find.byKey(const Key('surface-frames-list')), findsOneWidget);
      await tester.tap(find.byKey(const Key('surface-frames-next')));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      expect(_messageOpacity(tester, 1), 1);
    });
  });

  group('frame checks', () {
    Map<String, Object?> diagram(List<Object?> frames) => {
      'component': 'Diagram',
      'nodes': [
        {'id': 'a', 'label': 'A'},
        {'id': 'b', 'label': 'B'},
      ],
      'edges': [
        {'from': 'a', 'to': 'b'},
      ],
      'groups': [
        {
          'id': 'g',
          'label': 'G',
          'members': ['a'],
        },
      ],
      'summary': 'A to B.',
      'frames': frames,
    };

    test('a Diagram frame names its nodes', () {
      expect(
        hermesComponentProblem(
          diagram([
            {
              'highlight': ['a', 'b'],
              'note': 'Both.',
            },
          ]),
        ),
        isNull,
      );
      expect(
        hermesComponentProblem(
          diagram([
            {
              'highlight': ['c'],
              'note': 'Missing.',
            },
          ]),
        ),
        'dangling_reference',
      );
      // A group is not a node.
      expect(
        hermesComponentProblem(
          diagram([
            {
              'highlight': ['g'],
              'note': 'A group.',
            },
          ]),
        ),
        'dangling_reference',
      );
    });

    test('a Diagram has at most twelve frames', () {
      final frame = {
        'highlight': ['a'],
        'note': 'A.',
      };
      expect(hermesComponentProblem(diagram(List.filled(12, frame))), isNull);
      expect(hermesComponentProblem(diagram(List.filled(13, frame))), 'limit');
    });

    test('frames drop unknown ids and frames without a note', () {
      final frames = hermesFrames(
        [
          {
            'highlight': ['a', 'zz'],
            'note': ' A. ',
          },
          {
            'highlight': ['b'],
            'note': '',
          },
          for (var i = 0; i < 20; i++)
            {
              'highlight': ['b'],
              'note': 'B.',
            },
        ],
        {'a', 'b'},
      );
      // The first twelve are read; the one without a note is left out.
      expect(frames, hasLength(HermesFrameLimits.frames - 1));
      expect(frames.first.highlight, {'a'});
      expect(frames.first.note, 'A.');
    });

    test('without frames nothing is dimmed', () {
      expect(HermesFrameFocus.none.active, isFalse);
      expect(HermesFrameFocus.none.opacity('a'), 1);
      expect(HermesFrameFocus.none.highlight('a'), 0);
      final focus = HermesFrameFocus.at(const HermesFrame({'a'}, 'A.'));
      expect(focus.opacity('a'), 1);
      expect(focus.opacity('b'), HermesFrameLimits.dimmed);
      expect(focus.opacity(null), HermesFrameLimits.dimmed);
    });
  });
}
