import '../models/project_board.dart';
import 'capability_registry.dart';
import 'projects_gateway_client.dart' show GatewayRpcCall;
import 'ws_client.dart';

/// The connected Hermes predates the board's reads (`-32601`). Not a failure:
/// the board says it isn't available on this Hermes yet (hmy-cc3m).
class ProjectBoardUnsupported implements Exception {
  const ProjectBoardUnsupported(this.method);
  final String method;

  @override
  String toString() => 'ProjectBoardUnsupported($method)';
}

/// A read the gateway refused or failed, with its JSON-RPC code: 5062 no such
/// project, 5063 bad argument, 5064 read failure, 5065 no such issue or run.
class ProjectBoardError implements Exception {
  const ProjectBoardError(this.method, this.code, this.message);
  final String method;
  final int? code;
  final String message;

  bool get notFound => code == 5062 || code == 5065;

  @override
  String toString() => 'ProjectBoardError($method, $code): $message';
}

/// The project board's four read-only gateway reads. Each family is probed
/// once per connection: a method the gateway answered `-32601` for is never
/// asked again (through the shared [CapabilityRegistry]).
class ProjectBoardClient {
  ProjectBoardClient(this._call, {this.capabilities});

  static const _unknownMethod = -32601;
  final GatewayRpcCall _call;
  final CapabilityRegistry? capabilities;

  Future<ProjectBoard> board(String projectId) async => ProjectBoard.fromJson(
    await _request('projects.beads', {'id': projectId}),
  );

  Future<BeadDetail> issue(String projectId, String issueId) async =>
      BeadDetail.fromJson(
        await _request('projects.beads.issue', {
          'id': projectId,
          'issue_id': issueId,
        }),
      );

  /// Live runs on the project; an older Hermes without run reads gives
  /// [LiveRuns.empty] so the board still shows, just without live cards.
  Future<LiveRuns> live(String projectId) async {
    try {
      return LiveRuns.fromJson(
        await _request('epic_runs.live', {'id': projectId}),
      );
    } on ProjectBoardUnsupported {
      return LiveRuns.empty;
    }
  }

  Future<CardJourney> card(
    String projectId,
    String runId,
    String issueId,
  ) async => CardJourney.fromJson(
    await _request('epic_runs.card', {
      'id': projectId,
      'run_id': runId,
      'issue_id': issueId,
    }),
  );

  Future<Map<String, dynamic>> _request(
    String method,
    Map<String, dynamic> params,
  ) async {
    final caps = capabilities;
    if (caps != null && caps.isUnsupported(method)) {
      throw ProjectBoardUnsupported(method);
    }
    final Map<String, dynamic> response;
    try {
      response = await _call(method, params);
    } catch (error) {
      caps?.recordFailure(method, error);
      rethrow;
    }
    final error = response['error'];
    if (error != null) {
      final rpc = error is Map
          ? JsonRpcError.fromGateway(
              method,
              error,
              fallbackMessage: 'The board read failed',
            )
          : JsonRpcError(method, 'The board read failed');
      caps?.recordFailure(method, rpc);
      if (rpc.code == _unknownMethod) throw ProjectBoardUnsupported(method);
      throw ProjectBoardError(method, rpc.code, rpc.message);
    }
    caps?.recordSuccess(method);
    final result = response['result'];
    if (result is! Map) throw const FormatException('no result');
    return Map<String, dynamic>.from(result);
  }
}
