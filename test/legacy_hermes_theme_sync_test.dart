import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tools/gen_legacy_theme.dart' as gen;

void main() {
  test('legacy_hermes_theme.g.dart matches hermes_theme.dart', () {
    final expected = gen.generateLegacyTheme(
      File(gen.source).readAsStringSync(),
    );
    expect(
      File(gen.output).readAsStringSync(),
      expected,
      reason: 'Run: dart run tools/gen_legacy_theme.dart',
    );
  });
}
