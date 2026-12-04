import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/project_beads.dart';
import 'package:hermes_android/core/services/projects_gateway_client.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/project_beads_board.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

Map<String, dynamic> _row(String id, {String status = 'open'}) => {
  'id': id,
  'title': 'Title $id',
  'status': status,
  'priority': 2,
};

ProjectBeadsSnapshot _snapshot(String project, String id) =>
    ProjectBeadsSnapshot.fromJson({
      'project_id': project,
      'has_database': true,
      'issues': [_row(id)],
    }, projectId: project);

Widget _app(String project, ProjectBeadsLoader? load) => MaterialApp(
  theme: hermesTheme(Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: ProjectBeadsBoard(projectId: project, load: load),
  ),
);

void main() {
  test(
    'RPC sends only the selected project ID; no paths or shell commands',
    () async {
      final calls = <String>[];
      final client = ProjectsGatewayClient((method, params) async {
        calls.add(method);
        expect(params, {'project_id': 'p1'});
        return {
          'result': {
            'project_id': 'p1',
            'has_database': true,
            'issues': [_row('one')],
          },
        };
      });
      final result = await client.projectBeads(' p1 ');
      expect(result.issues.single.id, 'one');
      expect(calls, ['projects.beads']);
    },
  );

  test('missing sibling method does not disable Projects', () async {
    final client = ProjectsGatewayClient((method, params) async {
      if (method == 'projects.beads') {
        return {
          'error': {'code': -32601, 'message': 'unknown method'},
        };
      }
      return {
        'result': {'projects': []},
      };
    });
    await expectLater(
      client.projectBeads('p1'),
      throwsA(isA<ProjectsUnsupportedException>()),
    );
    expect(await client.isSupported(), isTrue);
  });

  test('rejects missing, malformed, duplicate, or cross-project snapshots', () {
    for (final json in <Map<String, dynamic>>[
      {},
      {'project_id': 'p2', 'has_database': true, 'issues': []},
      {
        'project_id': 'p1',
        'has_database': true,
        'issues': [null],
      },
      {
        'project_id': 'p1',
        'has_database': false,
        'issues': [_row('one')],
      },
      {
        'project_id': 'p1',
        'has_database': true,
        'issues': [_row('one'), _row('one')],
      },
      {
        'project_id': 'p1',
        'has_database': true,
        'issues': [
          {..._row('one'), 'priority': -1},
        ],
      },
    ]) {
      expect(
        () => ProjectBeadsSnapshot.fromJson(json, projectId: 'p1'),
        throwsFormatException,
      );
    }
  });

  test(
    'groups by stored status and retains custom statuses and closed issues',
    () {
      final snapshot = ProjectBeadsSnapshot.fromJson({
        'project_id': 'p1',
        'has_database': true,
        'issues': [
          for (final status in [
            'open',
            'in_progress',
            'blocked',
            'deferred',
            'closed',
            'review',
          ])
            _row(status, status: status),
        ],
      }, projectId: 'p1');
      for (final entry in snapshot.columns.entries) {
        expect(entry.value.single.status, entry.key);
      }
    },
  );

  testWidgets('shows issue ID and title with a stored-status column count', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app('p1', (_) async => _snapshot('p1', 'hmy-123')),
    );
    await tester.pumpAndSettle();
    expect(find.text('hmy-123 · P2'), findsOneWidget);
    expect(find.text('Title hmy-123'), findsOneWidget);
    expect(find.text('Open · 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'switch clears visible cards and ignores late previous-project reads',
    (tester) async {
      final old = Completer<ProjectBeadsSnapshot>();
      Future<ProjectBeadsSnapshot> load(String id) async =>
          id == 'p1' ? old.future : _snapshot('p2', 'new');
      await tester.pumpWidget(_app('p1', load));
      await tester.pumpWidget(_app('p2', load));
      await tester.pumpAndSettle();
      expect(find.text('Title new'), findsOneWidget);
      old.complete(_snapshot('p1', 'old'));
      await tester.pumpAndSettle();
      expect(find.text('Title old'), findsNothing);
      expect(find.text('Title new'), findsOneWidget);
      final next = Completer<ProjectBeadsSnapshot>();
      await tester.pumpWidget(_app('p3', (_) => next.future));
      await tester.pump();
      expect(find.text('Title new'), findsNothing);
      next.complete(_snapshot('p3', 'third'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('empty database and absent database have distinct states', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app('p1', (_) async => const ProjectBeadsSnapshot(projectId: 'p1')),
    );
    await tester.pumpAndSettle();
    expect(find.text('No issues in this project yet.'), findsOneWidget);
    await tester.pumpWidget(
      _app(
        'p2',
        (_) async =>
            const ProjectBeadsSnapshot(projectId: 'p2', hasDatabase: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No Beads database in this project folder.'),
      findsOneWidget,
    );
  });

  testWidgets('failed read retries and failed refresh clears outdated cards', (
    tester,
  ) async {
    var calls = 0;
    Future<ProjectBeadsSnapshot> load(String id) async {
      calls++;
      if (calls != 2) throw StateError('offline');
      return _snapshot(id, 'live');
    }

    await tester.pumpWidget(_app('p1', load));
    await tester.pumpAndSettle();
    expect(find.text('Beads unavailable'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Title live'), findsOneWidget);
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('Title live'), findsNothing);
    expect(find.text('Beads unavailable'), findsOneWidget);
  });

  testWidgets('unsupported gateway and wrong-project responses fail safely', (
    tester,
  ) async {
    await tester.pumpWidget(_app('p1', null));
    await tester.pumpAndSettle();
    expect(
      find.text('This Hermes gateway does not support reading Beads.'),
      findsOneWidget,
    );
    await tester.pumpWidget(
      _app('p1', (_) async => _snapshot('other', 'foreign')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Beads unavailable'), findsOneWidget);
    expect(find.text('Title foreign'), findsNothing);
  });
}
