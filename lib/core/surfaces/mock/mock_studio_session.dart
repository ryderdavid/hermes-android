import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import '../../trusted_host/trusted_host_controller.dart';
import '../../trusted_host/trusted_host_messages.dart';
import 'mock_wire.dart';

/// The bundled Studio page the workspace hosts (built in `web/mock_studio`).
const mockStudioPageAsset = 'assets/mock_studio/index.html';

/// A labelled part of the mock as the page reported it, for choosing a part
/// without pointing at it.
@immutable
class MockPart {
  const MockPart(this.mid, this.label);
  final String mid;
  final String label;
}

/// A part the owner tapped in Comment mode: its id, visible label and box in
/// the page's CSS pixels.
@immutable
class MockPick {
  const MockPick(this.mid, this.label, this.box, {this.frame});
  final String mid;
  final String label;
  final Rect box;

  /// The artboard frame it was tapped in; `null` in the single view.
  final MockFrame? frame;
}

/// A comment pin the page draws on its part (design MS7).
@immutable
class MockPin {
  const MockPin(this.n, this.mid, this.status, {this.frame});
  final int n;
  final String mid;

  /// `unsent`, `open` or `done`.
  final String status;

  /// The frame its comment was made on; the artboard draws it there.
  final MockFrame? frame;

  Map<String, dynamic> toWire() => {
    'n': n,
    'mid': mid,
    'status': status,
    'frame': ?frame?.toWire(),
  };
}

/// One live Studio page for one mock: sends the mock, the view, Comment
/// mode and the pins, and receives parts and picks. The page itself is the
/// chat's T1 host page, attached while the Studio is open ([attach]) and
/// handed back when it closes ([detach]); the session never destroys it.
/// Messages from the page that name another surface are dropped.
class MockStudioSession extends ChangeNotifier {
  MockStudioSession({
    required this.surfaceId,
    required MockPayload payload,
    required int revision,
    required MockView view,
  }) {
    _payload = payload;
    _revision = revision;
    _view = view;
  }

  final String surfaceId;
  late MockPayload _payload;
  late int _revision;
  late MockView _view;
  Map<String, String> _accent = const {};
  bool _reducedMotion = false;
  bool _commentMode = false;
  Map<String, dynamic>? _artboard;
  List<MockPin> _pins = const [];
  bool _ready = false;
  bool _disposed = false;
  TrustedHostController? _controller;
  StreamSubscription<TrustedHostMessage>? _sub;
  final StreamController<MockPick> _picks = StreamController.broadcast();

  List<MockPart> _parts = const [];

  /// The labelled parts shown in the current state, in document order.
  List<MockPart> get parts => _parts;

  /// The last error code the page reported, if any.
  String? get lastError => _lastError;
  String? _lastError;

  /// Messages dropped because they named another surface.
  int get droppedForOtherSurface => _droppedForOtherSurface;
  int _droppedForOtherSurface = 0;

  Stream<MockPick> get picks => _picks.stream;

  MockView get view => _view;
  int get revision => _revision;
  bool get ready => _ready;
  bool get commentMode => _commentMode;
  TrustedHostController? get controller => _controller;

  /// Starts talking to [controller]'s page. A page kept from an earlier
  /// Studio has said `ready` already and gets this mock at once.
  void attach(TrustedHostController controller) {
    detach();
    _controller = controller;
    _sub = controller.messages.listen(_onMessage);
    if (controller.ready) {
      _ready = true;
      _sendAll();
    }
  }

  /// Stops talking to the page; it stays the pool's.
  void detach() {
    unawaited(_sub?.cancel());
    _sub = null;
    _controller = null;
    _ready = false;
  }

