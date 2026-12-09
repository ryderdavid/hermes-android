import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/server_folder_source.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/hermes_components.dart';
import 'package:hermes_android/core/widgets/server_folder_picker.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// An in-memory directory tree served through [ServerFolderSource].
class _FakeFolders implements ServerFolderSource {
  final Map<String, List<String>> tree;
  final String start;
  final String? lockedRoot;
  final List<String?> requests = [];

  /// When set, the next listing throws this instead of answering.
  Object? failNext;

  /// When set, listings wait on this before answering.
  Completer<void>? gate;

  _FakeFolders({required this.tree, required this.start, this.lockedRoot});

  @override
  Future<ServerFolderListing> list([String? path]) async {
    requests.add(path);
    final pending = gate;
    if (pending != null) await pending.future;
    final failure = failNext;
    if (failure != null) {
      failNext = null;
      throw failure;
    }
    final target = path ?? start;
    final children = tree[target];
    if (children == null) throw const DashboardHttpException(404);
    String? parent;
    if (target != '/' && target != lockedRoot) {
      final cut = target.lastIndexOf('/');
      parent = cut <= 0 ? '/' : target.substring(0, cut);
    }
    return ServerFolderListing(
      path: target,
      parent: parent,
      lockedRoot: lockedRoot,
      directories: [
        for (final name in children)
          ServerFolderEntry(
            name: name,
            path: target == '/' ? '/$name' : '$target/$name',
          ),
      ],
    );
  }
}

_FakeFolders _home({String? lockedRoot}) => _FakeFolders(
  start: '/home/tester',
  lockedRoot: lockedRoot,
  tree: {
    '/': ['home'],
    '/home': ['tester'],
    '/home/tester': ['Code', 'Documents'],
    '/home/tester/Code': ['hermes'],
    '/home/tester/Code/hermes': [],
    '/home/tester/Documents': [],
  },
);

/// Pumps a launcher that opens the picker and records what it returned.
Future<List<String?>> _openPicker(
  WidgetTester tester,
  ServerFolderSource source,
) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final results = <String?>[];
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: hermesTheme(Brightness.dark),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => results.add(
              await showServerFolderPicker(context, source: source),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pump();
  return results;
}

String _currentPath(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const Key('folder-picker-current-path')))
    .data!;

bool _upEnabled(WidgetTester tester) =>
    tester
        .widget<IconButton>(find.byKey(const Key('folder-picker-up')))
        .onPressed !=
    null;

