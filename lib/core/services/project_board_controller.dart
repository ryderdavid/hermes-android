import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/project_board.dart';
import 'project_board_client.dart';

/// What the board can say about its data.
enum BoardLoad { loading, ready, noBeads, unsupported, failed }

/// The project board's state: the Beads issues, the live epic-run cards laid
/// over them, and how fresh both are (hmy-cc3m).
///
/// Refreshes every [interval] while the board is on screen ([setVisible]) and
/// a live card is showing; never in the background. A refresh that fails
/// keeps what is shown and records [staleSince]. A live reply with an older
/// cursor than the one shown is dropped, so a card never steps back a phase.
class ProjectBoardController extends ChangeNotifier {
  ProjectBoardController({
    required this.client,
    required this.projectId,
    this.interval = const Duration(seconds: 15),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ProjectBoardClient client;
  final String projectId;
  final Duration interval;
  final DateTime Function() _clock;

  BoardLoad _load = BoardLoad.loading;
  ProjectBoard? _board;
  LiveRuns _live = LiveRuns.empty;
  DateTime? _readAt;
  DateTime? _staleSince;
  String? _error;
  String? _runFilter;
  bool _visible = false;
  bool _busy = false;
  bool _disposed = false;
  Timer? _timer;

  BoardLoad get load => _load;
  ProjectBoard? get board => _board;
  LiveRuns get live => _live;

  /// When the shown board was read.
  DateTime? get readAt => _readAt;

  /// Set while the last refresh failed and an older board is still shown.
  DateTime? get staleSince => _staleSince;
  String? get error => _error;

  /// Show only this run's issues (null: every issue).
  String? get runFilter => _runFilter;

  LiveCard? cardFor(String issueId) {
    final card = _live.cards[issueId];
    if (card == null) return null;
    return card;
  }

  bool get hasLiveCards => _live.cards.values.any((c) => c.live);

  /// The issues to show in [column], filtered to [runFilter] when set.
  List<BeadRow> issues(BoardColumn column) {
    final board = _board;
    if (board == null) return const [];
    final rows = board.column(column);
    final run = _runFilter;
    if (run == null) return rows;
    return [
      for (final row in rows)
        if (_live.cards[row.id]?.runId == run) row,
    ];
  }

  void setRunFilter(String? runId) {
    if (_runFilter == runId) return;
    _runFilter = runId;
    _notify();
  }

  /// The board is on screen (true) or not; refreshing only runs while shown.
  void setVisible(bool visible) {
    _visible = visible;
    _schedule();
  }

  Future<void> refresh() async {
    if (_busy || _disposed) return;
    _busy = true;
    try {
      final results = await Future.wait<Object?>([
        _guard(() => client.board(projectId)),
        _guard(() => client.live(projectId)),
      ]);
      _applyBoard(results[0]);
      _applyLive(results[1]);
    } finally {
      _busy = false;
      _schedule();
      _notify();
    }
  }

  Future<Object?> _guard(Future<Object?> Function() read) async {
    try {
      return await read();
    } catch (error) {
      return error;
    }
  }

  void _applyBoard(Object? result) {
    if (result is ProjectBoard) {
      _board = result;
      _readAt = _clock();
      _staleSince = null;
      _error = null;
      _load = result.beadsPresent ? BoardLoad.ready : BoardLoad.noBeads;
      return;
    }
    if (result is ProjectBoardUnsupported) {
      _board = null;
      _load = BoardLoad.unsupported;
      return;
    }
    _error = result is ProjectBoardError ? result.message : null;
    if (_board != null) {
      _staleSince ??= _clock();
    } else {
      _load = BoardLoad.failed;
    }
  }

  void _applyLive(Object? result) {
    if (result is LiveRuns) {
      if (result.cursor >= _live.cursor) _live = result;
      if (_runFilter != null && !_live.runs.any((r) => r.runId == _runFilter)) {
        _runFilter = null;
      }
      return;
    }
    if (_board != null) _staleSince ??= _clock();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (_disposed || !_visible || !hasLiveCards) return;
    _timer = Timer(interval, refresh);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
