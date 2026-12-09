// The artboard in the Studio chrome (design MS8b, hmy-b9hc.4.11): the
// toggle, its default by window width, the owner's choice holding, and
// comments carrying the frame they were made on.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_comments.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';

import 'studio_harness.dart';

const _wide = Size(900, 800);
const _phone = Size(412, 892);

void main() {
  testWidgets('below 840dp the Studio opens in single view', (tester) async {
    final semantics = tester.ensureSemantics();
    final h = StudioHarness();
    await h.pump(tester, size: _phone);
    await h.ready(tester);
    expect(h.page.of('artboard').last['on'], isFalse);
    expect(find.byKey(const Key('mock-state-group')), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const Key('mock-artboard-toggle'))),
      matchesSemantics(
        label: 'Artboard',
        isButton: true,
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('at 840dp and wider it opens as an artboard of every state '
      'and target, compact', (tester) async {
    final semantics = tester.ensureSemantics();
    final h = StudioHarness();
    await h.pump(tester, size: _wide);
    await h.ready(tester);
    final message = h.page.of('artboard').last;
    expect(message['on'], isTrue);
    expect(message['packs'], ['android-m3e']);
    expect(message['states'], ['populated', 'loading', 'empty', 'error']);
    expect(message['labels'], {
      'states': {
        'populated': 'Populated',
        'loading': 'Loading',
        'empty': 'Empty',
        'error': 'Error',
      },
      'packs': {'android-m3e': 'Android'},
    });
    final views = [
      for (final m in h.page.of('render')) m['view'],
      ...h.page.of('view'),
    ];
    expect(views.last['width_class'], 'compact');
    // Every state is on the board: no state switcher.
    expect(find.byKey(const Key('mock-state-group')), findsNothing);
    expect(
      tester.getSemantics(find.byKey(const Key('mock-artboard-toggle'))),
      matchesSemantics(
        label: 'Artboard',
        isButton: true,
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('the toggle switches, and the owner\'s choice survives fold '
      'and unfold', (tester) async {
    final h = StudioHarness();
    await h.pump(tester, size: _wide);
    await h.ready(tester);
    await tester.tap(find.byKey(const Key('mock-artboard-toggle')));
    await tester.pump();
    expect(h.page.of('artboard').last['on'], isFalse);
    expect(find.byKey(const Key('mock-state-group')), findsOneWidget);

    tester.view.physicalSize = _phone;
    await tester.pump();
    tester.view.physicalSize = _wide;
    await tester.pump();
    expect(h.page.of('artboard').last['on'], isFalse);

    await tester.tap(find.byKey(const Key('mock-artboard-toggle')));
    await tester.pump();
    expect(h.page.of('artboard').last['on'], isTrue);
  });

  testWidgets('a comment on an artboard frame carries that frame', (
    tester,
  ) async {
    final h = StudioHarness(prefs: {'mock_studio.send_now': true});
    await h.pump(tester, size: _wide);
    await h.ready(tester);
    await h.commentMode(tester);
    await h.pick(
      tester,
      'row_2',
      frame: {'state': 'error', 'pack': 'android-m3e'},
    );
    // The outline goes on the part in that frame.
    expect(
      h.page.of('select').last,
      containsPair('frame', {'state': 'error', 'pack': 'android-m3e'}),
    );
    await h.write(tester, 'the retry is too small');
    expect(h.sends.single.$1, '1. the retry is too small');
    expect((h.sends.single.$2!['comments'] as List).single, {
      'n': 1,
      'element_id': 'row_2',
      'label': 'Label of row_2',
      'frame': {'state': 'error', 'pack': 'android-m3e'},
    });
    expect(h.lastPins().single['frame'], {
      'state': 'error',
      'pack': 'android-m3e',
    });
  });

  testWidgets('a pick naming an unknown frame is dropped', (tester) async {
    final h = StudioHarness();
    await h.pump(tester, size: _wide);
    await h.ready(tester);
    await h.commentMode(tester);
    await h.pick(tester, 'row_2', frame: {'state': 'error', 'pack': 'win-11'});
    expect(find.byKey(const Key('mock-comment-box')), findsNothing);
  });

  test('a draft keeps its frame across a restart', () {
    const comment = MockComment(
      id: 'a',
      mid: 'row_2',
      label: 'Rotate the key',
      text: 'smaller',
      frame: MockFrame(MockState.empty, 'ios-26'),
    );
    final back = MockComment.fromJson(comment.toJson())!;
    expect(back.frame, const MockFrame(MockState.empty, 'ios-26'));
    expect(
      MockComment.fromJson({'id': 'b', 'mid': 'm', 'text': 't'})!.frame,
      isNull,
    );
  });

  test('frames are left out for a gateway without them', () {
    expect(
      mockContextWithoutFrames({
        'surface_id': 's_1',
        'revision': 2,
        'comments': [
          {
            'n': 1,
            'element_id': 'row_2',
            'label': 'x',
            'frame': {'state': 'error', 'pack': 'ios-26'},
          },
        ],
      }),
      {
        'surface_id': 's_1',
        'revision': 2,
        'comments': [
          {'n': 1, 'element_id': 'row_2', 'label': 'x'},
        ],
      },
    );
    expect(mockContextWithoutFrames(null), isNull);
  });
}
