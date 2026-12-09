// The developer setting and the surface inspector it turns on.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/config_backup_service.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/widgets/surface_inspector.dart';
import 'package:hermes_android/core/widgets/surface_inspector_setting_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/l10n_test_utils.dart';

const _frame = Key('surface-card-frame');
const _sheet = Key('surface-inspector');

SurfaceEnvelope _surface() => a2uiEnvelope(
  a2uiMetricsCard(),
  title: 'Homelab',
  fallbackText: 'CPU 23%, memory 61%, NAS 87%.',
  revision: 4,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => surfaceInspectorEnabled.value = false);

  group('the developer setting', () {
    test('is off by default and is carried by a config backup', () async {
      final prefs = await SharedPreferences.getInstance();
      expect(SurfaceInspectorPreferenceStore(prefs).read(), isFalse);
      expect(surfaceInspectorEnabled.value, isFalse);
      expect(
        ConfigBackupService.exactPreferenceKeys,
        contains(SurfaceInspectorPreferenceStore.preferenceKey),
      );
    });

    testWidgets('the switch stores the value and tells open cards', (
      tester,
    ) async {
      await tester.pumpWidget(
        testAppWithL10n(const Scaffold(body: SurfaceInspectorSettingTile())),
      );
      await tester.pumpAndSettle();
      final tile = find.byKey(const Key('settings-surface-inspector'));
      expect(tester.widget<SwitchListTile>(tile).value, isFalse);
      expect(find.text('Surface inspector'), findsOneWidget);

      await tester.tap(tile);
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getBool(SurfaceInspectorPreferenceStore.preferenceKey),
        isTrue,
      );
      expect(surfaceInspectorEnabled.value, isTrue);
      expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    });
  });

  group('the inspector', () {
    testWidgets('with the setting off a long-press opens nothing', (
      tester,
    ) async {
      await pumpA2ui(tester, _surface());
      expect(find.byKey(const Key('surface-card-inspect')), findsNothing);
      await tester.longPress(find.byKey(_frame));
      await tester.pumpAndSettle();
      expect(find.byKey(_sheet), findsNothing);
    });

    testWidgets('a long-press shows identity, revision, validation, payload '
        'and fallback, and copies the JSON', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      surfaceInspectorEnabled.value = true;
      final surface = _surface();
      await pumpA2ui(tester, surface);

      await tester.longPress(find.text('Homelab'));
      await tester.pumpAndSettle();
      expect(find.byKey(_sheet), findsOneWidget);
      Finder inSheet(String text) =>
          find.descendant(of: find.byKey(_sheet), matching: find.text(text));

      expect(inSheet('Card details'), findsOneWidget);
      expect(inSheet(a2uiSurfaceId), findsOneWidget);
      expect(inSheet('test_surface'), findsOneWidget);
      expect(inSheet('a2ui 1.0'), findsOneWidget);
      expect(inSheet(hermesCatalogV1Id), findsOneWidget);
      expect(inSheet('4'), findsOneWidget);
      expect(inSheet('ready'), findsOneWidget);
      expect(inSheet('Valid: drawn'), findsOneWidget);

      // The payload: indented JSON, monospace, selectable, in its own
      // scroll area.
      final payload = find.byKey(const Key('surface-inspector-payload'));
      final json = tester.widget<SelectableText>(
        find.descendant(of: payload, matching: find.byType(SelectableText)),
      );
      expect(jsonDecode(json.data!), surface.payload);
      expect(json.data, contains('\n  "messages": ['));
      expect(json.style!.fontFamily, 'monospace');
      expect(
        find.descendant(
          of: payload,
          matching: find.byType(SingleChildScrollView),
        ),
        findsOneWidget,
      );

      // The fallback text is one tap away.
      expect(find.byKey(const Key('surface-inspector-fallback')), findsNothing);
      await tester.tap(find.text('Show fallback'));
      await tester.pumpAndSettle();
      expect(inSheet('CPU 23%, memory 61%, NAS 87%.'), findsOneWidget);
      expect(find.text('Hide fallback'), findsOneWidget);

      await tester.tap(find.text('Copy JSON'));
      await tester.pump();
      expect(jsonDecode(copied.single), surface.payload);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('a card that fell back says why', (tester) async {
      surfaceInspectorEnabled.value = true;
      final probe = await pumpA2ui(
        tester,
        a2uiEnvelope(
          a2uiMessages([
            {'id': 'root', 'component': 'Hologram', 'text': 'x'},
          ]),
          title: 'Broken',
        ),
      );
      expect(probe.failures, ['unknown_component']);
      await tester.longPress(find.text('Broken'));
      await tester.pumpAndSettle();
      expect(
        find.text('Showing fallback (failed: unknown_component)'),
        findsOneWidget,
      );
      // Its payload can still be read and copied.
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('surface-inspector-copy')),
            )
            .enabled,
        isTrue,
      );
    });

    testWidgets('a surface with no payload held offers nothing to copy', (
      tester,
    ) async {
      await tester.pumpWidget(
        testAppWithL10n(
          const Scaffold(
            body: SurfaceInspectorSheet(
              inspection: SurfaceInspection(
                surfaceId: 's_1',
                title: 'Row only',
                fallbackText: 'Text',
                status: SurfaceStatus.ready,
                fallbackReason: 'loading',
              ),
            ),
          ),
        ),
      );
      expect(find.text('No payload is held for this card.'), findsOneWidget);
      expect(find.text('Showing fallback (loading)'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('surface-inspector-copy')),
            )
            .enabled,
        isFalse,
      );
    });
  });
}
