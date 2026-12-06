// Forms (ui_ask): checks that hold back submit, the waiting footer, the
// read-only record once answered, a form found again after a reconnect, and
// a form closed because its turn stopped.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'support/fake_surfaces.dart';
import 'support/l10n_test_utils.dart';

const _actions = ['not_now', 'submit_backup'];

SurfaceEnvelope _form({
  SurfaceStatus status = SurfaceStatus.waiting,
  int revision = 1,
  String name = '',
  Map<String, dynamic>? answer,
}) {
  final base = a2uiEnvelope(
    a2uiForm(name: name),
    title: 'Nightly vault backup',
    fallbackText: 'A form: job name, time, quiet. Then Create job.',
    actions: _actions,
    status: status,
    revision: revision,
  );
  return answer == null
      ? base
      : base.copyWith(payload: {...base.payload!, 'answer': answer});
}

Map<String, dynamic> _wire(SurfaceEnvelope surface) => {
  'schema': 1,
  'surface_id': surface.surfaceId,
  'name': surface.name,
  'renderer': surface.renderer,
  'renderer_version': surface.rendererVersion,
  'catalog_id': surface.catalogId,
  'revision': surface.revision,
  'title': surface.title,
  'fallback_text': surface.fallbackText,
  'status': surface.status.wire,
  'actions': surface.actions,
  'payload': surface.payload,
};

String _status(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(const Key('surface-card-status')),
        matching: find.byType(Text),
      ),
    )
    .data!;

bool _enabled(WidgetTester tester, String label) => tester
    .widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    )
    .enabled;

/// Whether the widget [finder] finds takes no touch.
bool _ignoresTouch(WidgetTester tester, Finder finder) => tester
    .widgetList<IgnorePointer>(
      find.ancestor(of: finder, matching: find.byType(IgnorePointer)),
    )
    .any((widget) => widget.ignoring);

