import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/config_backup_service.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/l10n_test_utils.dart';

Future<SurfaceLocalStateStore> _store({String scope = 'conn-a'}) async {
  final store = SurfaceLocalStateStore(
    scope: scope,
    preferences: SharedPreferences.getInstance(),
    debounce: const Duration(milliseconds: 10),
  );
  await store.load();
  return store;
}

String _field(WidgetTester tester, int index) =>
    tester.widget<TextField>(find.byType(TextField).at(index)).controller!.text;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('SurfaceLocalStateStore', () {
    test('returns what was written, for the same revision only', () async {
      final store = await _store();
      store.write('s_one', 3, {
        'a': '10',
        'nested': {'b': true},
      });

      expect(store.read('s_one', 3), {
        'a': '10',
        'nested': {'b': true},
      });
      // A new payload does not get the old payload's state.
      expect(store.read('s_one', 4), isNull);
      expect(store.read('s_two', 3), isNull);
      await store.dispose();
    });

    test('hands out a copy the caller may change', () async {
      final store = await _store();
      store.write('s_one', 1, {'a': 1});
      store.read('s_one', 1)!['a'] = 99;
      expect(store.read('s_one', 1), {'a': 1});
      await store.dispose();
    });

    test('survives the app being recreated', () async {
      final first = await _store();
      first.write('s_one', 3, {'a': '10', 'b': '7'});
      await first.flush();

      // A new process: a new store over the same preferences.
      final second = SurfaceLocalStateStore(
        scope: 'conn-a',
        preferences: SharedPreferences.getInstance(),
      );
      expect(second.isLoaded, isFalse);
      expect(second.read('s_one', 3), isNull);
      await second.load();
      expect(second.isLoaded, isTrue);
      expect(second.read('s_one', 3), {'a': '10', 'b': '7'});
    });

    test('is kept per connection', () async {
      final first = await _store(scope: 'conn-a');
      first.write('s_one', 1, {'a': 1});
      await first.flush();

      final other = await _store(scope: 'conn-b');
      expect(other.read('s_one', 1), isNull);
    });

    test('a write made while loading wins over the stored copy', () async {
      final first = await _store();
      first.write('s_one', 1, {'a': 'old'});
      await first.flush();

      final second = SurfaceLocalStateStore(
        scope: 'conn-a',
        preferences: SharedPreferences.getInstance(),
      );
      second.write('s_one', 1, {'a': 'new'});
      await second.load();
      expect(second.read('s_one', 1), {'a': 'new'});
      await second.dispose();
    });

    test(
      'drops state that is too large instead of keeping a stale copy',
      () async {
        final store = await _store();
        store.write('s_one', 1, {'a': 'small'});
        store.write('s_one', 1, {
          'a': 'x' * (SurfaceLocalStateStore.maxEntryBytes + 1),
        });
        await store.flush();

        expect(store.read('s_one', 1), isNull);
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getKeys().where(
            (key) => key.startsWith(SurfaceLocalStateStore.keyPrefix),
          ),
          isEmpty,
        );
      },
    );

    test('keeps a bounded number of surfaces, newest first', () async {
      final store = await _store();
      for (var i = 0; i < SurfaceLocalStateStore.maxEntries + 5; i++) {
        store.write('s_$i', 1, {'i': i});
        // Distinct save times.
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      await store.flush();

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().where(
          (key) => key.startsWith(SurfaceLocalStateStore.keyPrefix),
        ),
        hasLength(SurfaceLocalStateStore.maxEntries),
      );
      expect(store.read('s_0', 1), isNull);
      expect(
        store.read('s_${SurfaceLocalStateStore.maxEntries + 4}', 1),
        isNotNull,
      );
    });

    test('a corrupt stored entry is removed, not thrown', () async {
      SharedPreferences.setMockInitialValues({
        '${SurfaceLocalStateStore.keyPrefix}Y29ubi1h.s_bad': '{not json',
      });
      final store = await _store();
      expect(store.read('s_bad', 1), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });

    test('local state is not part of a config backup', () {
      expect(
        ConfigBackupService.isBackedUpKey(
          '${SurfaceLocalStateStore.keyPrefix}abc.s_one',
        ),
        isFalse,
      );
    });
  });

  group('a surface keeps what the owner entered', () {
    testWidgets('across a rebuild after scrolling away', (tester) async {
      final store = await _store();
      final envelope = a2uiEnvelope(a2uiCalculator());
      await pumpA2ui(tester, envelope, localState: store);
      await tester.enterText(find.byType(TextField).at(0), '10');
      await tester.enterText(find.byType(TextField).at(1), '7');
      await tester.pump();
      expect(find.text('Sum: 17'), findsOneWidget);

      // The list drops the card when it scrolls out of view.
      await tester.pumpWidget(
        testAppWithL10n(const Scaffold(body: Text('scrolled away'))),
      );
      expect(find.byType(TextField), findsNothing);

      await pumpA2ui(tester, envelope, localState: store);
      expect(_field(tester, 0), '10');
      expect(_field(tester, 1), '7');
      expect(find.text('Sum: 17'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 20));
    });

    testWidgets('across a rotation', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 892);
      addTearDown(tester.view.reset);
      final store = await _store();
      final envelope = a2uiEnvelope(a2uiCalculator());
      await pumpA2ui(tester, envelope, localState: store);
      await tester.enterText(find.byType(TextField).at(0), '10');
      await tester.pump();

      tester.view.physicalSize = const Size(892, 412);
      await tester.pump();
      await tester.pump();

      expect(_field(tester, 0), '10');
      expect(find.text('Sum: 13'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 20));
    });

    testWidgets('across the app being recreated', (tester) async {
      final envelope = a2uiEnvelope(a2uiCalculator());
      final first = await tester.runAsync(_store);
      await pumpA2ui(tester, envelope, localState: first);
      await tester.enterText(find.byType(TextField).at(0), '10');
      await tester.enterText(find.byType(TextField).at(1), '7');
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(first!.flush);

      // A new process reads the stored state before it draws the surface
      // from the payload the gateway returns.
      final second = await tester.runAsync(_store);
      await pumpA2ui(tester, envelope, localState: second);

      expect(_field(tester, 0), '10');
      expect(_field(tester, 1), '7');
      expect(find.text('Sum: 17'), findsOneWidget);
    });

    testWidgets('but a new payload starts from the gateway\'s values', (
      tester,
    ) async {
      final store = await _store();
      await pumpA2ui(tester, a2uiEnvelope(a2uiCalculator()), localState: store);
      await tester.enterText(find.byType(TextField).at(0), '10');
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());

      await pumpA2ui(
        tester,
        a2uiEnvelope(a2uiCalculator(a: 40, b: 2), revision: 2),
        localState: store,
      );
      expect(_field(tester, 0), '40');
      expect(find.text('Sum: 42'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 20));
    });
  });
}
