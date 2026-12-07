import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/chat_visual_scope.dart';
import 'package:hermes_android/core/artifacts/design_artifact.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/surfaces/surface_file_ref.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

// Fixture revision files following design D4 (owner decision R13: UI work
// on fixtures). These do not exercise Open Design or the gateway helper.
const _root = '/h/.hermes/artifacts/design/proj-1/brief';
String _path(int n) => '$_root/q3-briefing.r$n.html';

List<int> _html(int n, {String? metaN, String title = 'Q3 briefing'}) =>
    utf8.encode(
      '<html><head><meta name="hermes-artifact" content="project=proj-1;'
      'artifact=brief;revision=od$n;n=${metaN ?? n};title=$title"></head>'
      '<body><h1>Headline $n</h1></body></html>',
    );

class _Files implements RemoteFilesDataSource {
  _Files(this.files);
  final Map<String, List<int>> files;
  final List<String> requested = [];

  @override
  Future<RemoteDirectory> defaultDirectory() async =>
      throw UnimplementedError();

  @override
  Future<List<RemoteFileEntry>> listDirectory(String path) async =>
      throw UnimplementedError();

  @override
  Future<RemoteTextPreview> readText(String path) async =>
      throw UnimplementedError();

  @override
  Future<RemoteFileDownload> download(String path) async {
    requested.add(path);
    final bytes = files[path];
    if (bytes == null) throw Exception('offline');
    return RemoteFileDownload(filename: path.split('/').last, bytes: bytes);
  }
}

class _ScopeLog {
  final List<(MediaTagRef, DesignArtifactRef?)> opened = [];
  final List<DesignArtifactRef> revisions = [];
}

