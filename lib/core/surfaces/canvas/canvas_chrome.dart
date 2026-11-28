import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/l10n.dart';
import '../../services/remote_files_client.dart';
import '../../theme/hermes_theme.dart';
import '../../utils/media_tags.dart';
import '../../widgets/media_artifact_card.dart';
import 'canvas_binding.dart';
import 'canvas_document.dart';
import 'canvas_preview.dart';

/// The chip above the composer while a canvas workspace is open with
/// something selected: "About: <label>, +2".
///
/// The gateway defines no way yet to receive a selection with a message
/// (see [ChatCanvasBinding.canAttachSelection]). Until it does the chip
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
                    attachable ? Icons.gesture : Icons.info_outline,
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
    showDragHandle: true,
    isScrollControlled: true,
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
          allowPreview: true,
        ),
      ),
    ),
  );
}
