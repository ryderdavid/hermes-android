import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../surface_renderer.dart' show SurfaceFileRefBuilder;

/// What the card around an A2UI surface tells the Hermes components inside
/// it. The catalog is shared by every surface, so anything per surface
/// reaches a component builder through this.
class HermesSurfaceScope extends InheritedWidget {
  const HermesSurfaceScope({
    required super.child,
    this.actionsEnabled = true,
    this.readOnly = false,
    this.framed = false,
    this.trustedImageOrigins = const {},
    this.fileRefBuilder,
    super.key,
  });

  /// Controls that send an action to the gateway can be pressed. False while
  /// an action is being sent or its reply is awaited, and once the surface
  /// takes no more actions.
  final bool actionsEnabled;

  /// Inputs show their values but cannot be changed: the surface is a record
  /// of what was submitted, or its form was closed.
  final bool readOnly;

  /// The surface sits inside the chat card's own container: the root
  /// `Card` of the payload draws no second one.
  final bool framed;

  /// Origins a basic `Image` may load from when the surface is drawn.
  final Set<String> trustedImageOrigins;

  /// Opens a file a `FileRef` names. `null` when the chat offers no way to.
  final SurfaceFileRefBuilder? fileRefBuilder;

  static HermesSurfaceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HermesSurfaceScope>();

  /// Whether event actions can be sent from [context].
  static bool actionsEnabledOf(BuildContext context) =>
      maybeOf(context)?.actionsEnabled ?? true;

  static bool readOnlyOf(BuildContext context) =>
      maybeOf(context)?.readOnly ?? false;

  @override
  bool updateShouldNotify(HermesSurfaceScope oldWidget) =>
      actionsEnabled != oldWidget.actionsEnabled ||
      readOnly != oldWidget.readOnly ||
      framed != oldWidget.framed ||
      !setEquals(trustedImageOrigins, oldWidget.trustedImageOrigins) ||
      fileRefBuilder != oldWidget.fileRefBuilder;
}
