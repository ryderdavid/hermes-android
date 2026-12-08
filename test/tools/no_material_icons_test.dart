import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every icon comes from `HermesIcons` (openspec phosphor-icons): no file in
/// `lib/` other than `hermes_icons.dart` may name a Material `Icons.` glyph.
/// Mirrors `tools/check_no_material_icons.sh`, so `flutter test` enforces it
/// too.
final _materialIcon = RegExp(r'(^|[^A-Za-z0-9_])Icons\.[a-zA-Z_]');
const _allowed = 'lib/core/theme/hermes_icons.dart';

/// `path:line: text` for each direct Material icon under [root].
List<String> materialIconUses(Directory root) {
  final hits = <String>[];
  for (final entity in root.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final path = entity.path.replaceAll(r'\', '/');
    if (path.endsWith(_allowed)) continue;
    final lines = entity.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      if (_materialIcon.hasMatch(lines[i])) {
        hits.add('$path:${i + 1}: ${lines[i].trim()}');
      }
    }
  }
  return hits;
}

void main() {
  test('lib/ names no Material icon outside HermesIcons', () {
    final hits = materialIconUses(Directory('lib'));
    expect(
      hits,
      isEmpty,
      reason: 'Use a HermesIcons name instead:\n${hits.join('\n')}',
    );
  });

  test('the check catches a direct Material icon', () {
    final dir = Directory.systemTemp.createTempSync('icons_check');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/a.dart').writeAsStringSync(
      "const a = Icon(Icons.home);\nconst b = CupertinoIcons.home;\n",
    );
    final hits = materialIconUses(dir);
    expect(hits, hasLength(1));
    expect(hits.single, contains('a.dart:1'));
  });
}
