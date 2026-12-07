import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog_v1.g.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_components.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_functions.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

const _documentPath = 'lib/core/surfaces/a2ui/hermes_v1.json';

void main() {
  group('the catalog document', () {
    test('the checked-in copy has the hash the Dart copy was generated from', () {
      final bytes = File(_documentPath).readAsBytesSync();
      expect(
        sha256.convert(bytes).toString(),
        hermesCatalogV1Sha256,
        reason:
            'hermes_v1.json changed: run `dart run tools/gen_hermes_catalog.dart`',
      );
      expect(jsonDecode(hermesCatalogV1Json), jsonDecode(utf8.decode(bytes)));
    });

    test('it names the Hermes catalog id and A2UI 1.0', () {
      final document = jsonDecode(hermesCatalogV1Json) as Map<String, dynamic>;
      expect(document['catalogId'], hermesCatalogId);
      expect(hermesCatalog.id, hermesCatalogId);
      expect(hermesCatalog.protocolVersion?.jsonValue, '1.0');
      expect(SurfaceClientCapabilities.a2uiVersions, ['1.0']);
    });
  });

  group('the Dart catalog', () {
    final document = jsonDecode(hermesCatalogV1Json) as Map<String, dynamic>;
    final components = (document['components'] as Map).keys.toSet();
    final functions = (document['functions'] as Map).keys.toSet();

    test('implements exactly the document\'s components', () {
      // Less the ones a later bead draws, which the document must have.
      expect(components.containsAll(hermesPendingComponents), isTrue);
      final drawn = components.difference(hermesPendingComponents);
      expect(hermesCatalog.components.keys.toSet(), drawn);
      // Version 1 has every component but the ones 1.1 added.
      expect(
        hermesCatalogV1.components.keys.toSet(),
        drawn.difference(hermesVersion11Components),
      );
      expect(hermesCatalogV1.components.containsKey('Sequence'), isFalse);
      // Every builder is for a component the document has.
      expect(hermesComponentBuilders.keys.toSet(), drawn);
    });

    test('catalog version 1 is the 1.1 document under the v1 id, with the '
        'honesty fields optional', () {
      expect(hermesCatalogV1.id, hermesCatalogV1Id);
      expect(hermesCatalogs.map((catalog) => catalog.id), hermesCatalogIds);
      for (final name in ['Chart', 'Metric', 'Sparkline']) {
        final v11 = hermesCatalog.components[name]!.schema.value;
        final v1 = hermesCatalogV1.components[name]!.schema.value;
        expect(
          v11['required'],
          containsAll(['provenance', 'unit', 'as_of']),
          reason: name,
        );
        expect(v1['required'], [
          for (final field in v11['required'] as List)
            if (!{'provenance', 'unit', 'as_of'}.contains(field)) field,
        ], reason: name);
        expect(v1['properties'], v11['properties'], reason: name);
      }
    });

    test('implements exactly the document\'s functions', () {
      expect(hermesCatalog.functions.keys.toSet(), functions);
      expect(functions.containsAll(hermesArithmetic.keys), isTrue);
    });

    test('has the basic catalog without Video and AudioPlayer', () {
      expect(components.contains('Video'), isFalse);
      expect(components.contains('AudioPlayer'), isFalse);
      for (final name in [
        'Card',
        'Text',
        'Column',
        'Row',
        'Button',
        'TextField',
      ]) {
        expect(components.contains(name), isTrue, reason: name);
      }
    });

    test('has the first Hermes slice', () {
      expect(
        components.containsAll(['Metric', 'StatusRow', 'Progress']),
        isTrue,
      );
      expect(
        functions.containsAll([
          'add',
          'subtract',
          'multiply',
          'divide',
          'round',
          'min',
          'max',
          'percent',
        ]),
        isTrue,
      );
    });

    test(
      'keeps each Hermes component\'s properties as the document has them',
      () {
        Set<String> properties(String name) =>
            ((document['components'] as Map)[name]['properties'] as Map).keys
                .cast<String>()
                .toSet();
        expect(properties('Metric'), {
          'component',
          'label',
          'value',
          'delta',
          'trend',
          'caption',
          'provenance',
          'unit',
          'as_of',
          'weight',
        });
        expect(properties('StatusRow'), {
          'component',
          'label',
          'status',
          'detail',
          'weight',
        });
        expect(properties('Progress'), {
          'component',
          'value',
          'max',
          'label',
          'weight',
        });
        for (final name in ['Metric', 'StatusRow', 'Progress']) {
          final parsed = hermesCatalog.components[name]!.schema.value;
          final source = (document['components'] as Map)[name] as Map;
          expect(
            (parsed['properties'] as Map).keys.toSet(),
            properties(name),
            reason: name,
          );
          expect(parsed['required'], source['required'], reason: name);
        }
      },
    );

    test('openUrl needs a user activation', () {
      expect(
        hermesCatalog.functions['openUrl']!.requiresUserActivation,
        isTrue,
      );
    });
  });
}