void main() {
  group('ServerFolderPicker', () {
    testWidgets('shows a skeleton, then the starting directory', (
      tester,
    ) async {
      final folders = _home()..gate = Completer<void>();
      await _openPicker(tester, folders);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(LoadingSkeleton), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('folder-picker-use')))
            .onPressed,
        isNull,
      );

      folders.gate!.complete();
      folders.gate = null;
      await tester.pumpAndSettle();

      expect(folders.requests, [null]);
      expect(_currentPath(tester), '/home/tester');
      expect(find.text('Code'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
    });

    testWidgets('navigates into a folder and returns it', (tester) async {
      final folders = _home();
      final results = await _openPicker(tester, folders);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Code'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('hermes'));
      await tester.pumpAndSettle();

      expect(_currentPath(tester), '/home/tester/Code/hermes');
      expect(find.text('No folders here'), findsOneWidget);

      await tester.tap(find.byKey(const Key('folder-picker-use')));
      await tester.pumpAndSettle();

      expect(results, ['/home/tester/Code/hermes']);
      expect(find.byType(ServerFolderPicker), findsNothing);
    });

    testWidgets('goes up, and jumps through the breadcrumbs', (tester) async {
      final folders = _home();
      await _openPicker(tester, folders);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('folder-picker-up')));
      await tester.pumpAndSettle();
      expect(_currentPath(tester), '/home');

      await tester.tap(find.text('tester'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Code'));
      await tester.pumpAndSettle();
      expect(_currentPath(tester), '/home/tester/Code');

      await tester.tap(find.byKey(const Key('folder-crumb-/home')));
      await tester.pumpAndSettle();
      expect(_currentPath(tester), '/home');

      await tester.tap(find.byKey(const Key('folder-crumb-/')));
      await tester.pumpAndSettle();
      expect(_currentPath(tester), '/');
      expect(_upEnabled(tester), isFalse);
    });

    testWidgets('never leaves the locked root', (tester) async {
      final folders = _home(lockedRoot: '/home/tester');
      await _openPicker(tester, folders);
      await tester.pumpAndSettle();

      // At the root: no way up, and no crumb for anything above it.
      expect(_upEnabled(tester), isFalse);
      expect(find.byKey(const Key('folder-crumb-/')), findsNothing);
      expect(find.byKey(const Key('folder-crumb-/home')), findsNothing);

      await tester.tap(find.text('Code'));
      await tester.pumpAndSettle();
      expect(_upEnabled(tester), isTrue);
      expect(find.byKey(const Key('folder-crumb-/home/tester')), findsOne);
      expect(find.byKey(const Key('folder-crumb-/home')), findsNothing);

      await tester.tap(find.byKey(const Key('folder-picker-up')));
      await tester.pumpAndSettle();
      expect(_currentPath(tester), '/home/tester');
      expect(_upEnabled(tester), isFalse);
      expect(folders.requests, isNot(contains('/home')));
      expect(folders.requests, isNot(contains('/')));
    });

    testWidgets('shows an error with a retry that reloads', (tester) async {
      final folders = _home()..failNext = const DashboardHttpException(500);
      await _openPicker(tester, folders);
      await tester.pumpAndSettle();

      expect(find.text('Could not load folders'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('folder-picker-use')))
            .onPressed,
        isNull,
      );

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Could not load folders'), findsNothing);
      expect(_currentPath(tester), '/home/tester');
    });

    testWidgets('closing returns nothing', (tester) async {
      final results = await _openPicker(tester, _home());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(HermesIcons.close));
      await tester.pumpAndSettle();

      expect(results, [null]);
    });
  });

  group('DashboardFolderSource', () {
    DashboardFolderSource source(
      Map<String, dynamic> body,
      List<Uri> requests,
    ) => DashboardFolderSource(
      DashboardClient(
        host: 'localhost',
        port: 9119,
        proxied: true,
        httpClient: MockClient((request) async {
          requests.add(request.url);
          return http.Response(jsonEncode(body), 200);
        }),
      ),
    );

    test('hidden folders sort after visible ones', () async {
      final listing = await source({
        'path': '/home/tester',
        'parent': '/home',
        'entries': [
          {'name': '.aws', 'path': '/home/tester/.aws', 'is_directory': true},
          {'name': 'Zed', 'path': '/home/tester/Zed', 'is_directory': true},
          {
            'name': '.agents',
            'path': '/home/tester/.agents',
            'is_directory': true,
          },
          {'name': 'code', 'path': '/home/tester/code', 'is_directory': true},
        ],
      }, <Uri>[]).list();

      expect(listing.directories.map((d) => d.name), [
        'code',
        'Zed',
        '.agents',
        '.aws',
      ]);
    });

    test('lists only directories, sorted, from GET /api/files', () async {
      final requests = <Uri>[];
      final listing = await source({
        'path': '/home/tester',
        'parent': '/home',
        'locked_root': null,
        'entries': [
          {
            'name': 'notes.txt',
            'path': '/home/tester/notes.txt',
            'is_directory': false,
          },
          {'name': 'docs', 'path': '/home/tester/docs', 'is_directory': true},
          {'name': 'Code', 'path': '/home/tester/Code', 'is_directory': true},
        ],
      }, requests).list();

      expect(requests.single.path, '/api/files');
      expect(requests.single.queryParameters.containsKey('path'), isFalse);
      expect(listing.path, '/home/tester');
      expect(listing.parent, '/home');
      expect(listing.lockedRoot, isNull);
      expect(listing.directories.map((d) => d.name), ['Code', 'docs']);
      expect(listing.directories.first.path, '/home/tester/Code');
    });

    test(
      'passes the requested path and drops a parent at the locked root',
      () async {
        final requests = <Uri>[];
        final listing = await source({
          'path': '/opt/data',
          'parent': '/opt',
          'locked_root': '/opt/data',
          'entries': <dynamic>[],
        }, requests).list('/opt/data');

        expect(requests.single.queryParameters['path'], '/opt/data');
        expect(listing.lockedRoot, '/opt/data');
        expect(listing.parent, isNull);
      },
    );
  });

  test('serverFolderName takes the last path segment', () {
    expect(serverFolderName('/srv/code/app'), 'app');
    expect(serverFolderName('/srv/code/app/'), 'app');
    expect(serverFolderName('/'), '');
  });

  test('isWithinServerFolder does not match sibling prefixes', () {
    expect(isWithinServerFolder('/opt/data', '/opt/data'), isTrue);
    expect(isWithinServerFolder('/opt/data/x', '/opt/data'), isTrue);
    expect(isWithinServerFolder('/opt/database', '/opt/data'), isFalse);
    expect(isWithinServerFolder('/opt', '/opt/data'), isFalse);
  });
}
