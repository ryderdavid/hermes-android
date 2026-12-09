import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:flutter/scheduler.dart';

import '../expressive/springs.dart';
import '../l10n/l10n.dart';
import '../surfaces/surface_follow_up.dart' show surfaceActionLabel;
import '../surfaces/surface_layout_memory.dart';
import '../surfaces/surface_renderer.dart';
import '../surfaces/surface_store.dart';
import '../surfaces/surface_wire.dart';
import '../surfaces/surfaces_preference.dart';
import '../theme/hermes_theme.dart';
import 'surface_error_scope.dart';
import 'surface_inspector.dart';
import 'surface_skeleton.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Why a surface shows its fallback text instead of being drawn.
enum SurfaceFallbackReason {
  /// The app has no renderer for this renderer id or version.
  unsupported,

  /// The renderer refused the payload, or threw while drawing it.
  failed,

  /// The surface was removed. Its text stays in the transcript.
  removed,

  /// The surface ended in the `error` status.
  error,

  /// The payload could not be read from the gateway.
  unavailable,

  /// The payload is being read. Not a failure: the text stands in until it
  /// arrives.
  loading,
}

/// One UI surface in the transcript: a title, the drawn surface or its
/// fallback text, and a small status line.
///
/// A surface is drawn only when its envelope has a payload, a renderer in
/// [registry] supports its renderer id and version, and its status is not
/// `removed` or `error`. In every other case, and whenever the renderer
/// fails, the card shows the title, the fallback text and a short note. A
/// renderer exception never leaves the card.
class SurfaceCard extends StatefulWidget {
  const SurfaceCard({
    required this.surfaceId,
    required this.title,
    required this.fallbackText,
    required this.status,
    required this.registry,
    this.envelope,
    this.loading = false,
    this.failure,
    this.onAction,
    this.localState,
    this.layouts,
    this.onOpenLink,
    this.notice,
    this.noticeIsError = false,
    this.busy = false,
    this.awaitingReply = false,
    this.statusReason,
    this.fileRefBuilder,
    this.trustedImageOrigins = const {},
    this.onRenderFailure,
    this.onExpand,
    this.maxPayloadBytes = SurfaceClientCapabilities.maxPayloadBytes,
    this.sizeHint,
    this.streamHasControls = false,
    super.key,
  });

  /// A card for [entry] as the store holds it now.
  SurfaceCard.entry({
    required SurfaceEntry entry,
    required this.registry,
    this.onAction,
    this.localState,
    this.layouts,
    this.onOpenLink,
    this.notice,
    this.noticeIsError = false,
    this.busy = false,
    this.awaitingReply = false,
    this.fileRefBuilder,
    this.trustedImageOrigins = const {},
    this.onRenderFailure,
    this.onExpand,
    this.maxPayloadBytes = SurfaceClientCapabilities.maxPayloadBytes,
    super.key,
  }) : surfaceId = entry.surfaceId,
       title = entry.title,
       fallbackText = entry.fallbackText,
       status = entry.status,
       envelope = entry.envelope,
       loading = entry.loading,
       failure = entry.failure,
       statusReason = entry.statusReason,
       sizeHint = entry.envelope?.sizeHint,
       streamHasControls = false;

  final String surfaceId;
  final String title;
  final String fallbackText;
  final SurfaceStatus status;
  final SurfaceRendererRegistry registry;

  /// The envelope, when one is held. Its payload may still be missing.
  final SurfaceEnvelope? envelope;
  final bool loading;
  final SurfaceLoadFailure? failure;
  final SurfaceActionCallback? onAction;
  final SurfaceLocalState? localState;

  /// Where the surface's parts were placed in earlier revisions.
  final SurfaceLayoutMemory? layouts;
  final void Function(Uri url)? onOpenLink;

  /// Opens a file a surface refers to. `null`: a reference only displays.
  final SurfaceFileRefBuilder? fileRefBuilder;

  /// Origins an image may load from without the owner's tap.
  final Set<String> trustedImageOrigins;

  /// A brief inline message under the card, such as a refused action.
  final String? notice;
  final bool noticeIsError;

  /// Why the surface is in `error`, when the gateway said: `timeout` or
  /// `interrupted` for a form that ended with no answer.
  final String? statusReason;

