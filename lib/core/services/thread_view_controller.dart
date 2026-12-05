import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/agent_thread.dart';
import '../models/model_run.dart';
import '../utils/thread_transcript.dart';
import 'agent_threads_controller.dart';
import 'thread_wire.dart';

/// Loads one page of a child session's stored transcript: [limit] rows,
/// [offset] rows back from the newest, each page in chronological order.
typedef ThreadHistoryPageLoader =
    Future<List<Map<String, dynamic>>> Function(
      String childSessionId, {
      required int limit,
      required int offset,
    });

/// Where the stored transcript of a finished thread stands.
enum ThreadHistoryStatus {
  /// Not requested: the thread is still running.
  idle,
  loading,
  loaded,

  /// Loaded, but not all of it: older rows could not be read.
  partial,

  /// Nothing could be loaded.
  unavailable,
}

/// What the live tail of a running thread last told the view.
///
/// Kept apart from the transcript so "the gateway has nothing for us" and
/// "the request failed" never read as "the thread has done nothing yet"
/// (hmy-sjz.5).
enum ThreadLiveStatus {
  /// No tail reply yet since the view started polling (or since a retry).
  waiting,

  /// The gateway sent the thread's live transcript.
  available,

  /// The gateway answered, but has no live transcript for this thread: the
  /// child's log is not open yet, or this connection may not read it.
  unavailable,

  /// The request failed: a dropped socket, a timeout or an RPC error.
  failed,
}

/// The content of one thread view.
///
/// While the thread runs and the view is visible, `subagent.tail` is polled
/// every [pollInterval] and again whenever a thread event reports a new
/// step. A tail that is unavailable or fails keeps what was shown, says so
/// through [liveStatus], and recovers on the next tick or [retryLive]. When
/// the thread ends the view switches to the child session's stored
/// transcript. If that cannot be read, or only partly, the view keeps what
/// it has and says so; it never becomes an error screen.
class ThreadViewController extends ChangeNotifier {
  ThreadViewController({
    required this.threads,
    required this.threadId,
    required this.loadHistory,
    this.pollInterval = const Duration(seconds: 2),
    this.pageSize = 200,
    this.maxPages = 5,
  }) {
    _lastState = thread?.state;
    _lastToolCount = thread?.toolCount ?? 0;
    threads.addListener(_onThreadsChanged);
  }

  final AgentThreadsController threads;
  final String threadId;
  final ThreadHistoryPageLoader? loadHistory;
  final Duration pollInterval;
  final int pageSize;
  final int maxPages;

  Timer? _timer;
  bool _visible = false;
  bool _disposed = false;
  bool _polling = false;
  bool _pollAgain = false;
  AgentThreadState? _lastState;
  int _lastToolCount = 0;
  String? _historySessionId;
  int _historyGeneration = 0;

  ThreadTranscript _live = ThreadTranscript.empty;
  bool _tailTruncated = false;
  ThreadLiveStatus _liveStatus = ThreadLiveStatus.waiting;
  ThreadTranscript _history = ThreadTranscript.empty;
  ThreadHistoryStatus _historyStatus = ThreadHistoryStatus.idle;

  /// Model runs `subagent.transcript` reported, read from the worker's
  /// stored tool results.
  List<ModelRun> _transcriptRuns = const [];

  AgentThread? get thread => threads.thread(threadId);

  /// The model CLI runs the thread made, from its events and roster rows and
  /// from its transcript, one per run, oldest first.
  List<ModelRun> get modelRuns =>
      ModelRun.merge(_transcriptRuns, thread?.modelRuns);

  /// The view is on screen and its thread has a live agent.
  bool get isLive => thread?.state.isLive ?? false;

  /// Whether the tail is being polled right now.
  bool get isPolling => _timer != null;

  ThreadHistoryStatus get historyStatus => _historyStatus;

  /// What the live tail last reported. Only meaningful while [isLive] and
  /// before stored history replaces the tail.
  ThreadLiveStatus get liveStatus => _liveStatus;