Future<_ScopeLog> _pump(
  WidgetTester tester, {
  required List<String> transcriptPaths,
  required List<String> cards,
  required _Files files,
  double textScale = 1,
  bool surfaceFile = false,
}) async {
  final log = _ScopeLog();
  final history = DesignArtifactHistory(
    transcriptPaths.map(DesignArtifactRef.fromPath).nonNulls,
  );
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: hermesTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ChatVisualScope(
          history: history,
          registry: VisibleSubjectRegistry(),
          openFullView: (ref, design, _) => log.opened.add((ref, design)),
          openRevision: log.revisions.add,
          previewBuilder: (bytes) => SizedBox(
            key: const Key('preview-stub'),
            child: Text(utf8.decode(bytes).contains('Headline') ? 'doc' : ''),
          ),
          child: ListView(
            children: [
              for (final path in cards)
                SizedBox(
                  width: 360,
                  child: surfaceFile
                      ? Builder(
                          builder: (context) => mediaFileRefBuilder(
                            () => files,
                          )(context, path, 'artifact', 'Worker preview')!,
                        )
                      : MediaArtifactCard(
                          key: ValueKey(path),
                          ref: MediaTagRef(path: path),
                          filesClient: () => files,
                          allowPreview: true,
                        ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return log;
}

/// The posters shown inline (the transcript holds no live view, W1).
final Finder _posters = find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('media-card-poster-'),
);

void main() {
  testWidgets('a published worker file opens the exact revision in chat', (
    tester,
  ) async {
    final files = _Files({_path(2): _html(2)});
    final log = await _pump(
      tester,
      transcriptPaths: [_path(1), _path(2)],
      cards: [_path(2)],
      files: files,
      surfaceFile: true,
    );
    expect(files.requested, [_path(2)]);
    expect(_posters, findsOneWidget);
    expect(find.text('Revision 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('media-card-maximize')));
    await tester.pumpAndSettle();
    expect(log.opened.single.$1.path, _path(2));
    expect(log.opened.single.$2?.n, 2);
  });

  testWidgets('head revision shows its preview inline with no tap (D12)', (
    tester,
  ) async {
    final files = _Files({_path(1): _html(1)});
    await _pump(
      tester,
      transcriptPaths: [_path(1)],
      cards: [_path(1)],
      files: files,
    );
    expect(_posters, findsOneWidget);
    expect(find.text('Revision 1'), findsOneWidget);
    expect(find.byKey(const Key('media-card-superseded')), findsNothing);
    expect(find.text('Q3 briefing'), findsOneWidget);
  });

  testWidgets('r1 is superseded once r2 exists; r2 is the head (D6)', (
    tester,
  ) async {
    final files = _Files({_path(1): _html(1), _path(2): _html(2)});
    await _pump(
      tester,
      transcriptPaths: [_path(1), _path(2)],
      cards: [_path(1), _path(2)],
      files: files,
    );
    final r1 = find.byKey(Key('media-card-revision-${_path(1)}'));
    final r2 = find.byKey(Key('media-card-revision-${_path(2)}'));
    expect(
      find.descendant(of: r1, matching: find.text('Superseded')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: r2, matching: find.text('Superseded')),
      findsNothing,
    );
    // Earlier revision keeps its poster (R7 default).
    expect(_posters, findsNWidgets(2));
  });

  testWidgets('r3 based on r1 makes r2 superseded', (tester) async {
    final files = _Files({
      _path(1): _html(1),
      _path(2): _html(2),
      _path(3): _html(3),
    });
    await _pump(
      tester,
      transcriptPaths: [_path(1), _path(2), _path(3)],
      cards: [_path(2)],
      files: files,
    );
    expect(find.text('Superseded'), findsOneWidget);
  });

  testWidgets('meta disagreeing with the path gives an ordinary card', (
    tester,
  ) async {
    final files = _Files({_path(2): _html(2, metaN: '1')});
    await _pump(
      tester,
      transcriptPaths: [_path(1), _path(2)],
      cards: [_path(2)],
      files: files,
    );
    expect(find.byKey(const Key('media-card-revision-label')), findsNothing);
    expect(_posters, findsOneWidget);
  });

  testWidgets('offline with r1 never downloaded: number, superseded and '
      'siblings still correct (D6)', (tester) async {
    final files = _Files({}); // every fetch fails
    final log = await _pump(
      tester,
      transcriptPaths: [_path(1), _path(2)],
      cards: [_path(1)],
      files: files,
    );
    expect(find.text('Revision 1'), findsOneWidget);
    expect(find.text('Superseded'), findsOneWidget);
    // The existing unavailable state, never another revision's content.
    expect(_posters, findsNothing);
    expect(find.textContaining('offline'), findsOneWidget);

    await tester.longPress(find.byKey(Key('media-card-${_path(1)}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('media-card-menu-revisions')), findsOneWidget);
    expect(find.byKey(const Key('media-card-menu-revision-2')), findsOneWidget);
    await tester.tap(find.byKey(const Key('media-card-menu-revision-2')));
    await tester.pumpAndSettle();
    expect(log.revisions.single.n, 2);
  });

  testWidgets('actions sheet lists sibling revisions on a superseded card', (
    tester,
  ) async {
    final files = _Files({_path(1): _html(1), _path(2): _html(2)});
    await _pump(
      tester,
      transcriptPaths: [_path(1), _path(2)],
      cards: [_path(1)],
      files: files,
    );
    await tester.longPress(_posters.first);
    await tester.pumpAndSettle();
    expect(find.text('Latest'), findsOneWidget);
    expect(find.text('Shown'), findsOneWidget);
    expect(find.byKey(const Key('media-card-menu-download')), findsOneWidget);
  });

  testWidgets('Expand opens the chat full view with the revision (D11)', (
    tester,
  ) async {
    final files = _Files({_path(1): _html(1)});
    final log = await _pump(
      tester,
      transcriptPaths: [_path(1)],
      cards: [_path(1)],
      files: files,
    );
    await tester.tap(find.byKey(const Key('media-card-maximize')));
    await tester.pumpAndSettle();
    expect(log.opened.single.$2?.n, 1);
    // No dialog of its own: the chat hosts full view.
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('TalkBack announces title, revision and superseded', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final files = _Files({_path(1): _html(1), _path(2): _html(2)});
    await _pump(
      tester,
      transcriptPaths: [_path(1), _path(2)],
      cards: [_path(1)],
      files: files,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'Q3 briefing, revision 1, superseded')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('200% text scale keeps the caption readable', (tester) async {
    final files = _Files({_path(1): _html(1), _path(2): _html(2)});
    await _pump(
      tester,
      transcriptPaths: [_path(1), _path(2)],
      cards: [_path(1)],
      files: files,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Superseded'), findsOneWidget);
    expect(find.text('Revision 1'), findsOneWidget);
  });

  testWidgets('outside a chat the card behaves as before', (tester) async {
    final files = _Files({_path(1): _html(1)});
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MediaArtifactCard(
            ref: MediaTagRef(path: _path(1)),
            filesClient: () => files,
            allowPreview: true,
            previewBuilder: (_) => const SizedBox(key: Key('preview-stub')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Path identity still labels the revision; no history means head.
    expect(find.text('Revision 1'), findsOneWidget);
    expect(find.text('Superseded'), findsNothing);
  });
}
