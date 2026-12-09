import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/l10n.dart';
import '../../expressive/spring_widgets.dart';
import '../../services/remote_files_client.dart';
import '../../theme/hermes_theme.dart';
import '../../utils/media_tags.dart';
import '../../widgets/media_artifact_card.dart';
import 'canvas_binding.dart';
import 'canvas_document.dart';
import 'canvas_preview.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The chip above the composer for what is selected on a canvas:
/// "About: <label>, +2". It stays after the workspace is closed, until the
/// message it goes with is sent or the owner dismisses it.
///
/// The selection is sent with the next message as `surface_context`
/// (contract C9b) when the gateway advertises `ui.canvas.selection` (see
/// [ChatCanvasBinding.canAttachSelection]). When it cannot be sent the chip
/// says so when tapped, and nothing is attached to the message.
class CanvasSelectionChip extends StatefulWidget {
  const CanvasSelectionChip({required this.binding, super.key});

  final ChatCanvasBinding binding;

  @override
  State<CanvasSelectionChip> createState() => _CanvasSelectionChipState();
}

class _CanvasSelectionChipState extends State<CanvasSelectionChip> {
  bool _explain = false;

  @override
  Widget build(BuildContext context) {
    final binding = widget.binding;
    return ValueListenableBuilder<CanvasSelection?>(
      valueListenable: binding.selection,
      builder: (context, selection, _) {
        if (selection == null || selection.isEmpty) {
          return const SizedBox.shrink();
        }
        final l10n = context.l10n;
        final theme = Theme.of(context);
        final tokens = HermesTokens.of(context);
        final first = selection.labels.first.trim().isEmpty
            ? selection.ids.first
            : selection.labels.first.trim();
        final more = selection.ids.length - 1;
        final label = more > 0
            ? l10n.canvas_selection_chip_more('$more', first)
            : l10n.canvas_selection_chip(first);
        final attachable = binding.canAttachSelection;
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              HermesSpacing.lg,
              HermesSpacing.xs,
              HermesSpacing.lg,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                InputChip(
                  key: const Key('canvas-selection-chip'),
                  avatar: Icon(
                    attachable ? HermesIcons.gesture : HermesIcons.info,
                    size: 16,
                    color: attachable ? null : tokens.muted,
                  ),
                  label: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onPressed: attachable
                      ? null
                      : () => setState(() => _explain = !_explain),
                  deleteButtonTooltipMessage: l10n.canvas_selection_clear,
                  onDeleted: binding.clearSelectionContext,
                ),
                if (!attachable && _explain)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.canvas_selection_not_sent,
                      key: const Key('canvas-selection-note'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tokens.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

String _refKindLabel(AppLocalizations l10n, String kind) => switch (kind) {
  'thread' => l10n.canvas_ref_thread,
  'bead' => l10n.canvas_ref_bead,
  'session' => l10n.canvas_ref_session,
  'artifact' => l10n.canvas_ref_artifact,
  _ => kind,
};

/// A small sheet with what the gateway read about the thing a card refers
/// to. Used for a `bead` ref: the app has no Beads screen.
Future<void> showCanvasFactsSheet(
  BuildContext context, {
  required CanvasElement card,
  required CanvasFact fact,
}) {
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: reducedMotionRouteStyle(context),
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      final tokens = HermesTokens.of(context);
      final l10n = context.l10n;
      final ref = card.ref;
      final title = (fact.title ?? '').trim().isNotEmpty
          ? fact.title!.trim()
          : card.label;
      final readAt = fact.readAt;
      return SafeArea(
        child: Padding(
          key: const Key('canvas-facts-sheet'),
          padding: const EdgeInsets.fromLTRB(
            HermesSpacing.xl,
            0,
            HermesSpacing.xl,
            HermesSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (ref != null)
                Text(
                  '${_refKindLabel(l10n, ref.kind)} · ${ref.id}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.muted,
                  ),
                ),
              const SizedBox(height: HermesSpacing.xs),
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: HermesSpacing.sm),
              CanvasFactChip(card: card, fact: fact),
              if ((fact.detail ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: HermesSpacing.sm),
                SelectableText(
                  fact.detail!.trim(),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (readAt != null && !fact.stale) ...[
                const SizedBox(height: HermesSpacing.sm),
                Text(
                  l10n.canvas_ref_last_read(
                    canvasClockTime(context, readAt.toLocal()),
                  ),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: tokens.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Hands an exported canvas PNG to the system share sheet, as the app's
/// other shares do.
Future<void> shareCanvasPng(Uint8List png, String title) async {
  final dir = await getTemporaryDirectory();
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final file = File('${dir.path}/hermes-canvas-$stamp.png');
  await file.writeAsBytes(png, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      subject: title.trim().isEmpty ? null : title.trim(),
      files: <XFile>[XFile(file.path, mimeType: 'image/png')],
    ),
  );
}

/// Lets the owner pick a picture from the device to add to a canvas.
Future<Uint8List?> pickCanvasImage() async {
  final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
  return picked?.readAsBytes();
}

/// Opens the file a card refers to with the chat's existing file card: the
/// same download, preview and share flow as a `MEDIA:` reference.
Future<void> showCanvasArtifactSheet(
  BuildContext context, {
  required String path,
  required RemoteFilesDataSource Function() filesClient,
}) {
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: reducedMotionRouteStyle(context),
    showDragHandle: true,
    isScrollControlled: true,
    // The file card only: nothing is downloaded or previewed until the
    // owner taps it. The path came from a card the model may have written.
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        key: const Key('canvas-artifact-sheet'),
        padding: const EdgeInsets.fromLTRB(
          HermesSpacing.lg,
          0,
          HermesSpacing.lg,
          HermesSpacing.lg,
        ),
        child: MediaArtifactCard(
          ref: MediaTagRef(path: path),
          filesClient: filesClient,
        ),
      ),
    ),
  );
}

/// Asks the owner before a card's reference is opened: what kind of thing
/// it is and the title the gateway read for it. The id is shown too, small:
/// it is what the card names, and may have been written by the model.
Future<bool> confirmCanvasOpenRef(
  BuildContext context, {
  required String kind,
  required String title,
  required String id,
}) async {
  final agreed = await showDialog<bool>(
    context: context,
    animationStyle: reducedMotionRouteStyle(context),
    builder: (context) {
      final theme = Theme.of(context);
      final tokens = HermesTokens.of(context);
      final l10n = context.l10n;
      return AlertDialog(
        key: const Key('canvas-open-ref-dialog'),
        title: Text(l10n.canvas_open_ref_title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _refKindLabel(l10n, kind),
              style: theme.textTheme.labelMedium?.copyWith(color: tokens.muted),
            ),
            const SizedBox(height: HermesSpacing.xs),
            Text(
              title.isEmpty ? l10n.canvas_open_ref_untitled : title,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: HermesSpacing.sm),
            Text(
              id,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: tokens.muted),
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('canvas-open-ref-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.canvas_open_ref_cancel),
          ),
          FilledButton(
            key: const Key('canvas-open-ref-open'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.canvas_open_ref_open),
          ),
        ],
      );
    },
  );
  return agreed ?? false;
}

/// Asks for the title of a new canvas. Returns it trimmed, or `null` when
/// the owner cancelled.
Future<String?> askCanvasTitle(BuildContext context) async {
  final title = await showDialog<String>(
    context: context,
    animationStyle: reducedMotionRouteStyle(context),
    builder: (_) => const _CanvasTitleDialog(),
  );
  final trimmed = title?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

/// The title dialog. It owns its text controller: the field is still on
/// screen while the dialog's route animates out, after the dialog's future
/// has completed, so the controller cannot be disposed by the caller.
class _CanvasTitleDialog extends StatefulWidget {
  const _CanvasTitleDialog();

  @override
  State<_CanvasTitleDialog> createState() => _CanvasTitleDialogState();
}

class _CanvasTitleDialogState extends State<_CanvasTitleDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      key: const Key('canvas-new-dialog'),
      title: Text(l10n.canvas_new),
      content: TextField(
        key: const Key('canvas-new-title'),
        controller: _controller,
        autofocus: true,
        maxLength: 200,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l10n.canvas_new_title_label),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.canvas_open_ref_cancel),
        ),
        FilledButton(
          key: const Key('canvas-new-create'),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.canvas_new_create),
        ),
      ],
    );
  }
}
