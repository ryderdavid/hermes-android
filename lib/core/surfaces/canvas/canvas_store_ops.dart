/// What the surface store does to a canvas envelope: apply a patch's
/// operations, and replace facts. Kept here so `surface_store.dart` only
/// gains two call sites.
library;

import '../surface_wire.dart';
import 'canvas_document.dart';

SurfaceEnvelope _rebuild(
  SurfaceEnvelope held, {
  required int revision,
  required Map<String, dynamic> payload,
  String? fallbackText,
  String? updatedAt,
  String? title,
}) => SurfaceEnvelope(
  schema: held.schema,
  surfaceId: held.surfaceId,
  name: held.name,
  renderer: held.renderer,
  rendererVersion: held.rendererVersion,
  catalogId: held.catalogId,
  revision: revision,
  title: title ?? held.title,
  fallbackText: fallbackText ?? held.fallbackText,
  status: held.status,
  actions: held.actions,
  payload: payload,
  messageId: held.messageId,
  createdAt: held.createdAt,
  updatedAt: updatedAt ?? held.updatedAt,
);

/// [held] after the operations of [patch], or `null` when they cannot be
/// applied to the copy held (the store then reads the surface again).
///
/// A patch from a gateway with `ui.canvas.patch_meta` says what else the
/// envelope changed: `updated_at` always, `title` and `fallback_text` when
/// the edit changed them (absent means "as before"). Those are used as
/// sent. A patch without `updated_at` is from a gateway that sends none of
/// the three (or is the app's own optimistic copy of an edit): then the
/// fallback is rewritten with the sentence the gateway writes after an
/// edit, and the edit time is the time the patch was applied here ([now],
/// UTC).
SurfaceEnvelope? canvasEnvelopeAfterPatch(
  SurfaceEnvelope held,
  SurfacePatchEvent patch, {
  DateTime Function() now = DateTime.now,
}) {
  final ops = patch.ops;
  final document = CanvasDocument.ofPayload(held.payload);
  if (ops == null || document == null) return null;
  if (patch.revision <= patch.baseRevision) return null;
  final CanvasDocument next;
  try {
    next = document.apply(ops).document;
  } on CanvasOpRefused {
    return null;
  }
  final title = patch.title ?? held.title;
  if (patch.updatedAt case final updatedAt?) {
    return _rebuild(
      held,
      revision: patch.revision,
      payload: {...?held.payload, 'document': next.json},
      title: title,
      fallbackText: patch.fallbackText,
      updatedAt: updatedAt,
    );
  }
  final stamp = now().toUtc();
  return _rebuild(
    held,
    revision: patch.revision,
    payload: {...?held.payload, 'document': next.json},
    title: title,
    fallbackText: patch.fallbackText ?? canvasSummary(title, next),
    updatedAt: DateTime.utc(
      stamp.year,
      stamp.month,
      stamp.day,
      stamp.hour,
      stamp.minute,
      stamp.second,
    ).toIso8601String().replaceFirst('.000Z', 'Z'),
  );
}

/// [held] with what a patch at the revision already held says about the
/// envelope (`updated_at`, `title`, `fallback_text`), or `null` when it
/// says nothing new. The app applies its own accepted edit before the
/// gateway's patch for it arrives; that patch then only brings these.
SurfaceEnvelope? canvasEnvelopeWithPatchMeta(
  SurfaceEnvelope held,
  SurfacePatchEvent patch,
) {
  final updatedAt = patch.updatedAt;
  final payload = held.payload;
  if (updatedAt == null || payload == null || patch.revision != held.revision) {
    return null;
  }
  final title = patch.title ?? held.title;
  final fallbackText = patch.fallbackText ?? held.fallbackText;
  if (updatedAt == held.updatedAt &&
      title == held.title &&
      fallbackText == held.fallbackText) {
    return null;
  }
  return _rebuild(
    held,
    revision: held.revision,
    payload: payload,
    title: title,
    fallbackText: fallbackText,
    updatedAt: updatedAt,
  );
}

/// [held] with the entries of [facts] replaced whole (never merged field by
/// field), or with exactly [facts] when [replaceAll]. `null` when [held] is
/// not a canvas.
SurfaceEnvelope? canvasEnvelopeWithFacts(
  SurfaceEnvelope held,
  Map<String, dynamic> facts, {
  bool replaceAll = false,
}) {
  final payload = held.payload;
  if (payload == null || payload['document'] is! Map) return null;
  return _rebuild(
    held,
    revision: held.revision,
    payload: {
      ...payload,
      'facts': {if (!replaceAll) ...canvasFactsOfPayload(payload), ...facts},
    },
  );
}
