// The chip that names the MCP server a card came from (openspec
// mcp-apps-host, task 1.3), driven by the gateway's own rung 1 fixtures.
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import 'support/a2ui_harness.dart';

const _root = 'test/fixtures/ui_surfaces/gateway/mcp';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('$_root/$name').readAsStringSync()) as Map<String, dynamic>;

/// The card the gateway draws for [name], or `null` for a rung 3 result.
SurfaceEnvelope? _drawn(String name) {
  final expect = _fixture(name)['expect'] as Map<String, dynamic>;
  return SurfaceEnvelope.parse(expect['surface']);
}

void main() {
  group('SurfaceSource.ofPayload', () {
    test('reads an mcp source', () {
      final source = SurfaceSource.ofPayload({
        'messages': <Object>[],
        'source': {
          'kind': 'mcp',
          'server': 'fastmail',
          'label': 'Fastmail',
          'tool': 'search_email',
          'via': 'mapper',
        },
      })!;
      expect(source.server, 'fastmail');
      expect(source.label, 'Fastmail');
      expect(source.tool, 'search_email');
      expect(source.via, 'mapper');
    });

    test('falls back to the server name without a label', () {
      final source = SurfaceSource.ofPayload({
        'source': {'kind': 'mcp', 'server': 'acme_tickets'},
      })!;
      expect(source.label, 'acme_tickets');
    });

    test('ignores a missing, unknown or nameless source', () {
      expect(SurfaceSource.ofPayload(null), isNull);
      expect(SurfaceSource.ofPayload({'messages': <Object>[]}), isNull);
      expect(
        SurfaceSource.ofPayload({
          'source': {'kind': 'web', 'server': 'x'},
        }),
        isNull,
      );
      expect(
        SurfaceSource.ofPayload({
          'source': {'kind': 'mcp', 'server': '  '},
        }),
        isNull,
      );
      expect(SurfaceSource.ofPayload({'source': 'fastmail'}), isNull);
    });
  });

  group('the chip under a rung 1 card', () {
    final rungOne = {
      'fastmail_read_email.json': 'From Fastmail',
      'fastmail_read_thread.json': 'From Fastmail',
      'fastmail_search_contacts.json': 'From Fastmail',
      'fastmail_search_email.json': 'From Fastmail',
      'fastmail_search_events.json': 'From Fastmail',
      'server_a2ui.json': 'From acme_tickets',
    };
    for (final entry in rungOne.entries) {
      testWidgets('${entry.key} names its server', (tester) async {
        final handle = tester.ensureSemantics();
        final probe = await pumpA2ui(tester, _drawn(entry.key)!);
        expect(probe.failures, isEmpty);
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        expect(find.byKey(SurfaceSourceChip.chipKey), findsOneWidget);
        expect(find.text(entry.value), findsOneWidget);
        expect(find.bySemanticsLabel(entry.value), findsOneWidget);
        handle.dispose();
      });
    }

    testWidgets('the chip sits below the card body', (tester) async {
      await pumpA2ui(tester, _drawn('fastmail_search_events.json')!);
      final chip = tester.getTopLeft(find.byKey(SurfaceSourceChip.chipKey));
      final title = tester.getTopLeft(
        find.byKey(const Key('surface-card-title')),
      );
      expect(chip.dy, greaterThan(title.dy));
    });
  });

  group('no chip', () {
    testWidgets('on a card without a source', (tester) async {
      final envelope = _drawn('fastmail_search_events.json')!;
      final payload = Map<String, dynamic>.from(envelope.payload!)
        ..remove('source');
      await pumpA2ui(tester, envelope.copyWith(payload: payload));
      expect(find.byKey(SurfaceSourceChip.chipKey), findsNothing);
    });

    testWidgets('when the card shows its fallback text', (tester) async {
      final envelope = _drawn('fastmail_search_events.json')!;
      await pumpA2ui(tester, envelope.copyWith(status: SurfaceStatus.removed));
      expect(find.byKey(SurfaceSourceChip.chipKey), findsNothing);
    });

    test('rung 3 results draw no card at all', () {
      for (final name in [
        'fastmail_send_email.json',
        'fastmail_unrecognised.json',
        'no_interface.json',
        'server_a2ui_missing_provenance.json',
        'server_a2ui_unknown_component.json',
      ]) {
        expect(_drawn(name), isNull, reason: name);
      }
    });
  });
}
