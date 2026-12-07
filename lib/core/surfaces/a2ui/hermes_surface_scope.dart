import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../surface_layout_memory.dart';
import '../surface_renderer.dart' show SurfaceFileRefBuilder;

/// What the card around an A2UI surface tells the Hermes components inside
/// it. The catalog is shared by every surface, so anything per surface
/// reaches a component builder through this.
class HermesSurfaceScope extends InheritedWidget {
  const HermesSurfaceScope({
    required super.child,
    this.actionsEnabled = true,
    this.readOnly = false,
    this.inert = false,
    this.framed = false,
    this.trustedImageOrigins = const {},
    this.fileRefBuilder,
    this.surfaceId,
    this.revision = 0,
    this.layouts,
    this.expanded = false,
    super.key,
  });

  /// Controls that send an action to the gateway can be pressed. False while
  /// an action is being sent or its reply is awaited, and once the surface
  /// takes no more actions.
  final bool actionsEnabled;

  /// Inputs show their values but cannot be changed: the surface is a record
  /// of what was submitted, or its form was closed.
  final bool readOnly;

  /// The surface is still streaming: every control is disabled until it
  /// commits (surface-streaming SS8).
  final bool inert;

  /// The surface sits inside the chat card's own container: the root
  /// `Card` of the payload draws no second one.
  final bool framed;

  /// Origins a basic `Image` may load from when the surface is drawn.
  final Set<String> trustedImageOrigins;

  /// Opens a file a `FileRef` names. `null` when the chat offers no way to.
  final SurfaceFileRefBuilder? fileRefBuilder;

  /// The surface drawn, and its revision: what [layouts] keys on.
  final String? surfaceId;
  final int revision;

  /// Where this surface's parts were placed in earlier revisions. `null`
  /// when nothing is kept: each draw is laid out from scratch.
  final SurfaceLayoutMemory? layouts;

  /// The surface is drawn in the expanded view, not inline in the chat.
  /// Inline, row text is held to one line so a changing wrap never changes
  /// the card's height (transcript-placement-and-streaming P5); expanded, it
  /// is shown in full.
  final bool expanded;

  /// The most lines a row's text takes in [context]: one inline, all of
  /// them in the expanded view.
  static int? rowTextLines(BuildContext context) =>
      (maybeOf(context)?.expanded ?? false) ? null : 1;

  /// How a row's text that does not fit ends: an ellipsis inline. Expanded
  /// it wraps; an ellipsis there would cut it after its first line.
  static TextOverflow? rowTextOverflow(BuildContext context) =>
      (maybeOf(context)?.expanded ?? false) ? null : TextOverflow.ellipsis;

  static HermesSurfaceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HermesSurfaceScope>();

  /// Whether event actions can be sent from [context].
  static bool actionsEnabledOf(BuildContext context) =>
      maybeOf(context)?.actionsEnabled ?? true;

  static bool readOnlyOf(BuildContext context) =>
      maybeOf(context)?.readOnly ?? false;

  static bool inertOf(BuildContext context) => maybeOf(context)?.inert ?? false;

  @override
  bool updateShouldNotify(HermesSurfaceScope oldWidget) =>
      actionsEnabled != oldWidget.actionsEnabled ||
      readOnly != oldWidget.readOnly ||
      inert != oldWidget.inert ||
      framed != oldWidget.framed ||
      !setEquals(trustedImageOrigins, oldWidget.trustedImageOrigins) ||
      fileRefBuilder != oldWidget.fileRefBuilder ||
      surfaceId != oldWidget.surfaceId ||
      revision != oldWidget.revision ||
      layouts != oldWidget.layouts ||
      expanded != oldWidget.expanded;
}
