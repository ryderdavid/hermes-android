// Contract check: the app reads the gateway's own keys.list fixture
// (hermes-agent tests/fixtures/keys/list_example.json, copied here).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/key_slot.dart';

void main() {
  test('gateway keys.list fixture parses with every field the page uses', () {
    final json =
        jsonDecode(
              File('test/fixtures/keys/list_example.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final list = KeySlot.listFromJson(json);
    expect(list.slots, hasLength(6));
    final byId = {for (final s in list.slots) s.id: s};
    final fastmail = byId['MCP_FASTMAIL_API_KEY']!;
    expect(fastmail.status, KeyStatus.failing);
    expect(fastmail.errorCode, '401');
    expect(fastmail.needsAttention, isTrue);
    expect(byId['oauth:notion']!.status, KeyStatus.needsSignIn);
    expect(byId['ELEVENLABS_API_KEY']!.status, KeyStatus.setUntested);
    expect(byId['WEATHER_API_KEY']!.status, KeyStatus.missing);
    expect(byId['WEATHER_API_KEY']!.ownerKind, KeyOwnerKind.plugin);
    expect(byId['gemini.key_ref']!.ownerKind, KeyOwnerKind.provider);
    expect(byId['GH_PAT']!.ownerKind, KeyOwnerKind.mcp);
    expect(list.slots.every((s) => s.status != KeyStatus.unknown), isTrue);
  });
}