  void _onMessage(TrustedHostMessage message) {
    if (_disposed) return;
    if (message.type != 'ready' && message.fields['surface_id'] != surfaceId) {
      // Typed messages only about this Studio's own mock (MS1 isolation).
      if (message.type != 'error') {
        _droppedForOtherSurface++;
        return;
      }
    }
    switch (message.type) {
      case 'ready':
        _ready = true;
        _sendAll();
        notifyListeners();
      case 'rendered':
        if (message.fields['revision'] != _revision) return;
        _parts = [
          for (final p in message.fields['parts'] as List)
            MockPart(p['mid'] as String, p['label'] as String),
        ];
        notifyListeners();
      case 'pick':
        // Only in Comment mode; with it off nothing is picked.
        if (!_commentMode) return;
        final box = message.fields['box'] as Map;
        _picks.add(
          MockPick(
            message.fields['mid'] as String,
            message.fields['label'] as String,
            Rect.fromLTWH(
              (box['x'] as num).toDouble(),
              (box['y'] as num).toDouble(),
              (box['w'] as num).toDouble(),
              (box['h'] as num).toDouble(),
            ),
            frame: MockFrame.fromWire(message.fields['frame']),
          ),
        );
      case 'error':
        _lastError = message.fields['message'] as String;
        notifyListeners();
    }
  }

  /// A new revision of the mock.
  void update(MockPayload payload, int revision) {
    if (revision == _revision && identical(payload, _payload)) return;
    _payload = payload;
    _revision = revision;
    _sendRender();
  }

  /// The app's primary colours for the outline and pins (`#rrggbb`) and the
  /// reduced-motion setting. Sent with the next render.
  void setAppearance({
    required Map<String, String> accent,
    required bool reducedMotion,
  }) {
    if (mapEquals(accent, _accent) && reducedMotion == _reducedMotion) return;
    _accent = accent;
    _reducedMotion = reducedMotion;
    _sendRender();
  }

  void setView(MockView view) {
    if (view == _view) return;
    _view = view;
    _send({'type': 'view', ...view.toWire()});
  }

  void setCommentMode(bool on) {
    if (on == _commentMode) return;
    _commentMode = on;
    _send({'type': 'comment_mode', 'on': on});
    notifyListeners();
  }

  /// Outlines [mid], in [frame] when the artboard shows.
  void select(String? mid, {MockFrame? frame}) =>
      _send({'type': 'select', 'mid': mid, 'frame': ?frame?.toWire()});

  /// Whether the page shows the artboard (design MS8b).
  bool get artboard => _artboard?['on'] == true;

  /// Shows the artboard with one frame per [states] x [packs], captioned
  /// with [stateLabels] and [packLabels], or the single view when [on] is
  /// false.
  void setArtboard({
    required bool on,
    List<String> packs = const [],
    Map<String, String> stateLabels = const {},
    Map<String, String> packLabels = const {},
  }) {
    final message = <String, dynamic>{
      'type': 'artboard',
      'on': on,
      if (on) ...{
        'packs': packs,
        'states': [for (final s in MockState.values) s.name],
        'labels': {'states': stateLabels, 'packs': packLabels},
      },
    };
    if (_artboard == null && !on) return;
    if (_sameMessage(message, _artboard)) return;
    _artboard = message;
    _send(message);
  }

  static bool _sameMessage(Map<String, dynamic> a, Map<String, dynamic>? b) =>
      b != null && jsonEncode(a) == jsonEncode(b);

  void setPins(List<MockPin> pins) {
    _pins = pins;
    _sendPins();
  }

  void _sendPins() => _send({
    'type': 'pins',
    'pins': [for (final p in _pins) p.toWire()],
  });

  /// Everything the page shows, after `ready` or on attaching a kept page.
  void _sendAll() {
    _sendRender();
    _send({'type': 'comment_mode', 'on': _commentMode});
    // Always said: a page kept from another Studio may show the artboard.
    _send(_artboard ?? const {'type': 'artboard', 'on': false});
    _sendPins();
  }

  void _sendRender() {
    final controller = _controller;
    if (!_ready || _disposed || controller == null) return;
    unawaited(
      controller.send({
        'type': 'render',
        'surface_id': surfaceId,
        'revision': _revision,
        'tree': _payload.tree,
        'rules': _payload.rules,
        'view': _view.toWire(),
        'accent': _accent,
        'reduced_motion': _reducedMotion,
      }),
    );
  }

  void _send(Map<String, dynamic> message) {
    final controller = _controller;
    if (!_ready || _disposed || controller == null) return;
    unawaited(controller.send({...message, 'surface_id': surfaceId}));
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    detach();
    unawaited(_picks.close());
    super.dispose();
  }
}