  /// The live tail no longer reaches back to the thread's first steps.
  bool get tailTruncated => _tailTruncated && !_showsHistory;

  bool get _showsHistory =>
      _historyStatus == ThreadHistoryStatus.loaded ||
      _historyStatus == ThreadHistoryStatus.partial;

  /// What to show: the stored transcript once it has loaded, the live tail
  /// until then.
  ThreadTranscript get transcript => _showsHistory ? _history : _live;

  /// The task the coordinator gave the thread.
  String? get task {
    final fromTranscript = transcript.task?.trim() ?? '';
    if (fromTranscript.isNotEmpty) return fromTranscript;
    final goal = thread?.goal.trim() ?? '';
    return goal.isEmpty ? null : goal;
  }

  /// Tells the controller whether its view is on screen. Polling only runs
  /// while it is.
  void setVisible(bool visible) {
    if (_visible == visible) return;
    _visible = visible;
    _sync();
  }

  void _onThreadsChanged() {
    final current = thread;
    final state = current?.state;
    final toolCount = current?.toolCount ?? 0;
    final stateChanged = state != _lastState;
    final stepped = toolCount != _lastToolCount;
    _lastState = state;
    _lastToolCount = toolCount;
    if (stateChanged) {
      _sync();
    } else if (stepped && _timer != null) {
      // An event reported a new step: do not wait for the next tick.
      unawaited(_poll());
    }
    _notify();
  }

  void _sync() {
    final live = isLive;
    if (_visible && live) {
      // A thread that runs again (a follow-up) leaves its old transcript.
      if (_historyStatus != ThreadHistoryStatus.idle) {
        _historyGeneration += 1;
        _historyStatus = ThreadHistoryStatus.idle;
        _history = ThreadTranscript.empty;
        _historySessionId = null;
        _live = ThreadTranscript.empty;
        _liveStatus = ThreadLiveStatus.waiting;
      }
      if (_timer == null) {
        _timer = Timer.periodic(pollInterval, (_) => unawaited(_poll()));
        unawaited(_poll());
      }
    } else {
      _timer?.cancel();
      _timer = null;
      final current = thread;
      if (_visible && current != null && current.state.isFinished) {
        unawaited(_loadHistory());
      }
    }
    _notify();
  }

  Future<void> _poll() async {
    if (_polling) {
      _pollAgain = true;
      return;
    }
    _polling = true;
    try {
      do {
        _pollAgain = false;
        if (threads.transcriptSupported) {
          final ThreadTranscriptSnapshot snapshot;
          try {
            snapshot = await threads.transcript(threadId);
          } catch (_) {
            if (!_disposed && _timer != null) {
              _setLiveStatus(ThreadLiveStatus.failed);
            }
            break;
          }
          if (_disposed || _timer == null) break;
          if (!snapshot.available) {
            _setLiveStatus(ThreadLiveStatus.unavailable);
            continue;
          }
          _tailTruncated = false;
          _liveStatus = ThreadLiveStatus.available;
          _transcriptRuns = ModelRun.merge(_transcriptRuns, snapshot.modelRuns);
          _live = ThreadTranscript.fromProjected(
            snapshot,
            fallbackTask: thread?.goal,
          );
          _notify();
          continue;
        }
        final ThreadTailSnapshot tail;
        try {
          tail = await threads.tail(threadId);
        } catch (_) {
          // A dropped socket or a thread that just ended. What was shown
          // stays; the next tick, a retry or the hand-over to stored history
          // covers it.
          if (!_disposed && _timer != null) {
            _setLiveStatus(ThreadLiveStatus.failed);
          }
          break;
        }
        if (_disposed || _timer == null) break;
        if (!tail.available) {
          _setLiveStatus(ThreadLiveStatus.unavailable);
          continue;
        }
        _tailTruncated = tail.truncated;
        _liveStatus = ThreadLiveStatus.available;
        _live = ThreadTranscript.fromTail(
          ThreadTailLine.parseAll(tail.text),
          fallbackTask: thread?.goal,
        );
        _notify();
      } while (_pollAgain && !_disposed && _timer != null);
    } finally {
      _polling = false;
    }
  }

