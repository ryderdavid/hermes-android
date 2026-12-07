import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import 'support/fake_surfaces.dart';
import 'support/l10n_test_utils.dart';

const _fallback = 'Three options; B is cheapest. (as of 14:02)';

Future<void> _pump(
  WidgetTester tester, {
  SurfaceEnvelope? envelope,
  SurfaceRenderer? renderer,
  SurfaceStatus? status,
  bool loading = false,
  SurfaceLoadFailure? failure,
  String fallbackText = _fallback,
  SurfaceActionCallback? onAction,
  String? notice,
  bool noticeIsError = false,
  String surfaceId = fakeSurfaceId,
}) {
  return tester.pumpWidget(
    testAppWithL10n(
      Scaffold(
        body: ListView(
          children: [
            const Text('before the surface'),
            SurfaceCard(
              surfaceId: surfaceId,
              title: 'Option comparison',
              fallbackText: fallbackText,
              status: status ?? envelope?.status ?? SurfaceStatus.ready,
              registry: SurfaceRendererRegistry([?renderer]),
              envelope: envelope,
              loading: loading,
              failure: failure,
              onAction: onAction,
              notice: notice,
              noticeIsError: noticeIsError,
            ),
            const Text('after the surface'),
          ],
        ),
      ),
    ),
  );
}

String _status(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(const Key('surface-card-status')),
        matching: find.byType(Text),
      ),
    )
    .data!;

void _expectFallback(WidgetTester tester, String note) {
  expect(find.text('Option comparison'), findsOneWidget);
  expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
  expect(find.text(_fallback), findsOneWidget);
  expect(_status(tester), note);
  expect(find.byKey(const Key('fake-surface-body')), findsNothing);
  // The rest of the chat is still there.
  expect(find.text('before the surface'), findsOneWidget);
  expect(find.text('after the surface'), findsOneWidget);
}

