import '../models/gemini_routes.dart';
import 'connection_manager.dart';

/// The Gemini page's view of the gateway: the dashboard mirror of the
/// `gemini.*` methods (GR19), the way the Settings model card reads
/// `api/model/options`. Nothing sent or received here carries the key.
abstract class GeminiRoutesSource {
  Future<GeminiRoutes> getRoutes();

  /// Applies [changes] (a `gemini.routes.set` body) and returns both routes
  /// as stored. Throws [GeminiRoutesError] with the gateway's reason.
  Future<GeminiRoutes> setRoutes(Map<String, dynamic> changes);

  Future<GeminiKeyTestResult> testKey();
}

/// A change the gateway refused, with its own reason when it gave one.
class GeminiRoutesError implements Exception {
  const GeminiRoutesError(this.message);

  final String message;

  @override
  String toString() => message;
}

class DashboardGeminiRoutesSource implements GeminiRoutesSource {
  DashboardGeminiRoutesSource(this._dashboard);

  final DashboardClient _dashboard;

  @override
  Future<GeminiRoutes> getRoutes() async =>
      GeminiRoutes.fromJson(await _dashboard.apiGet('gemini/routes'));

  @override
  Future<GeminiRoutes> setRoutes(Map<String, dynamic> changes) async {
    try {
      return GeminiRoutes.fromJson(
        await _dashboard.apiPut('gemini/routes', body: changes),
      );
    } on DashboardHttpException catch (e) {
      throw GeminiRoutesError(e.detail ?? e.toString());
    }
  }

  @override
  Future<GeminiKeyTestResult> testKey() async =>
      GeminiKeyTestResult.fromJson(await _dashboard.apiPost('gemini/key/test'));
}
