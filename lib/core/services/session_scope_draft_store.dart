/// Durable local store for mobile draft project intent and idempotent creation
/// receipts, keyed by `(endpointDigest, profile, mobileSessionId)`.
///
/// Survives app force-close and restart so reopening a project chat recovers
/// its exact canonical stored session ID, project binding, and revision.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/session_scope.dart';

class SessionScopeDraftStore {
  static const _prefix = 'hermes.scope_draft.v1.';

  String _storageKey({
    required String endpointDigest,
    required String profile,
    required String mobileSessionId,
  }) => '$_prefix$endpointDigest|${profile.trim()}|$mobileSessionId';

  Future<void> save({
    required String endpointDigest,
    required String profile,
    required String mobileSessionId,
    required SessionScopeDraftIntent intent,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey(
        endpointDigest: endpointDigest,
        profile: profile,
        mobileSessionId: mobileSessionId,
      ),
      jsonEncode(intent.toJson()),
    );
  }

  Future<SessionScopeDraftIntent?> load({
    required String endpointDigest,
    required String profile,
    required String mobileSessionId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(
      _storageKey(
        endpointDigest: endpointDigest,
        profile: profile,
        mobileSessionId: mobileSessionId,
      ),
    );
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return SessionScopeDraftIntent.tryParse(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear({
    required String endpointDigest,
    required String profile,
    required String mobileSessionId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(
      _storageKey(
        endpointDigest: endpointDigest,
        profile: profile,
        mobileSessionId: mobileSessionId,
      ),
    );
  }
}