  /// An action is being sent.
  final bool busy;

  /// An action was accepted and Hermes has not replied yet. The controls
  /// that send actions are disabled meanwhile.
  final bool awaitingReply;

  /// Told the reason code when the renderer fails, for the log.
  final void Function(String reason)? onRenderFailure;

  /// Opens the surface in a workspace. Offered only while the surface is
  /// drawn and its renderer is a [SurfaceWorkspaceRenderer].
  final VoidCallback? onExpand;

  /// The largest payload this card draws, in bytes of compact JSON: the
  /// limit the app advertised. A larger one shows the fallback.
  final int maxPayloadBytes;

  /// The room the surface takes before it is drawn (transcript-placement-
  /// and-streaming P4). While the payload is read it is shown as skeletons;
  /// while the surface streams its body never takes less. `null`: the card
  /// sizes to what it draws, as before.
  final SurfaceSizeHint? sizeHint;

  /// surface-streaming: the parts so far include a control, so the footer
  /// of a card still streaming says its controls work once it is finished.
  final bool streamHasControls;

  @override
  State<SurfaceCard> createState() => _SurfaceCardState();
}

class _SurfaceCardState extends State<SurfaceCard> {
  /// The revision the renderer failed at. A newer revision gets a new try.
  int? _failedRevision;

  /// surface-streaming: the provisional payload the renderer failed on. A
  /// failure while streaming never sticks to the committed snapshot of the
  /// same revision, and the next part gets a new try.
  Map<String, dynamic>? _failedStreamPayload;

  bool get _streaming => widget.status == SurfaceStatus.streaming;

  /// The reason code the renderer gave when it last failed, for the
  /// inspector.
  String? _failureCode;

  /// The payload last measured, and whether it was within the limit.
  Map<String, dynamic>? _measured;
  bool _withinLimit = true;

  bool _payloadWithinLimit(Map<String, dynamic> payload) {
    if (!identical(payload, _measured)) {
      _measured = payload;
      try {
        _withinLimit =
            utf8.encode(jsonEncode(payload)).length <= widget.maxPayloadBytes;
      } catch (_) {
        _withinLimit = false;
      }
    }
    return _withinLimit;
  }

  @override
  void didUpdateWidget(SurfaceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A failure belongs to its surface: another surface drawn in this place
    // gets its own try, even at the same revision number.
    if (oldWidget.surfaceId != widget.surfaceId) {
      _failedRevision = null;
      _failedStreamPayload = null;
      _failureCode = null;
    }
  }

  SurfaceRenderer? get _renderer {
    final envelope = widget.envelope;
    if (envelope == null) return null;
    return widget.registry.lookup(envelope.renderer, envelope.rendererVersion);
  }

  /// A form that ended with no answer (the turn was stopped, or it timed
  /// out). It stays drawn, read-only, with a note: it did not fail.
  ///
  /// Only a form ends in `error` (`ui_ask`, contract section 2), so an
  /// `error` surface whose payload is held is drawn as that closed form
  /// whether or not the app saw the event that closed it. The reason is
  /// shown when it is known: from that event, or from the envelope if the
  /// gateway stores it.
  bool get _closedForm =>
      widget.status == SurfaceStatus.error &&
      (widget.envelope?.hasPayload ?? false) &&
      _renderer != null;

  String? get _closeReason =>
      widget.statusReason ?? widget.envelope?.statusReason;

  /// What a form was answered with, once it has been.
  SurfaceAnswer? get _answer => widget.status == SurfaceStatus.answered
      ? SurfaceAnswer.ofPayload(widget.envelope?.payload)
      : null;