Future<ChatSurfacesBinding> _pumpBinding(
  WidgetTester tester,
  FakeSurfacesGateway gateway, {
  String scope = 'form-test',
}) async {
  final binding = ChatSurfacesBinding(
    gateway: gateway,
    localState: SurfaceLocalStateStore(
      scope: scope,
      preferences: SharedPreferences.getInstance(),
      debounce: const Duration(milliseconds: 10),
    ),
    newRequestId: () => 'req-${gateway.actions.length + 1}',
  );
  addTearDown(binding.dispose);
  await tester.pumpWidget(
    testAppWithL10n(
      Scaffold(
        body: ListenableBuilder(
          listenable: binding,
          builder: (context, _) => ListView(
            children: [
              // The transcript as the chat builds it: nothing stored, only
              // what the binding knows is live.
              for (final item in buildChatDisplayItems(
                messages: const [],
                surfaces: binding.active,
                liveSurfaces: binding.liveSurfaces,
              ))
                ?binding.buildItem(context, item),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return binding;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets(
    'a failing check disables submit and the input says why; fixing it '
    'enables submit',
    (tester) async {
      final probe = await pumpA2ui(tester, _form());
      expect(probe.failures, isEmpty);
      expect(_enabled(tester, 'Create job'), isFalse);
      // The other action has no check and stays available.
      expect(_enabled(tester, 'Not now'), isTrue);
      // The failing input shows the check's message.
      final field = find.byType(TextField).first;
      expect(
        find.descendant(of: field, matching: find.text('Give the job a name')),
        findsOneWidget,
      );
      // A press on the disabled button sends nothing.
      await tester.tap(find.text('Create job'), warnIfMissed: false);
      await tester.pump();
      expect(probe.actions, isEmpty);

      await tester.enterText(field, 'Nightly');
      await tester.pump();
      expect(_enabled(tester, 'Create job'), isTrue);
      expect(find.text('Give the job a name'), findsNothing);

      await tester.tap(find.text('Create job'));
      await tester.pump();
      expect(probe.actions.single.$1, 'submit_backup');
      expect(probe.actions.single.$2, {
        'name': 'Nightly',
        'time': '02:30',
        'quiet': true,
      });

      // Emptying the field again takes submit away.
      await tester.enterText(field, '');
      await tester.pump();
      expect(_enabled(tester, 'Create job'), isFalse);
    },
  );

  testWidgets('a waiting form says Hermes is waiting, in the blocked colour', (
    tester,
  ) async {
    await pumpA2ui(tester, _form(name: 'Nightly'));
    expect(_status(tester), 'Hermes is waiting for your answer');
    final context = tester.element(
      find.byKey(const Key('surface-card-status')),
    );
    final blocked = HermesTokens.of(context).blocked;
    expect(
      tester
          .widget<Text>(find.text('Hermes is waiting for your answer'))
          .style!
          .color,
      blocked,
    );
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: find.byKey(const Key('surface-card-status')),
              matching: find.byType(Icon),
            ),
          )
          .color,
      blocked,
    );
    // It is a card in the transcript, not a dialog.
    expect(find.byType(Dialog), findsNothing);
    expect(_enabled(tester, 'Create job'), isTrue);
  });

  testWidgets(
    'an accepted answer turns the form into a read-only record of what was '
    'submitted',
    (tester) async {
      final gateway = FakeSurfacesGateway()..surfaces[a2uiSurfaceId] = _form();
      final answer = {
        'action': 'submit_backup',
        'context': {'name': 'Nightly', 'time': '02:30', 'quiet': true},
        'answered_at': '2026-11-28T08:00:09Z',
      };
      gateway.onAction = (params) {
        // The gateway stores the form as answered at the next revision.
        gateway.surfaces[a2uiSurfaceId] = _form(
          status: SurfaceStatus.answered,
          revision: 2,
          answer: answer,
        );
        return const SurfaceActionResult(kind: 'answer', revision: 2);
      };
      final binding = await _pumpBinding(tester, gateway);
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_form()),
      });
      await tester.pumpAndSettle();
      expect(_status(tester), 'Hermes is waiting for your answer');

      await tester.enterText(find.byType(TextField).first, 'Nightly');
      await tester.pump();
      await tester.tap(find.text('Create job'));
      await tester.pumpAndSettle();

      expect(gateway.actions.single['action'], 'submit_backup');
      expect(gateway.actions.single['context'], answer['context']);
      // No hidden turn is expected for an answer: the waiting turn goes on.
      expect(binding.actionState(a2uiSurfaceId)!.awaitingReply, isFalse);
      expect(binding.store.envelope(a2uiSurfaceId)!.status.wire, 'answered');
      expect(_status(tester), 'Answered');
      expect(find.byKey(const Key('surface-card-fallback')), findsNothing);

      // What was entered is still shown, and nothing can be changed.
      expect(find.text('Nightly'), findsOneWidget);
      expect(find.text('02:30'), findsOneWidget);
      for (final input in [
        find.byType(TextField).first,
        find.byType(TextField).last,
        find.byType(Checkbox),
      ]) {
        expect(_ignoresTouch(tester, input), isTrue);
      }
      expect(_enabled(tester, 'Create job'), isFalse);
      expect(_enabled(tester, 'Not now'), isFalse);
      await tester.tap(find.byType(Checkbox), warnIfMissed: false);
      await tester.pump();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

      // The submitted values, as one line: the button, then the values.
      final receipt = find.byKey(const Key('surface-card-receipt'));
      expect(
        find.descendant(
          of: receipt,
          matching: find.text('Create job · Nightly · 02:30 · quiet'),
        ),
        findsOneWidget,
      );
      // A second answer cannot be sent.
      await tester.tap(find.text('Create job'), warnIfMissed: false);
      await tester.pump();
      expect(gateway.actions, hasLength(1));
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets('the answered event from another device closes the form here', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway()..surfaces[a2uiSurfaceId] = _form();
    final binding = await _pumpBinding(tester, gateway, scope: 'form-remote');
    binding.applyEvent(SurfaceEventType.snapshot, {'surface': _wire(_form())});
    await tester.pumpAndSettle();

    binding.applyEvent(SurfaceEventType.status, {
      'surface_id': a2uiSurfaceId,
      'revision': 2,
      'status': 'answered',
      'answer': {
        'action': 'not_now',
        'context': <String, dynamic>{},
        'answered_at': '2026-11-28T08:00:09Z',
      },
    });
    await tester.pumpAndSettle();
    expect(gateway.reads, isEmpty, reason: 'the event carried the answer');
    expect(_status(tester), 'Answered');
    expect(
      find.descendant(
        of: find.byKey(const Key('surface-card-receipt')),
        matching: find.text('Not now'),
      ),
      findsOneWidget,
    );
    expect(_enabled(tester, 'Not now'), isFalse);
  });

  testWidgets('a waiting form reappears after a reconnect', (tester) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _form(name: 'Nightly')
      ..openAsks.add(a2uiSurfaceId);
    // A fresh chat: nothing was drawn before the socket came back, and the
    // form has no transcript row while it waits.
    final binding = await _pumpBinding(tester, gateway, scope: 'form-open');
    expect(find.text('Create job'), findsNothing);
    expect(gateway.lists, 0);

    binding.onSessionBound();
    await tester.pumpAndSettle();
    expect(gateway.lists, 1);
    expect(gateway.reads, [a2uiSurfaceId]);
    expect(find.text('Nightly vault backup'), findsOneWidget);
    expect(_status(tester), 'Hermes is waiting for your answer');
    expect(_enabled(tester, 'Create job'), isTrue);

    // It can be answered from here.
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(gateway.actions.single['action'], 'not_now');

    // Binding again does not show it twice.
    binding.onSessionBound();
    await tester.pumpAndSettle();
    expect(find.text('Nightly vault backup'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('with the setting off no list is read on connect', (
    tester,
  ) async {
    surfacesEnabled.value = false;
    final gateway = FakeSurfacesGateway()..openAsks.add(a2uiSurfaceId);
    final binding = await _pumpBinding(tester, gateway, scope: 'form-off');
    binding.onSessionBound();
    await tester.pumpAndSettle();
    expect(gateway.lists, 0);
    expect(gateway.reads, isEmpty);
  });

  for (final (reason, note) in [
    ('interrupted', 'This form was closed: the turn was stopped.'),
    ('timeout', "This form was closed: it wasn't answered in time."),
  ]) {
    testWidgets('a form whose turn ended ($reason) is closed, not failed', (
      tester,
    ) async {
      final gateway = FakeSurfacesGateway()
        ..surfaces[a2uiSurfaceId] = _form(name: 'Nightly');
      final binding = await _pumpBinding(tester, gateway, scope: 'f-$reason');
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_form(name: 'Nightly')),
      });
      await tester.pumpAndSettle();
      expect(_enabled(tester, 'Create job'), isTrue);

      binding.applyEvent(SurfaceEventType.status, {
        'surface_id': a2uiSurfaceId,
        'revision': 2,
        'status': 'error',
        'reason': reason,
      });
      await tester.pumpAndSettle();

      // The form stays, with what was typed, and takes nothing more.
      expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
      expect(find.text("Hermes couldn't finish this card."), findsNothing);
      expect(_status(tester), note);
      expect(find.text('Nightly'), findsOneWidget);
      expect(_ignoresTouch(tester, find.byType(TextField).first), isTrue);
      expect(_enabled(tester, 'Create job'), isFalse);
      expect(_enabled(tester, 'Not now'), isFalse);
      expect(find.byKey(const Key('surface-card-receipt')), findsNothing);
      await tester.tap(find.text('Create job'), warnIfMissed: false);
      await tester.pump();
      expect(gateway.actions, isEmpty);
    });
  }

  group('the gateway\'s ask fixtures', () {
    Map<String, dynamic> read(String name) =>
        jsonDecode(
              File(
                'test/fixtures/ui_surfaces/gateway/ask/$name.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;

    for (final name in ['answered', 'interrupted', 'timeout']) {
      test('$name ends in the state the fixture says', () {
        final fixture = read(name);
        final surfaceId = fixture['surface_id'] as String;
        final expected = Map<String, dynamic>.from(fixture['expect'] as Map);
        final store = SurfaceStore(
          fetch: (_) async => fail('no read is needed'),
        );
        addTearDown(store.dispose);
        final applied = <bool>[];
        for (final frame in fixture['events'] as List) {
          final params = Map<String, dynamic>.from((frame as Map)['params']);
          final before = store.envelope(surfaceId)?.revision;
          store.applyEvent(
            params['type'] as String,
            Map<String, dynamic>.from(params['payload'] as Map),
          );
          applied.add(store.envelope(surfaceId)?.revision != before);
        }
        expect(applied, expected['applied']);
        final entry = store.entry(surfaceId)!;
        expect(entry.revision, expected['revision']);
        expect(entry.status.wire, expected['status']);
        expect(entry.status.isClosed, isTrue);
        if (name == 'answered') {
          final answer = SurfaceAnswer.ofPayload(entry.envelope!.payload)!;
          final sent = Map<String, dynamic>.from(
            (fixture['request'] as Map)['params'] as Map,
          );
          expect(answer.action, sent['action']);
          expect(answer.context, sent['context']);
          // The same payload the gateway returns from a read afterwards.
          expect(
            entry.envelope!.payload,
            ((fixture['get_result'] as Map)['surface'] as Map)['payload'],
          );
          final result = SurfaceActionResult.parse(
            Map<String, dynamic>.from(
              (fixture['response'] as Map)['result'] as Map,
            ),
          );
          expect(result.isAnswer, isTrue);
          expect(result.isFollowUp, isFalse);
          expect(result.revision, expected['revision']);
        } else {
          expect(entry.statusReason, name);
          expect(SurfaceCloseReason.isFormClose(entry.statusReason), isTrue);
        }
      });
    }

    test('the list while a form waits names it as an open ask', () {
      final fixture = read('answered');
      final listed = SurfaceListResult.parse(
        Map<String, dynamic>.from(fixture['list_while_waiting'] as Map),
      );
      expect(listed.openAsks, [fixture['surface_id']]);
      expect(listed.surfaces.single.status, SurfaceStatus.waiting);
      expect(listed.surfaces.single.hasPayload, isFalse);
    });
  });

  // Part 2: a form answered or closed elsewhere, or while the app was away.
  group('a form this device did not answer', () {
    const answer = {
      'action': 'submit_backup',
      'context': {'name': 'Weekly', 'time': '04:15', 'quiet': false},
      'answered_at': '2026-11-28T08:00:09Z',
    };

    test('the submitted values map to the paths the submit action binds', () {
      final form = _form(status: SurfaceStatus.answered, answer: answer);
      expect(
        surfaceAnswerDataPaths(form, SurfaceAnswer.ofPayload(form.payload)!),
        {'/name': 'Weekly', '/time': '04:15', '/quiet': false},
      );
      // A key the action does not bind to a path maps nowhere.
      final other = _form(
        status: SurfaceStatus.answered,
        answer: {
          'action': 'not_now',
          'context': {'why': 'later'},
        },
      );
      expect(
        surfaceAnswerDataPaths(other, SurfaceAnswer.ofPayload(other.payload)!),
        isEmpty,
      );
    });

    testWidgets('an answered form shows the submitted values in its fields '
        'and in a receipt, read-only', (tester) async {
      // The payload still holds the form as it was drawn: empty name, 02:30.
      await pumpA2ui(
        tester,
        _form(status: SurfaceStatus.answered, revision: 2, answer: answer),
      );
      expect(_status(tester), 'Answered');
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .map((field) => field.controller!.text)
          .toList();
      expect(fields, ['Weekly', '04:15']);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      expect(find.byKey(const Key('surface-card-receipt')), findsOneWidget);
      expect(find.textContaining('Create job · Weekly · 04:15'), findsOne);
      expect(_ignoresTouch(tester, find.byType(TextField).first), isTrue);
      expect(_enabled(tester, 'Create job'), isFalse);
    });

    testWidgets('an answer whose keys bind no path shows in the receipt only', (
      tester,
    ) async {
      await pumpA2ui(
        tester,
        _form(
          status: SurfaceStatus.answered,
          revision: 2,
          name: 'Drawn',
          answer: {
            'action': 'not_now',
            'context': {'why': 'Too busy'},
          },
        ),
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Drawn',
      );
      expect(find.textContaining('Not now · Too busy'), findsOne);
    });

    testWidgets('a form that closed while the app was away is drawn from its '
        'stored payload, closed, with no reason invented', (tester) async {
      final gateway = FakeSurfacesGateway()
        ..surfaces[a2uiSurfaceId] = _form(
          status: SurfaceStatus.error,
          revision: 2,
          name: 'Nightly',
        );
      final binding = await _pumpBinding(tester, gateway, scope: 'away');
      // Only a history row told the chat about it; the read brings the rest.
      binding.store.seedFromRow(
        const SurfaceRowAnnotation(
          surfaceId: a2uiSurfaceId,
          name: 'backup',
          renderer: 'a2ui',
          revision: 2,
          title: 'Nightly vault backup',
          status: SurfaceStatus.error,
          fallbackText: 'A form.',
        ),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: ListView(
              children: [
                SurfaceCard.entry(
                  entry: binding.store.entry(a2uiSurfaceId)!,
                  registry: binding.registry,
                  localState: binding.localState,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
      expect(_status(tester), 'This form was closed without an answer.');
      expect(find.text('Nightly'), findsOneWidget);
      expect(_ignoresTouch(tester, find.byType(TextField).first), isTrue);
      expect(_enabled(tester, 'Create job'), isFalse);
    });
  });

  // Review finding L7.
  group('what was typed is not kept once a form is over', () {
    Future<Set<String>> stored() async => {
      for (final key in (await SharedPreferences.getInstance()).getKeys())
        if (key.startsWith(SurfaceLocalStateStore.keyPrefix)) key,
    };

    for (final (status, extra) in [
      ('answered', <String, dynamic>{}),
      ('error', {'reason': 'timeout'}),
    ]) {
      testWidgets(status, (tester) async {
        final gateway = FakeSurfacesGateway()
          ..surfaces[a2uiSurfaceId] = _form();
        final binding = await _pumpBinding(
          tester,
          gateway,
          scope: 'l7-$status',
        );
        binding.applyEvent(SurfaceEventType.snapshot, {
          'surface': _wire(_form()),
        });
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Secret plan');
        await tester.pump(const Duration(milliseconds: 50));
        await binding.localState.flush();
        expect(await stored(), hasLength(1));

        binding.applyEvent(SurfaceEventType.status, {
          'surface_id': a2uiSurfaceId,
          'revision': 2,
          'status': status,
          ...extra,
        });
        await tester.pump(const Duration(milliseconds: 50));
        await binding.localState.flush();
        expect(await stored(), isEmpty);
        expect(binding.localState.read(a2uiSurfaceId, 1), isNull);
        expect(binding.localState.read(a2uiSurfaceId, 2), isNull);
        // The form on screen still shows what was typed.
        expect(find.text('Secret plan'), findsOneWidget);
        // And typing-like changes after it closed are not saved again.
        await tester.pump(const Duration(milliseconds: 50));
        await binding.localState.flush();
        expect(await stored(), isEmpty);
      });
    }

    testWidgets('removed', (tester) async {
      final gateway = FakeSurfacesGateway()..surfaces[a2uiSurfaceId] = _form();
      final binding = await _pumpBinding(tester, gateway, scope: 'l7-removed');
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_form()),
      });
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Secret plan');
      await tester.pump(const Duration(milliseconds: 50));
      await binding.localState.flush();
      expect(await stored(), hasLength(1));
      binding.applyEvent(SurfaceEventType.removed, {
        'surface_id': a2uiSurfaceId,
        'revision': 2,
      });
      await tester.pump(const Duration(milliseconds: 50));
      await binding.localState.flush();
      expect(await stored(), isEmpty);
    });

    testWidgets('the setting turned off', (tester) async {
      final preferences = await SharedPreferences.getInstance();
      // Another connection's entry, written by an earlier run.
      final other = SurfaceLocalStateStore(
        scope: 'another-connection',
        preferences: SharedPreferences.getInstance(),
      )..write('s_other', 1, {'a': 'b'});
      await other.flush();

      final gateway = FakeSurfacesGateway()..surfaces[a2uiSurfaceId] = _form();
      final binding = await _pumpBinding(tester, gateway, scope: 'l7-off');
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_form()),
      });
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Secret plan');
      await tester.pump(const Duration(milliseconds: 50));
      await binding.localState.flush();
      expect(await stored(), hasLength(2));

      await SurfacesPreferenceStore(preferences).save(false);
      await tester.pump(const Duration(milliseconds: 50));
      await binding.localState.flush();
      expect(await stored(), isEmpty);
      expect(binding.localState.read(a2uiSurfaceId, 1), isNull);
    });
  });
}
