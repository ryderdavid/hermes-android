import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers Flutter's `flutter/platformviews` channel the way the Android
/// embedder does for texture-backed views, and records every platform view
/// created and disposed. Lets a widget test mount a real `AndroidView` (run
/// it with `debugDefaultTargetPlatformOverride = TargetPlatform.android`).
///
/// Each created view also gets its per-view method channel answered:
/// [viewCalls] records the calls Dart made on `<viewType>/<id>`.
class FakeAndroidPlatformViews {
  FakeAndroidPlatformViews(this.tester, {this.viewType}) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      _onPlatformViews,
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        null,
      );
      for (final id in _channels) {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          MethodChannel('$viewType/$id'),
          null,
        );
      }
    });
  }

  final WidgetTester tester;

  /// The view type whose per-view channel is answered, if any.
  final String? viewType;

  /// Ids of views created, in order.
  final List<int> created = [];

  /// Ids of views disposed, in order.
  final List<int> disposed = [];

  /// The creation params each view was created with, decoded.
  final Map<int, Object?> createParams = {};

  /// Calls made on each view's own channel, by view id.
  final Map<int, List<MethodCall>> viewCalls = {};

  /// What the per-view channel answers `load` with.
  bool loadResult = true;

  final List<int> _channels = [];

  /// Views created and not disposed.
  List<int> get live => [
    for (final id in created)
      if (!disposed.contains(id)) id,
  ];

  Future<Object?> _onPlatformViews(MethodCall call) async {
    switch (call.method) {
      case 'create':
        final args = call.arguments as Map<Object?, Object?>;
        final id = args['id']! as int;
        created.add(id);
        final params = args['params'];
        if (params is Uint8List) {
          createParams[id] = const StandardMessageCodec().decodeMessage(
            ByteData.sublistView(params),
          );
        }
        _answerViewChannel(id);
        // A texture id: the view is drawn through a texture (TLHC).
        return id;
      case 'resize':
        final args = call.arguments as Map<Object?, Object?>;
        return <String, Object?>{
          'width': args['width'],
          'height': args['height'],
        };
      case 'dispose':
        final args = call.arguments;
        disposed.add(args is Map ? args['id']! as int : args as int);
        return null;
      default:
        // offset, touch, setDirection, clearFocus: nothing to answer.
        return null;
    }
  }

  void _answerViewChannel(int id) {
    final type = viewType;
    if (type == null) return;
    _channels.add(id);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      MethodChannel('$type/$id'),
      (call) async {
        (viewCalls[id] ??= []).add(call);
        return switch (call.method) {
          'load' => loadResult,
          'send' => true,
          'release' => true,
          _ => null,
        };
      },
    );
  }
}
