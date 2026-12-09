// Android accessibility guidelines on surface cards: the fallback card and a
// real A2UI card with fields, a button and the Hermes components, in light
// and dark for both seeds.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';

final _schemes = <String, ThemeData>{
  for (final brightness in Brightness.values)
    for (final (name, seed) in [
      ('blue', HermesSeeds.fallback),
      ('gold', HermesSeeds.hermesGold),
    ])
      '${brightness.name} $name': hermesTheme(
        brightness,
        colorScheme: hermesColorScheme(brightness, seed: seed),
      ),
};

List<Map<String, dynamic>> _dashboard() => a2uiMessages(
  [
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['title', 'metrics', 's1', 's2', 's3', 'p', 'f', 'go']),
    a2uiText('title', '### Homelab'),
    a2uiRow('metrics', ['m1', 'm2']),
    {
      'id': 'm1',
      'component': 'Metric',
      'label': 'CPU',
      'value': '23%',
      'delta': '+4.2%',
      'trend': 'up',
      'weight': 1,
    },
    {
      'id': 'm2',
      'component': 'Metric',
      'label': 'Memory',
      'value': '41 GB',
      'caption': 'as of 14:02',
      'weight': 1,
    },
    {'id': 's1', 'component': 'StatusRow', 'label': 'Tests', 'status': 'ok'},
    {
      'id': 's2',
      'component': 'StatusRow',
      'label': 'Lint',
      'status': 'warning',
      'detail': '3 warnings',
    },
    {
      'id': 's3',
      'component': 'StatusRow',
      'label': 'Deploy',
      'status': 'error',
    },
    {'id': 'p', 'component': 'Progress', 'label': 'Backup', 'value': 62},
    {
      'id': 'f',
      'component': 'TextField',
      'label': 'Note',
      'value': a2uiPath('/note'),
    },
    a2uiButton('go', 'label', {
      'event': {'name': 'go'},
    }),
    a2uiText('label', 'Run backup'),
  ],
  data: {'note': ''},
);

Future<void> _expectGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

Future<void> _pump(WidgetTester tester, ThemeData theme, Widget card) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: theme,
      home: Scaffold(body: ListView(children: [card])),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final MapEntry(key: name, value: theme) in _schemes.entries) {
    testWidgets('a drawn surface meets Android guidelines ($name)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        theme,
        a2uiSurfaceCard(
          a2uiEnvelope(_dashboard(), actions: ['go']),
          probe: A2uiProbe(),
        ),
      );
      expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
      await _expectGuidelines(tester);
      handle.dispose();
    });

    testWidgets('a fallback card meets Android guidelines ($name)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        theme,
        SurfaceCard(
          surfaceId: fakeSurfaceId,
          title: 'Option comparison',
          fallbackText: 'Three options; B is cheapest. (as of 14:02)',
          status: SurfaceStatus.error,
          registry: SurfaceRendererRegistry.empty,
          envelope: fakeEnvelope(status: SurfaceStatus.error),
          notice: "That didn't go through. Try again.",
          noticeIsError: true,
        ),
      );
      await _expectGuidelines(tester);
      handle.dispose();
    });
  }

  testWidgets('Hermes components read as text to a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      _schemes.values.first,
      a2uiSurfaceCard(a2uiEnvelope(_dashboard())),
    );

    expect(
      find.bySemanticsLabel('CPU: 23%, +4.2% up, Source not stated'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Memory: 41 GB, as of 14:02, Source not stated'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Tests, OK'), findsOneWidget);
    expect(find.bySemanticsLabel('Lint, Warning, 3 warnings'), findsOneWidget);
    expect(find.bySemanticsLabel('Deploy, Error'), findsOneWidget);
    final progress = tester.getSemantics(find.bySemanticsLabel('Backup'));
    expect(progress.value, '62%');
    handle.dispose();
  });

  testWidgets('with reduced motion nothing in a surface animates', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: _schemes.values.first,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: ListView(
              children: [
                a2uiSurfaceCard(
                  a2uiEnvelope(
                    a2uiMessages([
                      a2uiColumn('root', ['s', 'p']),
                      {
                        'id': 's',
                        'component': 'StatusRow',
                        'label': 'Build',
                        'status': 'running',
                      },
                      {'id': 'p', 'component': 'Progress', 'label': 'Working'},
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // A spinner or an indeterminate bar would never settle.
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0,
    );
  });
}