  SurfaceFallbackReason? get _fallbackReason {
    if (widget.status == SurfaceStatus.removed) {
      return SurfaceFallbackReason.removed;
    }
    if (widget.status == SurfaceStatus.error && !_closedForm) {
      return SurfaceFallbackReason.error;
    }
    final envelope = widget.envelope;
    if (envelope == null || !envelope.hasPayload) {
      // A row whose renderer this build does not have needs no read to say
      // so; otherwise the payload is on its way or could not be read.
      if (widget.loading) return SurfaceFallbackReason.loading;
      // Over the size the app accepts: not held, not drawn.
      if (widget.failure == SurfaceLoadFailure.tooLarge) {
        return SurfaceFallbackReason.failed;
      }
      if (widget.failure != null) return SurfaceFallbackReason.unavailable;
      return SurfaceFallbackReason.loading;
    }
    if (_renderer == null) return SurfaceFallbackReason.unsupported;
    if (_streaming) {
      // Provisional parts (surface-streaming): the store bounds their size,
      // and the fallback arrives with the commit. Parts the renderer cannot
      // draw yet leave the card drawing, not failed.
      return identical(_failedStreamPayload, envelope.payload)
          ? SurfaceFallbackReason.loading
          : null;
    }
    // The gateway refuses both; a client checks them all the same. A
    // surface with no text fallback is not drawn, and neither is a payload
    // over the limit the app advertised.
    if (envelope.fallbackText.trim().isEmpty ||
        !_payloadWithinLimit(envelope.payload!)) {
      return SurfaceFallbackReason.failed;
    }
    if (_failedRevision == envelope.revision) {
      return SurfaceFallbackReason.failed;
    }
    return null;
  }

