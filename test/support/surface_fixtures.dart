import 'dart:convert';
import 'dart:io';

/// Reads one JSON fixture from `test/fixtures/ui_surfaces/`.
dynamic surfaceFixture(String name) =>
    jsonDecode(File('test/fixtures/ui_surfaces/$name').readAsStringSync());

Map<String, dynamic> surfaceFixtureMap(String name) =>
    Map<String, dynamic>.from(surfaceFixture(name) as Map);
