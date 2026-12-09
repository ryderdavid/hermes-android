// The gateway's canonical UI surface fixtures, copied byte for byte from
// tests/fixtures/ui_surfaces/ in the hermes-agent fork. Each is run through
// the client code that reads that part of the wire contract.
import 'dart:convert';
import 'dart:io';

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog_v1.g.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_functions.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';

import 'support/a2ui_harness.dart';
import 'support/either_material.dart';

const _root = 'test/fixtures/ui_surfaces/gateway';

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('$_root/$name').readAsStringSync()) as Map<String, dynamic>;

Map<String, dynamic> _map(Object? value) =>
    Map<String, dynamic>.from(value! as Map);

JsonRpcError _error(String method, Map<String, dynamic> fixture) =>
    JsonRpcError.fromGateway(
      method,
      _map(_map(fixture['response'])['error']),
      fallbackMessage: 'refused',
    );

/// The data model an envelope's messages build, by the real processor.
Object? _dataModel(SurfaceEnvelope surface) {
  final processor = MessageProcessor<ComponentImplementation>(
    catalogs: hermesCatalogs,
    defaultVersion: A2uiProtocolVersion.v1_0,
  );
  addTearDown(processor.dispose);
  expect(processor.processMessagesWithErrors(surface.a2uiMessages), isEmpty);
  return processor.model.getSurface(surface.surfaceId)!.dataModel.get('/');
}

