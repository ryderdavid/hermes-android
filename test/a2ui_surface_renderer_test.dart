import 'package:a2ui_core/a2ui_core.dart' show ComponentNode;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/a2ui_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderers.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/surface_fixtures.dart';

const _fallback = 'Three options; B is cheapest. (as of 14:02)';

void _expectFallback(WidgetTester tester) {
  expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
  expect(find.text(_fallback), findsOneWidget);
  expect(find.text("Showing text: this card couldn't be drawn."), findsOne);
  expect(find.byType(A2uiSurface), findsNothing);
  expect(find.text('before the surface'), findsOneWidget);
  expect(find.text('after the surface'), findsOneWidget);
}

List<Map<String, dynamic>> _simple({String text = 'Hello from Hermes'}) =>
    a2uiMessages([
      a2uiCard('root', 'col'),
      a2uiColumn('col', ['title', 'body']),
      a2uiText('title', '### Option comparison'),
      a2uiText('body', text),
    ]);

void main() {
  test('the default registry draws a2ui 1.0 and canvas 1', () {
    final registry = defaultSurfaceRenderers();
    expect(registry.lookup('a2ui', '1.0'), isA<A2uiSurfaceRenderer>());
    expect(registry.lookup('a2ui', '0.9'), isNull);
    expect(registry.lookup('canvas', '1'), isNotNull);
    expect(registry.lookup('canvas', '2'), isNull);
    // What is registered is what the app advertises.
    final advertised =
        SurfaceClientCapabilities.advertisement()['renderers'] as Map;
    expect(advertised.keys, ['a2ui', 'canvas', 'mock', 'vega_lite']);
    expect(registry.lookup('mock', '1'), isNotNull);
    expect(registry.lookup('vega_lite', '5'), isNotNull);
    // Catalog 1.1 first, then version 1 (openspec `hermes-catalog-v1-1`).
    expect((advertised['a2ui'] as Map)['catalogs'], [
      for (final catalog in A2uiSurfaceRenderer().catalogs) catalog.id,
    ]);
    expect((advertised['a2ui'] as Map)['catalogs'], [
      hermesCatalogId,
      hermesCatalogV1Id,
    ]);
  });

  testWidgets('a valid payload is drawn', (tester) async {
    final envelope = SurfaceEnvelope.parse(
      surfaceFixture('envelope_valid.json'),
    )!;
    final probe = await pumpA2ui(tester, envelope);

    expect(probe.failures, isEmpty);
    expect(find.byType(A2uiSurface), findsOneWidget);
    expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
    // The heading marker is gone, and the bound text came from the data.
    expect(visibleTexts(tester), contains('Option comparison'));
    expect(find.text('Three options; B is cheapest.'), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a payload with a component the app lacks shows the fallback', (
    tester,
  ) async {
    final probe = await pumpA2ui(
      tester,
      a2uiEnvelope(
        a2uiMessages([
          a2uiCard('root', 'col'),
          a2uiColumn('col', ['title', 'map']),
          a2uiText('title', 'Run route'),
          {'id': 'map', 'component': 'MapView', 'route': 'r1'},
        ]),
      ),
    );

    expect(probe.failures, ['unknown_component']);
    _expectFallback(tester);
    // Nothing of the payload was mounted, not even the parts that are fine.
    expect(find.text('Run route'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Video and AudioPlayer are not in the catalog', (tester) async {
    for (final type in ['Video', 'AudioPlayer']) {
      final probe = await pumpA2ui(
        tester,
        a2uiEnvelope(
          a2uiMessages([
            {'id': 'root', 'component': type, 'url': 'https://example.com/x'},
          ]),
        ),
      );
      expect(probe.failures, ['unknown_component'], reason: type);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('a payload the validator refuses shows the fallback', (
    tester,
  ) async {
    final probe = await pumpA2ui(
      tester,
      a2uiEnvelope(
        a2uiMessages([
          a2uiCard('root', 'title'),
          // `text` is required.
          {'id': 'title', 'component': 'Text'},
        ]),
      ),
    );

    expect(probe.failures.single, startsWith('invalid_payload:'));
    _expectFallback(tester);
  });

  testWidgets('a component that throws while building shows the fallback', (
    tester,
  ) async {
    // The payload below names catalog version 1.
    final throwing = hermesCatalogV1.copyWith(
      components: [
        for (final component in hermesCatalogV1.components.values)
          if (component.name == 'Text')
            ComponentImplementation(
              name: component.name,
              schema: component.schema,
              allowedParents: component.allowedParents,
              allowedChildren: component.allowedChildren,
              builder:
                  (
                    BuildContext context,
                    ComponentNode<ComponentImplementation> node,
                    ComponentProps props,
                    ChildWidgetBuilder buildChild,
                  ) => throw StateError('renderer bug'),
            )
          else
            component,
      ],
    );
    final probe = await pumpA2ui(
      tester,
      a2uiEnvelope(_simple()),
      registry: SurfaceRendererRegistry([
        A2uiSurfaceRenderer(catalog: throwing),
      ]),
    );
    // Flutter reports the build error; the card replaced the surface.
    expect(tester.takeException(), isNotNull);
    await tester.pump();

    expect(probe.failures, ['build_exception']);
    _expectFallback(tester);
  });

  group('an incomplete message list shows the fallback', () {
    final cases = <String, List<Object?>>{
      'empty': const [],
      'no createSurface': [
        {
          'version': '1.0',
          'updateComponents': {
            'surfaceId': a2uiSurfaceId,
            'components': [a2uiText('root', 'x')],
          },
        },
      ],
      'a truncated element': [..._simple(), 'truncat'],
      'a message without a version': [
        {
          'createSurface': {
            'surfaceId': a2uiSurfaceId,
            'catalogId': hermesCatalogId,
          },
        },
      ],
      'a message without a body': [
        {'version': '1.0', 'createSurface': null},
      ],
      'components that are not a list': [
        _simple().first,
        {
          'version': '1.0',
          'updateComponents': {
            'surfaceId': a2uiSurfaceId,
            'components': {'id': 'root'},
          },
        },
      ],
    };
    for (final entry in cases.entries) {
      testWidgets(entry.key, (tester) async {
        final probe = await pumpA2ui(
          tester,
          SurfaceEnvelope(
            surfaceId: a2uiSurfaceId,
            name: 'test',
            renderer: 'a2ui',
            rendererVersion: '1.0',
            catalogId: hermesCatalogId,
            revision: 1,
            title: 'Option comparison',
            fallbackText: _fallback,
            status: SurfaceStatus.ready,
            payload: {'messages': entry.value},
          ),
        );
        expect(probe.failures, hasLength(1));
        _expectFallback(tester);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a payload without messages', (tester) async {
      final probe = await pumpA2ui(
        tester,
        SurfaceEnvelope(
          surfaceId: a2uiSurfaceId,
          name: 'test',
          renderer: 'a2ui',
          rendererVersion: '1.0',
          revision: 1,
          title: 'Option comparison',
          fallbackText: _fallback,
          status: SurfaceStatus.ready,
          payload: const {},
        ),
      );
      expect(probe.failures, ['incomplete_messages']);
      _expectFallback(tester);
    });
  });

  testWidgets('messages for another surface id are refused', (tester) async {
    final probe = await pumpA2ui(
      tester,
      a2uiEnvelope(a2uiMessages([a2uiText('root', 'x')], surfaceId: 's_other')),
    );
    expect(probe.failures, ['foreign_surface_id']);
    _expectFallback(tester);
  });

  testWidgets('a catalog the app did not advertise is refused', (tester) async {
    const basic =
        'https://a2ui.org/specification/v1_0/catalogs/basic/catalog.json';
    final probe = await pumpA2ui(
      tester,
      a2uiEnvelope(
        a2uiMessages([a2uiText('root', 'x')], catalogId: basic),
        catalogId: basic,
      ),
    );
    expect(probe.failures, ['unsupported_catalog']);
    _expectFallback(tester);
  });

  testWidgets('a new revision replaces the surface', (tester) async {
    final probe = await pumpA2ui(tester, a2uiEnvelope(_simple()));
    expect(find.text('Hello from Hermes'), findsOneWidget);

    await pumpA2ui(
      tester,
      a2uiEnvelope(_simple(text: 'Second draft'), revision: 2),
      probe: probe,
    );
    expect(find.text('Hello from Hermes'), findsNothing);
    expect(find.text('Second draft'), findsOneWidget);
    expect(probe.failures, isEmpty);
  });

  testWidgets('a patch is applied on top, keeping what the owner typed', (
    tester,
  ) async {
    final first = a2uiCalculator();
    final probe = await pumpA2ui(tester, a2uiEnvelope(first));
    await tester.enterText(find.byType(TextField).first, '10');
    await tester.pump();
    expect(find.text('Sum: 13'), findsOneWidget);

    // The store appends a patch's messages to the same list.
    final patched = [
      ...first,
      {
        'version': '1.0',
        'updateDataModel': {
          'surfaceId': a2uiSurfaceId,
          'path': '/b',
          'value': 5,
        },
      },
    ];
    await pumpA2ui(tester, a2uiEnvelope(patched, revision: 2), probe: probe);

    expect(find.text('Sum: 15'), findsOneWidget);
    expect(probe.failures, isEmpty);
  });

  testWidgets('a bad patch on a drawn surface ends in the fallback', (
    tester,
  ) async {
    final first = _simple();
    final probe = await pumpA2ui(tester, a2uiEnvelope(first));
    final patched = [
      ...first,
      {
        'version': '1.0',
        'updateComponents': {
          'surfaceId': a2uiSurfaceId,
          'components': [
            {'id': 'body', 'component': 'Sparkle'},
          ],
        },
      },
    ];
    await pumpA2ui(tester, a2uiEnvelope(patched, revision: 2), probe: probe);
    await tester.pump();

    expect(probe.failures, ['unknown_component']);
    _expectFallback(tester);
  });

  testWidgets('a surface has no vertical scroll area of its own', (
    tester,
  ) async {
    await pumpA2ui(
      tester,
      a2uiEnvelope(
        a2uiMessages(
          [
            a2uiCard('root', 'list'),
            {
              'id': 'list',
              'component': 'List',
              'children': {'path': '/rows', 'componentId': 'row'},
            },
            a2uiText('row', a2uiPath('label')),
          ],
          data: {
            'rows': [
              for (var i = 0; i < 40; i++) {'label': 'Row $i'},
            ],
          },
        ),
      ),
    );

    // All forty rows are laid out; the transcript's list is the only
    // vertical scrollable.
    expect(find.text('Row 39', skipOffstage: false), findsOneWidget);
    final vertical = tester
        .widgetList<Scrollable>(find.byType(Scrollable))
        .where((scrollable) => scrollable.axis == Axis.vertical);
    expect(vertical, hasLength(1));
  });

  testWidgets('a horizontal list scrolls sideways inside the card', (
    tester,
  ) async {
    await pumpA2ui(
      tester,
      a2uiEnvelope(
        a2uiMessages([
          a2uiCard('root', 'list'),
          {
            'id': 'list',
            'component': 'List',
            'direction': 'horizontal',
            'children': ['a', 'b'],
          },
          a2uiText('a', 'One'),
          a2uiText('b', 'Two'),
        ]),
      ),
    );
    final horizontal = tester
        .widgetList<Scrollable>(find.byType(Scrollable))
        .where((scrollable) => scrollable.axis == Axis.horizontal);
    expect(horizontal, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('markup in a text component is shown as text', (tester) async {
    await pumpA2ui(
      tester,
      a2uiEnvelope(
        a2uiMessages([
          a2uiText('root', '<script>alert(1)</script><b>bold</b>'),
        ]),
      ),
    );
    expect(find.text('<script>alert(1)</script><b>bold</b>'), findsOneWidget);
  });

  testWidgets('an event action reaches the caller with its context', (
    tester,
  ) async {
    final probe = await pumpA2ui(
      tester,
      a2uiEnvelope(
        a2uiMessages(
          [
            a2uiColumn('root', ['pick']),
            a2uiButton('pick', 'label', {
              'event': {
                'name': 'pick_option',
                'context': {'option': a2uiPath('/choice'), 'source': 'card'},
              },
            }),
            a2uiText('label', 'Pick B'),
          ],
          data: {'choice': 'B'},
        ),
        actions: ['pick_option'],
      ),
    );

    await tester.tap(find.text('Pick B'));
    await tester.pump();

    expect(probe.actions.single.$1, 'pick_option');
    expect(probe.actions.single.$2, {'option': 'B', 'source': 'card'});
    expect(probe.failures, isEmpty);
  });
}