  void _setLiveStatus(ThreadLiveStatus status) {
    if (_liveStatus == status) return;
    _liveStatus = status;
    _notify();
  }

  /// Asks for the live tail again now, after it was unavailable or failed.
  /// Polling continues on its own; this only skips the wait.
  Future<void> retryLive() {
    if (_disposed || _timer == null) return Future.value();
    _setLiveStatus(ThreadLiveStatus.waiting);
    return _poll();
  }

  /// Reads the stored transcript again, after a failed or partial load.
  Future<void> retryHistory() {
    _historySessionId = null;
    return _loadHistory();
  }

  Future<void> _loadHistory() async {
    // A gateway with the structured transcript gives the finished rows their
    // past-tense labels and steps; the raw stored rows are the fallback.
    if (threads.transcriptSupported && await _loadProjectedHistory()) return;
    final loader = loadHistory;
    final sessionId = thread?.childSessionId;
    if (loader == null || sessionId == null || sessionId.isEmpty) {
      if (_historyStatus != ThreadHistoryStatus.unavailable) {
        _historyStatus = ThreadHistoryStatus.unavailable;
        _notify();
      }
      return;
    }
    if (_historySessionId == sessionId &&
        _historyStatus != ThreadHistoryStatus.idle) {
      return;
    }
    _historySessionId = sessionId;
    final generation = ++_historyGeneration;
    _historyStatus = ThreadHistoryStatus.loading;
    _notify();

    final pages = <List<Map<String, dynamic>>>[];
    var offset = 0;
    var more = true;
    var failedPage = false;
    while (more && pages.length < maxPages) {
      try {
        final page = await loader(sessionId, limit: pageSize, offset: offset);
        if (_disposed || generation != _historyGeneration) return;
        pages.add(page);
        offset += page.length;
        more = page.length == pageSize;
      } catch (_) {
        if (_disposed || generation != _historyGeneration) return;
        failedPage = true;
        break;
      }
    }
    if (pages.isEmpty) {
      _historyStatus = ThreadHistoryStatus.unavailable;
      _notify();
      return;
    }
    // Pages run newest first; rows inside a page are chronological.
    final rows = pages.reversed.expand((page) => page).toList();
    _history = ThreadTranscript.fromHistory(rows);
    _historyStatus = failedPage || more
        ? ThreadHistoryStatus.partial
        : ThreadHistoryStatus.loaded;
    if (_history.isEmpty && _history.task == null && !_live.isEmpty) {
      // The stored session exists but holds nothing yet: the tail is the
      // better account.
      _historyStatus = ThreadHistoryStatus.unavailable;
    }
    _notify();
  }

  /// Reads a finished thread through `subagent.transcript`. False when the
  /// gateway could not serve it, so the stored rows are read instead.
  Future<bool> _loadProjectedHistory() async {
    final key = 'transcript:$threadId';
    if (_historySessionId == key &&
        _historyStatus != ThreadHistoryStatus.idle) {
      return true;
    }
    final generation = ++_historyGeneration;
    final ThreadTranscriptSnapshot snapshot;
    try {
      snapshot = await threads.transcript(threadId);
    } catch (_) {
      return false;
    }
    if (_disposed || generation != _historyGeneration) return true;
    _transcriptRuns = ModelRun.merge(_transcriptRuns, snapshot.modelRuns);
    if (!snapshot.available || snapshot.messages.isEmpty) return false;
    _historySessionId = key;
    _history = ThreadTranscript.fromProjected(
      snapshot,
      fallbackTask: thread?.goal,
    );
    _historyStatus = ThreadHistoryStatus.loaded;
    _notify();
    return true;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    threads.removeListener(_onThreadsChanged);
    super.dispose();
  }
}