void main() {
  testWidgets('a supported surface is drawn with its title and status', (
    tester,
  ) async {
    await _pump(
      tester,
      envelope: fakeEnvelope(),
      renderer: FakeSurfaceRenderer(),
    );

    expect(find.text('Option comparison'), findsOneWidget);
    expect(find.byKey(const Key('fake-surface-body')), findsOneWidget);
    expect(find.text('drawn'), findsOneWidget);
    expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
    expect(find.text(_fallback), findsNothing);
    // Ready: no caption under the card.
    expect(find.byKey(const Key('surface-card-status')), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('a streaming surface shows that more is coming', (tester) async {
    await _pump(
      tester,
      envelope: fakeEnvelope(status: SurfaceStatus.streaming),
      renderer: FakeSurfaceRenderer(),
    );

    expect(find.byKey(const Key('fake-surface-body')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    // surface-streaming: said in the card's footer, not under it.
    expect(
      find.descendant(
        of: find.byKey(const Key('surface-card-frame')),
        matching: find.text('Drawing…'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('surface-card-status')), findsNothing);
  });

  testWidgets('an unsupported renderer shows the fallback card', (
    tester,
  ) async {
    await _pump(
      tester,
      envelope: fakeEnvelope(renderer: 'canvas'),
      renderer: FakeSurfaceRenderer(),
    );
    _expectFallback(tester, "Showing text: this app can't draw this card yet.");
  });

  testWidgets('an unsupported renderer version shows the fallback card', (
    tester,
  ) async {
    final renderer = FakeSurfaceRenderer();
    await _pump(
      tester,
      envelope: fakeEnvelope(rendererVersion: '2'),
      renderer: renderer,
    );
    _expectFallback(tester, "Showing text: this app can't draw this card yet.");
    expect(renderer.requests, isEmpty);
  });

  testWidgets('a payload the renderer refuses shows the fallback card', (
    tester,
  ) async {
    await _pump(
      tester,
      envelope: fakeEnvelope(),
      renderer: FakeSurfaceRenderer(mode: FakeRenderMode.reportFailure),
    );
    await tester.pump();
    _expectFallback(tester, "Showing text: this card couldn't be drawn.");
  });

  testWidgets('a renderer that throws shows the fallback card', (tester) async {
    await _pump(
      tester,
      envelope: fakeEnvelope(),
      renderer: FakeSurfaceRenderer(mode: FakeRenderMode.throwInBuild),
    );
    // Nothing escaped the card.
    expect(tester.takeException(), isNull);
    await tester.pump();
    _expectFallback(tester, "Showing text: this card couldn't be drawn.");
  });

  testWidgets('a component that throws while building ends in the fallback', (
    tester,
  ) async {
    final defaultBuilder = ErrorWidget.builder;
    await _pump(
      tester,
      envelope: fakeEnvelope(),
      renderer: FakeSurfaceRenderer(mode: FakeRenderMode.throwInChild),
    );
    // Flutter reports the build error; the card replaces the broken subtree.
    expect(tester.takeException(), isStateError);
    await tester.pump();
    _expectFallback(tester, "Showing text: this card couldn't be drawn.");
    expect(find.byType(ErrorWidget), findsNothing);

    // With no surface on screen the app's own error widget builder is back.
    await tester.pumpWidget(const SizedBox.shrink());
    expect(ErrorWidget.builder, same(defaultBuilder));
  });

  testWidgets('a failed revision is retried when a new revision arrives', (
    tester,
  ) async {
    final renderer = FakeSurfaceRenderer(mode: FakeRenderMode.reportFailure);
    await _pump(tester, envelope: fakeEnvelope(), renderer: renderer);
    await tester.pump();
    expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);

    renderer.mode = FakeRenderMode.draw;
    await _pump(
      tester,
      envelope: fakeEnvelope(revision: 2),
      renderer: renderer,
    );
    await tester.pump();
    expect(find.byKey(const Key('fake-surface-body')), findsOneWidget);
    expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
  });

  // hmy-b9hc.2.13: a failure belongs to its surface, not to the place in
  // the tree.
  testWidgets('another surface in the same place is drawn, not the first '
      'one\'s fallback', (tester) async {
    final renderer = FakeSurfaceRenderer(mode: FakeRenderMode.reportFailure);
    await _pump(tester, envelope: fakeEnvelope(), renderer: renderer);
    await tester.pump();
    expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);

    // The same revision number, a different surface.
    renderer.mode = FakeRenderMode.draw;
    await _pump(
      tester,
      surfaceId: 's_other',
      envelope: fakeEnvelope(surfaceId: 's_other'),
      renderer: renderer,
    );
    await tester.pump();
    expect(find.byKey(const Key('fake-surface-body')), findsOneWidget);
    expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
  });

  testWidgets('a removed surface keeps its title and text, marked removed', (
    tester,
  ) async {
    final renderer = FakeSurfaceRenderer();
    await _pump(
      tester,
      envelope: fakeEnvelope(status: SurfaceStatus.removed, revision: 4),
      renderer: renderer,
    );
    _expectFallback(tester, 'This card was removed.');
    expect(renderer.requests, isEmpty);
  });

  testWidgets('a surface in the error status with no payload shows its text '
      'and says so', (tester) async {
    await _pump(
      tester,
      envelope: fakeEnvelope(status: SurfaceStatus.error, payload: null),
      renderer: FakeSurfaceRenderer(),
    );
    _expectFallback(tester, "Hermes couldn't finish this card.");
  });

  testWidgets('a surface that ended in error while the app was not listening '
      'is drawn from its stored payload, closed', (tester) async {
    // No status event was seen, so no reason is known.
    await _pump(
      tester,
      envelope: fakeEnvelope(status: SurfaceStatus.error),
      renderer: FakeSurfaceRenderer(),
    );
    expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
    expect(find.text('drawn'), findsOneWidget);
    expect(find.text('This form was closed without an answer.'), findsOne);
    expect(find.text("Hermes couldn't finish this card."), findsNothing);
  });

  testWidgets('the reason is shown when the envelope carries one', (
    tester,
  ) async {
    final envelope = SurfaceEnvelope.parse({
      'schema': 1,
      'surface_id': fakeSurfaceId,
      'name': 'signup',
      'renderer': 'fake',
      'renderer_version': '1',
      'revision': 2,
      'title': 'Sign up',
      'fallback_text': 'A form.',
      'status': 'error',
      'reason': 'timeout',
      'actions': <String>[],
      'payload': {'body': 'drawn'},
    })!;
    expect(envelope.statusReason, 'timeout');
    await _pump(tester, envelope: envelope, renderer: FakeSurfaceRenderer());
    expect(
      find.text("This form was closed: it wasn't answered in time."),
      findsOne,
    );
  });

  testWidgets('while the payload is read the text stands in', (tester) async {
    await _pump(tester, renderer: FakeSurfaceRenderer(), loading: true);
    _expectFallback(tester, 'Loading card…');
  });

  testWidgets('a payload that could not be read leaves the text', (
    tester,
  ) async {
    await _pump(
      tester,
      renderer: FakeSurfaceRenderer(),
      failure: SurfaceLoadFailure.unavailable,
    );
    _expectFallback(tester, "Showing text: the card couldn't be loaded.");
  });

  testWidgets('markup in the fallback text is shown as text', (tester) async {
    const markup = '<script>alert(1)</script> **not bold** [x](javascript:1)';
    await _pump(
      tester,
      envelope: fakeEnvelope(renderer: 'canvas'),
      fallbackText: markup,
    );
    expect(find.text(markup), findsOneWidget);
  });

  testWidgets('an empty title falls back to a generic one', (tester) async {
    await tester.pumpWidget(
      testAppWithL10n(
        Scaffold(
          body: SurfaceCard(
            surfaceId: fakeSurfaceId,
            title: '  ',
            fallbackText: _fallback,
            status: SurfaceStatus.ready,
            registry: SurfaceRendererRegistry.empty,
            failure: SurfaceLoadFailure.unknownSurface,
          ),
        ),
      ),
    );
    expect(find.text('Card'), findsOneWidget);
  });

  testWidgets('actions reach the caller, and a closed surface offers none', (
    tester,
  ) async {
    final taken = <(String, Map<String, dynamic>)>[];
    final renderer = FakeSurfaceRenderer();
    await _pump(
      tester,
      envelope: fakeEnvelope(),
      renderer: renderer,
      onAction: (action, context) => taken.add((action, context)),
    );
    await tester.tap(find.text('Pick B'));
    expect(taken.single.$1, 'pick_option');
    expect(taken.single.$2, {'option': 'B'});

    await _pump(
      tester,
      envelope: fakeEnvelope(status: SurfaceStatus.answered, revision: 2),
      renderer: renderer,
      onAction: (action, context) => taken.add((action, context)),
    );
    expect(renderer.requests.last.onAction, isNull);
  });

  testWidgets('an inline notice is shown under the card', (tester) async {
    await _pump(
      tester,
      envelope: fakeEnvelope(),
      renderer: FakeSurfaceRenderer(),
      notice: "That didn't go through. Try again.",
      noticeIsError: true,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('surface-card-notice')),
        matching: find.text("That didn't go through. Try again."),
      ),
      findsOneWidget,
    );
  });

  test('the registry keys renderers by id and version', () {
    final renderer = FakeSurfaceRenderer();
    final registry = SurfaceRendererRegistry([renderer]);
    expect(registry.lookup('fake', '1'), same(renderer));
    expect(registry.lookup('fake', '2'), isNull);
    expect(registry.lookup('a2ui', '1'), isNull);
    expect(SurfaceRendererRegistry.empty.lookup('fake', '1'), isNull);
  });
}
