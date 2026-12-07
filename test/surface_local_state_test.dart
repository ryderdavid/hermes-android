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

  group('SurfaceLocalStateStore bounds (L7)', () {
    Future<Set<String>> keys() async => {
      for (final key in (await SharedPreferences.getInstance()).getKeys())
        if (key.startsWith(SurfaceLocalStateStore.keyPrefix)) key,
    };

    test('remove forgets one surface, in memory and in storage', () async {
      final store = await _store();
      store
        ..write('s_one', 1, {'a': 1})
        ..write('s_two', 1, {'b': 2});
      await store.flush();
      expect(await keys(), hasLength(2));
      store.remove('s_one');
      expect(store.read('s_one', 1), isNull);
      await store.flush();
      expect(await keys(), hasLength(1));
      expect(store.read('s_two', 1), {'b': 2});
      // A copy stored by an earlier run goes even when it was never read.
      final later = SurfaceLocalStateStore(
        scope: 'conn-a',
        preferences: SharedPreferences.getInstance(),
        debounce: const Duration(milliseconds: 10),
      )..remove('s_two');
      await later.flush();
      expect(await keys(), isEmpty);
    });

    test(
      'clear and clearScope forget one connection; clearAll every one',
      () async {
        final a = await _store(scope: 'conn-a');
        final b = await _store(scope: 'conn-b');
        a.write('s_one', 1, {'a': 1});
        b.write('s_one', 1, {'b': 1});
        await a.flush();
        await b.flush();
        expect(await keys(), hasLength(2));
        await a.clear();
        expect(a.read('s_one', 1), isNull);
        expect(await keys(), hasLength(1));
        a.write('s_one', 1, {'a': 2});
        await a.flush();
        final preferences = await SharedPreferences.getInstance();
        await SurfaceLocalStateStore.clearScope(preferences, 'conn-b');
        expect((await keys()).single, contains('.s_one'));
        expect(a.read('s_one', 1), {'a': 2});
        await SurfaceLocalStateStore.clearAll(preferences);
        expect(await keys(), isEmpty);
      },
    );

    test('the scope of a connection is the identity a chat uses', () {
      expect(
        SurfaceLocalStateStore.scopeOf(
          baseUrl: 'http://h:9119',
          gatewayPrefix: null,
          desktopGatewayUrl: 'ws://h:8642',
        ),
        'http://h:9119||ws://h:8642',
      );
    });

    test('a connection keeps a bounded number of bytes', () async {
      final store = await _store();
      final big = 'x' * 30000;
      for (var n = 0; n < 12; n++) {
        store.write('s_$n', 1, {'v': big});
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      await store.flush();
      final preferences = await SharedPreferences.getInstance();
      final total = (await keys()).fold<int>(
        0,
        (sum, key) => sum + preferences.getString(key)!.length,
      );
      expect(total, lessThan(SurfaceLocalStateStore.maxScopeBytes + 40000));
      // The newest stay.
      expect(store.read('s_11', 1), isNotNull);
      expect(store.read('s_0', 1), isNull);
    });

    test(
      'every connection together keeps a bounded number of entries',
      () async {
        for (var scope = 0; scope < 4; scope++) {
          final store = await _store(scope: 'conn-$scope');
          for (var n = 0; n < 35; n++) {
            store.write('s_$n', 1, {'v': n});
          }
          await store.flush();
        }
        expect(
          (await keys()).length,
          lessThanOrEqualTo(SurfaceLocalStateStore.maxEntriesOverall),
        );
      },
    );
  });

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

    test('state from before a restart is dropped for a newer revision, '
        'and reported until new state is written', () async {
      final first = await _store();
      first.write('s_one', 1, {'a': 1});
      // Written in this run: never reported.
      expect(first.localChangeNotKept('s_one', 2), isFalse);
      await first.flush();

      final second = await _store();
      expect(second.localChangeNotKept('s_one', 1), isFalse);
      expect(second.read('s_one', 1), {'a': 1});
      expect(second.localChangeNotKept('s_one', 2), isTrue);
      expect(second.read('s_one', 1), isNull);
      expect(second.localChangeNotKept('s_one', 2), isTrue);
      second.write('s_one', 2, {'a': 2});
      expect(second.localChangeNotKept('s_one', 2), isFalse);
      await second.flush();
      expect((await _store()).read('s_one', 2), {'a': 2});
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