void main() {
  group('the copy', () {
    final manifest = _read('manifest.json');
    final files = _map(manifest['files']);

    test('is byte for byte what the manifest hashes', () {
      final onDisk = Directory(_root)
          .listSync(recursive: true)
          .whereType<File>()
          .map((file) => file.path.substring(_root.length + 1))
          // The canvas page's own fixture folder carries a README the
          // gateway's manifest does not list.
          .where(
            (name) =>
                name != 'manifest.json' && name != 'canvas_page/README.md',
          )
          .toSet();
      expect(onDisk, files.keys.toSet());
      for (final entry in files.entries) {
        expect(
          sha256
              .convert(File('$_root/${entry.key}').readAsBytesSync())
              .toString(),
          entry.value,
          reason: '${entry.key} differs from the gateway\'s fixture',
        );
      }
    });

    test('names the contract this client reads', () {
      expect(manifest['schema'], SurfaceClientCapabilities.schema);
      expect(manifest['a2ui_version'], '1.0');
      expect(manifest['catalog_id'], hermesCatalogId);
    });

    test('carries the catalog document the app was generated from', () {
      expect(files['catalog/hermes_v1.json'], hermesCatalogV1Sha256);
    });
  });

  test('capabilities: the app sends what the fixture shows', () {
    final fixture = _read('capabilities/client_capabilities.json');
    final params = _map(_map(fixture['request'])['params']);
    // The fixture shows a client that draws A2UI only. The app also
    // advertises the canvas renderer, as section 1 of the contract shows.
    final advertised = SurfaceClientCapabilities.advertisement();
    final renderers = Map<String, dynamic>.from(advertised['renderers'] as Map);
    expect(renderers.remove('canvas'), {
      'versions': ['1'],
    });
    // And the mock renderer with its packs (contract part "Mock", M1).
    expect((renderers.remove('mock') as Map)['versions'], ['1']);
    // And Vega-Lite views by the Vega-Lite major, with no catalogs, as the
    // vega_lite_render/valid_view fixture's viewer advertises them.
    final vegaViewer = _map(
      _read('vega_lite_render/valid_view.json')['viewer_surfaces'],
    );
    expect(
      renderers.remove('vega_lite'),
      _map(vegaViewer['renderers'])['vega_lite'],
    );
    // It also lists the streamed parts it takes (surface-streaming 3.4), as
    // section 1 of the contract shows; the fixture predates the key.
    final surfaces = {...advertised, 'renderers': renderers};
    expect(surfaces.remove('capabilities'), ['ui.surface.stream']);
    expect(params, {'server_requests': true, 'surfaces': surfaces});
    expect(fixture['session_info_capabilities_subset'], [
      SurfaceCapabilityKey.surfaces,
      SurfaceCapabilityKey.a2ui,
      SurfaceCapabilityKey.ask,
    ]);
  });

  group('events', () {
    for (final name in [
      'in_order',
      'duplicate',
      'gap',
      'out_of_order',
      'removed',
    ]) {
      test(name, () async {
        final fixture = _read('events/$name.json');
        final surfaceId = fixture['surface_id'] as String;
        final expected = _map(fixture['expect']);
        var reads = 0;
        final store = SurfaceStore(
          fetch: (id) async {
            reads++;
            return SurfaceEnvelope.parse(
              _map(fixture['get_result'])['surface'],
            )!;
          },
        );
        addTearDown(store.dispose);

        final applied = <bool>[];
        for (final frame in fixture['events'] as List) {
          final params = _map(_map(frame)['params']);
          // Events reach the store as the socket parses them.
          final event = WsClient.parseGatewayEvent(params)!;
          expect(event.sessionId, fixture['session_id']);
          final before = store.envelope(surfaceId);
          expect(store.applyEvent(event.type, event.data), isTrue);
          applied.add(!identical(store.envelope(surfaceId), before));
          // Each event is read off the socket after the last one's read
          // answered.
          await Future<void>.delayed(Duration.zero);
        }

        expect(applied, expected['applied']);
        if (expected['repair_reads'] case final int exact) {
          expect(reads, exact);
        }
        if (expected['repair_reads_at_most'] case final int most) {
          expect(reads, lessThanOrEqualTo(most));
        }
        if (expected['repair_reads_at_least'] case final int least) {
          expect(reads, greaterThanOrEqualTo(least));
        }
        final surface = store.envelope(surfaceId)!;
        expect(surface.revision, expected['revision']);
        expect(surface.status.wire, expected['status']);
        expect(store.entry(surfaceId)!.fallbackText, isNotEmpty);
        if (expected['data_model'] case final Map<String, dynamic> model) {
          final data = _map(_dataModel(surface));
          for (final entry in model.entries) {
            expect(data[entry.key], entry.value, reason: entry.key);
          }
        }
      });
    }
  });

  group('reads', () {
    test('get returns a full envelope', () {
      final result = _map(
        _map(_read('reads/get_persisted.json')['response'])['result'],
      );
      final surface = SurfaceEnvelope.parse(result['surface'])!;
      expect(surface.hasPayload, isTrue);
      expect(surface.a2uiMessages, isNotEmpty);
      expect(surface.renderer, SurfaceRendererId.a2ui);
      expect(hermesCatalogIds, contains(surface.catalogId));
    });

    test('get for an unknown surface is the unknown_surface refusal', () {
      final error = _error(SurfaceRpc.get, _read('reads/get_unknown.json'));
      expect(
        SurfaceRefusal.fromErrorData(error.data).reason,
        SurfaceRefusalReason.unknownSurface,
      );
      // A JSON-RPC error with a code: the gateway answered.
      expect(error.code, isNotNull);
    });

    test('list returns envelopes without payload and open asks', () {
      final raw = _map(_map(_read('reads/list.json')['response'])['result']);
      final result = SurfaceListResult.parse(raw);
      expect(result.surfaces, hasLength((raw['surfaces'] as List).length));
      expect(result.surfaces, isNotEmpty);
      expect(result.surfaces.every((surface) => !surface.hasPayload), isTrue);
      expect(result.openAsks, raw['open_asks']);
    });
  });

  group('actions', () {
    test('the request has the shape the app sends', () {
      final params = _map(
        _map(_read('actions/follow_up_ok.json')['request'])['params'],
      );
      expect(
        SurfaceActionWire.params(
          sessionId: params['session_id'] as String,
          surfaceId: params['surface_id'] as String,
          revision: params['revision'] as int,
          action: params['action'] as String,
          requestId: params['request_id'] as String,
          context: _map(params['context']),
        ),
        params,
      );
    });

    test('an accepted follow-up reads its kind and revision', () {
      final fixture = _read('actions/follow_up_ok.json');
      final raw = _map(_map(fixture['response'])['result']);
      final result = SurfaceActionResult.parse(raw);
      expect(result.isFollowUp, isTrue);
      expect(result.revision, raw['revision']);
    });

    const refusals = {
      'unknown_surface': SurfaceRefusalReason.unknownSurface,
      'stale_revision': SurfaceRefusalReason.staleRevision,
      'unknown_action': SurfaceRefusalReason.unknownAction,
      'too_large': SurfaceRefusalReason.tooLarge,
      'not_actionable': SurfaceRefusalReason.notActionable,
      'busy': SurfaceRefusalReason.busy,
    };
    for (final entry in refusals.entries) {
      test('refusal ${entry.key}', () {
        final error = _error(
          SurfaceRpc.action,
          _read('actions/refusal_${entry.key}.json'),
        );
        final data = error.data;
        final refusal = SurfaceRefusal.fromErrorData(data);
        expect(refusal.reason, entry.value);
        expect(error.code, isNotNull);
        switch (entry.value) {
          case SurfaceRefusalReason.staleRevision:
            expect(refusal.currentRevision, data['revision']);
            expect(refusal.currentRevision, isNotNull);
          case SurfaceRefusalReason.tooLarge:
            expect(refusal.limit, SurfaceActionWire.maxContextBytes);
          case SurfaceRefusalReason.notActionable:
            expect(refusal.status!.wire, data['status']);
          default:
        }
      });
    }
  });

  test('history: the row is lifted into the transcript as a surface', () {
    final row = _map(_read('history/ui_surface_row.json')['row']);
    final annotation = SurfaceRowAnnotation.ofRow(row)!;
    final metadata = _map(row['display_metadata']);
    expect(annotation.surfaceId, metadata['surface_id']);
    expect(annotation.name, metadata['name']);
    expect(annotation.renderer, metadata['renderer']);
    expect(annotation.revision, metadata['revision']);
    expect(annotation.title, metadata['title']);
    expect(annotation.status.wire, metadata['status']);
    expect(annotation.fallbackText, metadata['fallback_text']);

    final items = buildChatDisplayItems(
      messages: [
        {'id': 1, 'role': 'user', 'content': 'compare'},
        row,
        {'id': 2, 'role': 'assistant', 'content': 'done'},
      ],
      surfaces: true,
    );
    final surface = items.whereType<ChatSurfaceItem>().single;
    expect(surface.surfaceId, metadata['surface_id']);
    expect(items.indexOf(surface), 1);
  });

  group('arithmetic', () {
    test('every case gives the gateway\'s result', () {
      final cases = _read('functions/arithmetic_cases.json')['cases'] as List;
      expect(cases, isNotEmpty);
      for (final item in cases) {
        final entry = _map(item);
        final call = entry['call'] as String;
        final result = hermesArithmetic[call]!(_map(entry['args']));
        expect(
          result,
          closeTo(entry['result'] as num, 1e-9),
          reason: '$call(${entry['args']})',
        );
      }
    });

    test('the calculator fixture evaluates as it says', () {
      final fixture = _read('render/valid_calculator.json');
      for (final item in fixture['local_evaluation'] as List) {
        final data = _map(_map(item)['data_model']);
        final a = data['a'];
        final b = data['b'];
        final actual = <String, num>{
          'add': hermesAdd(a, b),
          'subtract': hermesSubtract(a, b),
          'multiply': hermesMultiply(a, b),
          'round(divide, 2)': hermesRound(hermesDivide(a, b), 2),
          'max': hermesMax(a, b),
          'round(percent, 1)': hermesRound(hermesPercent(a, b), 1),
          'min(percent, 100)': hermesMin(hermesPercent(a, b), 100),
        };
        final values = _map(_map(item)['values']);
        expect(actual.keys.toSet(), values.keys.toSet());
        for (final entry in values.entries) {
          expect(
            actual[entry.key],
            closeTo(entry.value as num, 1e-9),
            reason: '${entry.key} for $data',
          );
        }
      }
    });
  });

  group('rendering', () {
    // Every accepted render in the fixture folder, whatever it holds: a
    // component the gateway can send is a component this build draws.
    final validCases = [
      for (final file in Directory(
        '$_root/render',
      ).listSync().whereType<File>())
        if (file.uri.pathSegments.last.startsWith('valid_'))
          file.uri.pathSegments.last.replaceAll('.json', ''),
    ]..sort();

    test('there is a valid render for every Hermes component', () {
      final drawn = <String>{};
      for (final name in validCases) {
        final surface = SurfaceEnvelope.parse(
          _read('render/$name.json')['envelope'],
        )!;
        for (final message in surface.a2uiMessages!) {
          for (final body in message.values.whereType<Map>()) {
            for (final component in (body['components'] as List? ?? [])) {
              drawn.add((component as Map)['component'] as String);
            }
          }
        }
      }
      expect(
        drawn,
        containsAll([
          'Metric',
          'StatusRow',
          'Progress',
          'Badge',
          'Table',
          'BarList',
          'Sparkline',
          'Chart',
          'Diagram',
          'Sequence',
          'OptionCompare',
          'DecisionCard',
          'CodeBlock',
          'FileRef',
          'Toggle',
        ]),
      );
    });

    /// The component types a fixture's envelope uses.
    Set<String> types(SurfaceEnvelope surface) => {
      for (final message in surface.a2uiMessages!)
        for (final body in message.values.whereType<Map>())
          for (final component in (body['components'] as List? ?? []))
            (component as Map)['component'] as String,
    };

    for (final name in validCases) {
      testWidgets('$name is drawn', (tester) async {
        final fixture = _read('render/$name.json');
        final surface = SurfaceEnvelope.parse(fixture['envelope'])!;
        expect(surface.surfaceId, fixture['surface_id']);
        expect(surface.actions, _map(fixture['expect'])['actions']);

        final probe = await pumpA2ui(tester, surface);
        await tester.pump(const Duration(milliseconds: 100));

        if (types(surface).any(hermesPendingComponents.contains)) {
          // A component a later bead draws: refused like any unknown
          // component, and the card shows its text instead of crashing.
          expect(probe.failures, ['unknown_component']);
          expect(
            find.byKey(const Key('surface-card-fallback')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          return;
        }
        expect(probe.failures, isEmpty);
        expect(find.byType(A2uiSurface), findsOneWidget);
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the calculator shows its sums and follows an edit', (
      tester,
    ) async {
      final surface = SurfaceEnvelope.parse(
        _read('render/valid_calculator.json')['envelope'],
      )!;
      await pumpA2ui(tester, surface);
      final texts = visibleTexts(tester);
      // 12 and 30.
      expect(texts, containsAll(['42', '-18', '360', '0.40', '30', '40.0']));

      await tester.enterText(anyTextField.first, '60');
      await tester.pump();
      expect(visibleTexts(tester), containsAll(['90', '30', '1,800', '2.00']));
    });

    // Every refused render that has a `client_case`: the same content as
    // an envelope, which a client must show as fallback.
    final clientCases = [
      for (final file in Directory(
        '$_root/render',
      ).listSync().whereType<File>())
        if (file.path.contains('/invalid_') &&
            (jsonDecode(file.readAsStringSync()) as Map).containsKey(
              'client_case',
            ))
          file.uri.pathSegments.last,
    ]..sort();

    test('there is a client case for each kind of bad envelope', () {
      expect(clientCases, [
        'invalid_dangling_reference.json',
        'invalid_malformed_a2ui.json',
        'invalid_missing_fallback.json',
        'invalid_over_limit.json',
        'invalid_oversized.json',
        'invalid_unknown_component.json',
        'invalid_wrong_enum.json',
      ]);
    });

    for (final name in clientCases) {
      testWidgets('$name as an envelope shows the fallback', (tester) async {
        final fixture = _read('render/$name');
        final clientCase = _map(fixture['client_case']);
        expect(clientCase['expect'], 'fallback');
        final surface = SurfaceEnvelope.parse(clientCase['envelope'])!;

        final probe = await pumpA2ui(
          tester,
          surface,
          maxPayloadBytes: fixture['viewer_max_payload_bytes'] as int?,
        );
        await tester.pump();

        expect(find.byType(A2uiSurface), findsNothing);
        expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
        expect(find.text(surface.title), findsOneWidget);
        expect(
          find.text("Showing text: this card couldn't be drawn."),
          findsOneWidget,
        );
        if (surface.fallbackText.isNotEmpty) {
          expect(find.text(surface.fallbackText), findsOneWidget);
        }
        // Nothing of the payload was mounted.
        expect(find.text('Monthly cost'), findsNothing);
        expect(probe.actions, isEmpty);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