  void _fail(String reason) {
    final revision = widget.envelope?.revision;
    if (!mounted || revision == null) return;
    final streamingPayload = _streaming ? widget.envelope?.payload : null;
    if (streamingPayload == null && _failedRevision == revision) return;
    if (streamingPayload != null &&
        identical(_failedStreamPayload, streamingPayload)) {
      return;
    }
    widget.onRenderFailure?.call(reason);
    void apply() {
      if (!mounted) return;
      setState(() {
        if (streamingPayload != null) {
          _failedStreamPayload = streamingPayload;
        } else {
          _failedRevision = revision;
          _failureCode = reason;
        }
      });
    }

    // A renderer may report while it is being built or laid out.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => apply());
      SchedulerBinding.instance.scheduleFrame();
    } else {
      apply();
    }
  }

  void _inspect(SurfaceFallbackReason? reason) {
    unawaited(
      showSurfaceInspector(
        context,
        SurfaceInspection(
          surfaceId: widget.surfaceId,
          title: widget.title,
          fallbackText: widget.fallbackText,
          status: widget.status,
          envelope: widget.envelope,
          fallbackReason: reason?.name,
          failureCode: reason == SurfaceFallbackReason.failed
              ? _failureCode
              : null,
        ),
      ),
    );
  }

  /// With reduced motion, a surface holds still as far as its theme can
  /// make it (see [surfaceStillTheme]).
  static Widget? _stillIfAsked(BuildContext context, Widget? body) {
    if (body == null ||
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return body;
    }
    return Theme(data: surfaceStillTheme(Theme.of(context)), child: body);
  }

  Widget? _buildBody(BuildContext context) {
    final envelope = widget.envelope!;
    final renderer = _renderer!;
    final closed = widget.status.isClosed;
    // surface-streaming SS8: nothing on a card still streaming responds,
    // and nothing typed into it is kept.
    final inert = _streaming;
    try {
      // Not keyed by revision: a patch must reach the mounted renderer, so
      // that what the owner typed stays.
      return SurfaceErrorScope(
        onError: () => _fail('build_exception'),
        child: renderer.build(
          context,
          SurfaceRenderRequest(
            envelope: envelope,
            onFailure: _fail,
            onAction: closed || inert || widget.busy || widget.awaitingReply
                ? null
                : widget.onAction,
            // A closed surface is a record: nothing typed into it is saved
            // or restored.
            localState: closed || inert ? null : widget.localState,
            layouts: widget.layouts,
            onOpenLink: widget.onOpenLink,
            fileRefBuilder: widget.fileRefBuilder,
            trustedImageOrigins: widget.trustedImageOrigins,
            actionsEnabled:
                !closed && !inert && !widget.busy && !widget.awaitingReply,
            inert: inert,
            // An answered or closed form is a record: its inputs show what
            // was entered and take no more.
            readOnly: widget.status == SurfaceStatus.answered || _closedForm,
            framed: true,
            onOpenWorkspace: surfaceOffersWorkspace(renderer, envelope)
                ? widget.onExpand
                : null,
          ),
        ),
      );
    } catch (_) {
      _fail('build_exception');
      return null;
    }
  }

  /// The body with the room [SurfaceCard.sizeHint] asks for: skeletons
  /// shaped like its parts while the payload is read, and a floor under the
  /// drawn surface while it streams, so the card does not grow as its parts
  /// fill in. Once drawn and settled the card takes its drawn height.
  Widget _reserved(SurfaceFallbackReason? reason, Widget body) {
    final hint = widget.sizeHint;
    if (hint != null && reason == SurfaceFallbackReason.loading) {
      return SurfaceSkeleton(hint: hint, label: widget.fallbackText);
    }
    if (reason != null) return body;
    // Always this shape around a drawn surface, so the renderer stays
    // mounted when the reservation ends.
    return SurfaceReservedBox(
      hint: hint,
      active: widget.status == SurfaceStatus.streaming,
      child: body,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final l10n = context.l10n;
    final title = widget.title.trim().isEmpty
        ? l10n.surface_untitled
        : widget.title.trim();

    var reason = _fallbackReason;
    final body = reason == null ? _buildBody(context) : null;
    if (reason == null && body == null) reason = SurfaceFallbackReason.failed;

    // The ready state has no caption (chat-header-redesign D8): the card
    // renders natively, with no ready-state caption under it.
    final (IconData, Color, String)? status = switch (reason) {
      SurfaceFallbackReason.unsupported => (
        HermesIcons.info,
        tokens.muted,
        l10n.surface_note_unsupported,
      ),
      SurfaceFallbackReason.failed => (
        HermesIcons.info,
        tokens.muted,
        l10n.surface_note_failed,
      ),
      SurfaceFallbackReason.removed => (
        HermesIcons.delete,
        tokens.muted,
        l10n.surface_note_removed,
      ),
      SurfaceFallbackReason.error => (
        HermesIcons.error,
        tokens.danger,
        l10n.surface_note_error,
      ),
      SurfaceFallbackReason.unavailable => (
        HermesIcons.cloudOff,
        tokens.muted,
        l10n.surface_note_unavailable,
      ),
      SurfaceFallbackReason.loading when _streaming => null,
      SurfaceFallbackReason.loading => (
        HermesIcons.hourglassEmpty,
        tokens.muted,
        l10n.surface_status_loading,
      ),
      null when _closedForm => (
        HermesIcons.block,
        theme.colorScheme.onSurfaceVariant,
        switch (_closeReason) {
          SurfaceCloseReason.timeout => l10n.surface_form_closed_timeout,
          SurfaceCloseReason.interrupted =>
            l10n.surface_form_closed_interrupted,
          _ => l10n.surface_form_closed,
        },
      ),
      // surface-streaming: a card still streaming says so in its footer.
      null => switch (widget.status) {
        SurfaceStatus.waiting => (
          HermesIcons.pauseCircle,
          tokens.blocked,
          l10n.surface_status_waiting,
        ),
        SurfaceStatus.answered => (
          HermesIcons.checkCircle,
          tokens.success,
          l10n.surface_status_answered,
        ),
        _ => null,
      },
    };

    final notice = widget.notice;
    final frameText = theme.textTheme.bodyLarge;
    return Semantics(
      container: true,
      label: title,
      child: Padding(
        key: ValueKey<String>('surface-card-${widget.surfaceId}'),
        padding: const EdgeInsets.fromLTRB(
          HermesSpacing.lg,
          HermesSpacing.xs,
          HermesSpacing.lg,
          HermesSpacing.sm,
        ),
        // On a wide pane a card keeps a readable measure and sits at the
        // start, like an assistant bubble.
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: surfaceCardMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // One container: the title is its header, the surface (or
                // its fallback text) its body.
                ValueListenableBuilder<bool>(
                  valueListenable: surfaceInspectorEnabled,
                  // The developer setting: a long-press opens the inspector.
                  builder: (context, inspectable, frame) => inspectable
                      ? GestureDetector(
                          key: const Key('surface-card-inspect'),
                          behavior: HitTestBehavior.translucent,
                          onLongPress: () => _inspect(reason),
                          child: frame,
                        )
                      : frame!,
                  child: Card(
                    key: const Key('surface-card-frame'),
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(HermesSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: ExcludeSemantics(
                                      child: Text(
                                        title,
                                        key: const Key('surface-card-title'),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ),
                                  if (reason == null &&
                                      widget.onExpand != null &&
                                      surfaceOffersWorkspace(
                                        _renderer,
                                        widget.envelope!,
                                      ))
                                    TextButton.icon(
                                      key: const Key('surface-card-expand'),
                                      onPressed: widget.onExpand,
                                      // Sized by the button: the M3 text
                                      // button icon is 18dp (Flutter's
                                      // generated _TextButtonDefaultsM3
                                      // iconSize; TextButtonTokens.IconSize).
                                      icon: const Icon(HermesIcons.openInFull),
                                      label: Text(l10n.surface_expand),
                                    ),
                                ],
                              ),
                              const SizedBox(height: HermesSpacing.md),
                              DefaultTextStyle.merge(
                                style: frameText,
                                child: _reserved(
                                  reason,
                                  _stillIfAsked(context, body) ??
                                      _FallbackBody(
                                        text: widget.fallbackText,
                                        struck:
                                            reason ==
                                            SurfaceFallbackReason.removed,
                                      ),
                                ),
                              ),
                              if (reason == null)
                                if (_answer case final answer?)
                                  _AnswerReceipt(
                                    envelope: widget.envelope!,
                                    answer: answer,
                                  ),
                              if (reason == null && !_streaming)
                                if (SurfaceSource.ofPayload(
                                      widget.envelope?.payload,
                                    )
                                    case final source?)
                                  SurfaceSourceChip(source: source),
                              if (_streaming &&
                                  (reason == null ||
                                      reason == SurfaceFallbackReason.loading))
                                SurfaceDrawingFooter(
                                  controls: widget.streamHasControls,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (status case (final icon, final color, final label)) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: HermesSpacing.xs,
                    ),
                    child: _StatusLine(
                      key: const Key('surface-card-status'),
                      icon: icon,
                      color: color,
                      label: label,
                    ),
                  ),
                ],
                if (notice != null && notice.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      HermesSpacing.xs,
                      4,
                      HermesSpacing.xs,
                      0,
                    ),
                    child: Semantics(
                      liveRegion: true,
                      child: _StatusLine(
                        key: const Key('surface-card-notice'),
                        icon: widget.noticeIsError
                            ? HermesIcons.error
                            : HermesIcons.checkCircle,
                        color: widget.noticeIsError
                            ? tokens.danger
                            : theme.colorScheme.primary,
                        label: notice,
                        strong: true,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The chip under a card Hermes drew from an MCP tool's result, naming the
/// server it came from (openspec `mcp-apps-host`, task 1.3). Styled as the
/// catalog 1.1 footer chip: an M3 assist chip that does nothing when tapped,
/// `labelSmall` in `onSurfaceVariant` on `surfaceContainerHigh`, fully
/// rounded. Unlike that chip it is read on its own, because it is the only
/// place the card says where its content came from.
class SurfaceSourceChip extends StatelessWidget {
  const SurfaceSourceChip({super.key, required this.source});

  final SurfaceSource source;

  static const chipKey = Key('surface-card-source');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = context.l10n.surface_source_mcp(source.label);
    return Padding(
      padding: const EdgeInsets.only(top: HermesSpacing.md),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          container: true,
          label: label,
          child: ExcludeSemantics(
            child: DecoratedBox(
              key: chipKey,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: const BorderRadius.all(
                  Radius.circular(HermesRadius.xxl),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HermesSpacing.md,
                  vertical: 6,
                ),
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What an answered form was submitted with, as one line under the form:
/// the words on the button that was pressed, then the submitted values.
class _AnswerReceipt extends StatelessWidget {
  const _AnswerReceipt({required this.envelope, required this.answer});

  final SurfaceEnvelope envelope;
  final SurfaceAnswer answer;

  static const _mostValues = 6;

  static Iterable<String> _values(Object? value, [String? key]) sync* {
    switch (value) {
      case final String text when text.trim().isNotEmpty:
        yield text.trim();
      case final num number:
        yield key == null ? '$number' : '$key: $number';
      // A ticked box is named by its key; an unticked one says nothing.
      case true when key != null:
        yield key;
      case final List<Object?> list:
        final parts = [for (final item in list) ..._values(item)];
        if (parts.isNotEmpty) yield parts.join(', ');
      case final Map<Object?, Object?> map:
        for (final entry in map.entries) {
          yield* _values(entry.value, '${entry.key}');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label =
        surfaceActionLabel(envelope, answer.action, answer.context) ??
        answer.action;
    final values = _values(answer.context).take(_mostValues).toList();
    final line = [label, ...values].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: HermesSpacing.md),
      child: Semantics(
        container: true,
        label: context.l10n.surface_answer_receipt(line),
        child: ExcludeSemantics(
          child: Container(
            key: const Key('surface-card-receipt'),
            padding: const EdgeInsets.symmetric(
              horizontal: HermesSpacing.md,
              vertical: HermesSpacing.sm,
            ),
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(HermesRadius.md),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Deviation (no M3 component for an answer receipt): 18dp,
                // the M3 size for an icon beside one label line (buttons,
                // chips); recorded in surface-guardrails-and-baseline
                // design.md.
                Icon(
                  HermesIcons.touchApp,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: HermesSpacing.sm),
                Expanded(
                  child: Text(
                    line,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The widest a surface card is drawn, in logical pixels.
const double surfaceCardMaxWidth = 560;

/// The footer of a card that is still streaming (surface-streaming, board 4):
/// a thin linear indicator over one line of Label Small in
/// `onSurfaceVariant`. It goes when the card commits. Plain text, never a
/// live region: a screen reader is told once that the card is arriving and
/// once that it is ready, not as parts arrive.
class SurfaceDrawingFooter extends StatelessWidget {
  const SurfaceDrawingFooter({this.controls = false, super.key});

  /// The parts so far include a control: the line says controls work once
  /// the card is finished.
  final bool controls;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Its own node: the line is not read as part of the body above it.
    return Semantics(
      container: true,
      child: Padding(
        key: const Key('surface-card-drawing'),
        padding: const EdgeInsets.only(top: HermesSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: HermesSpacing.xs,
          children: [
            // The line the card already used while streaming, moved into
            // the footer as board 4 draws it, at the M3 track thickness of
            // 4dp (MDC-Android `Widget.Material3.LinearProgressIndicator`
            // `trackThickness`; Flutter's M3 default). Reduced motion: still.
            ExcludeSemantics(
              child: LinearProgressIndicator(
                key: const Key('surface-card-progress'),
                value: still ? 0 : null,
              ),
            ),
            Text(
              controls
                  ? l10n.surface_stream_drawing_controls
                  : l10n.surface_stream_drawing,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fades a withdrawn provisional view out (surface-streaming SS4): opacity
/// on the effects default spring, which never overshoots (material-
/// expressive-design: effects springs for opacity). Under reduced motion it
/// goes at once. [onWithdrawn] is called when it is gone. While not
/// [withdrawing] the child is drawn as it is, and the tree keeps its shape.
class SurfaceWithdrawFade extends StatefulWidget {
  const SurfaceWithdrawFade({
    required this.withdrawing,
    required this.onWithdrawn,
    required this.child,
    super.key,
  });

  final bool withdrawing;
  final VoidCallback onWithdrawn;
  final Widget child;

  @override
  State<SurfaceWithdrawFade> createState() => _SurfaceWithdrawFadeState();
}

class _SurfaceWithdrawFadeState extends State<SurfaceWithdrawFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _opacity = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    // Mounted mid-withdrawal (scrolled back into view): it carries on.
    if (widget.withdrawing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.withdrawing) _start();
      });
    }
  }

  @override
  void didUpdateWidget(SurfaceWithdrawFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.withdrawing && !oldWidget.withdrawing) {
      _start();
    } else if (!widget.withdrawing && oldWidget.withdrawing) {
      _opacity
        ..stop()
        ..value = 1;
    }
  }

  void _start() {
    void done() {
      if (mounted && widget.withdrawing) widget.onWithdrawn();
    }

    // Called from a build: the store is told after the frame.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) => done());
      return;
    }
    _opacity
        .animateWith(
          SpringSimulation(
            HermesSprings.effectsDefault,
            _opacity.value,
            0,
            _opacity.velocity,
            snapToEnd: true,
          ),
        )
        .whenCompleteOrCancel(() {
          if (_opacity.value <= 0) done();
        });
  }

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _opacity,
    builder: (context, child) =>
        Opacity(opacity: _opacity.value.clamp(0.0, 1.0), child: child),
    child: widget.child,
  );
}

/// What is left where a card that never committed was withdrawn after a
/// failure (surface-streaming SS4, board 4): one small line. The model's
/// own text follows it in the transcript.
class SurfaceStreamFailedNote extends StatelessWidget {
  const SurfaceStreamFailedNote({required this.surfaceId, super.key});

  final String surfaceId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: ValueKey<String>('surface-stream-failed-$surfaceId'),
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg + HermesSpacing.xs,
        HermesSpacing.xs,
        HermesSpacing.lg,
        HermesSpacing.sm,
      ),
      child: _StatusLine(
        icon: HermesIcons.info,
        color: theme.colorScheme.onSurfaceVariant,
        label: context.l10n.surface_stream_failed,
      ),
    );
  }
}

/// The surface's plain-text fallback. Shown as text: markup in it is never
/// interpreted.
class _FallbackBody extends StatelessWidget {
  const _FallbackBody({required this.text, this.struck = false});

  final String text;
  final bool struck;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    return SizedBox(
      key: const Key('surface-card-fallback'),
      width: double.infinity,
      child: SelectableText(
        text,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: struck ? tokens.muted : null,
        ),
      ),
    );
  }
}

/// The small line under a card that says what state it is in.
class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.icon,
    required this.color,
    required this.label,
    this.strong = false,
    super.key,
  });

  final IconData icon;
  final Color color;
  final String label;

  /// Drawn a weight heavier: what the owner just did.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: strong ? FontWeight.w600 : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// [theme] for a surface drawn while the system asks for reduced motion
/// (`MediaQuery.disableAnimations`): every animation a theme can switch
/// off is off.
///
/// - No ink ripple (the splash is a growing circle).
/// - Buttons change state at once: their style animation has no duration.
/// - A slider has no overlay growing round its thumb, and no value
///   indicator sliding out.
/// - Check boxes, radios and switches have no state layer spreading from
///   them.
///
/// What a theme cannot reach stays with the framework: the thumb of a
/// `Slider` with divisions, a check mark being drawn and a switch thumb
/// sliding are run by animation controllers inside those widgets. Flutter
/// shortens them itself (to a twentieth) when the system setting is on; a
/// `MediaQuery` override alone, as in a test, does not. The pressed and
/// hover highlight of a button is a fade of fixed length, not a movement.
ThemeData surfaceStillTheme(ThemeData theme) {
  const none = ButtonStyle(animationDuration: Duration.zero);
  ButtonStyle still(ButtonStyle? style) =>
      (style ?? const ButtonStyle()).copyWith(animationDuration: Duration.zero);
  return theme.copyWith(
    splashFactory: NoSplash.splashFactory,
    filledButtonTheme: FilledButtonThemeData(
      style: still(theme.filledButtonTheme.style),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: still(theme.elevatedButtonTheme.style),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: still(theme.outlinedButtonTheme.style),
    ),
    textButtonTheme: TextButtonThemeData(
      style: still(theme.textButtonTheme.style),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: still(theme.iconButtonTheme.style),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: still(theme.segmentedButtonTheme.style),
      selectedIcon: theme.segmentedButtonTheme.selectedIcon,
    ),
    menuButtonTheme: MenuButtonThemeData(
      style: theme.menuButtonTheme.style?.merge(none) ?? none,
    ),
    sliderTheme: theme.sliderTheme.copyWith(
      overlayShape: SliderComponentShape.noOverlay,
      showValueIndicator: ShowValueIndicator.never,
    ),
    checkboxTheme: theme.checkboxTheme.copyWith(splashRadius: 0),
    radioTheme: theme.radioTheme.copyWith(splashRadius: 0),
    switchTheme: theme.switchTheme.copyWith(splashRadius: 0),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _NoTransitionsBuilder(),
        TargetPlatform.iOS: _NoTransitionsBuilder(),
      },
    ),
  );
}

class _NoTransitionsBuilder extends PageTransitionsBuilder {
  const _NoTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
