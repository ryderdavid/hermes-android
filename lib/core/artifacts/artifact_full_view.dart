import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../l10n/l10n.dart';
import '../services/remote_files_client.dart';
import '../theme/hermes_theme.dart';
import '../theme/legacy_material.dart';
import '../utils/html_artifact_preview.dart';
import '../utils/media_tags.dart';
import '../widgets/html_artifact_preview.dart';
import 'design_artifact.dart';
import '../expressive/loading.dart';

/// The document of an artifact open in full view (openspec
/// `contextual-visual-replies`, D11, D14): the same sandboxed preview as the
/// card, with zoom, following [shown] so a requested revision replaces it in
/// place.
class ArtifactFullViewBody extends StatefulWidget {
  const ArtifactFullViewBody({
    required this.shown,
    required this.filesClient,
    this.previewBuilder,
    this.targeting,
    this.targetByLongPress = false,
    this.onTarget,
    super.key,
  });

  final ValueListenable<MediaTagRef> shown;
  final RemoteFilesDataSource Function() filesClient;

  /// Target mode (placement rule G5) and what a picked element is for.
  final ValueListenable<bool>? targeting;
  final bool targetByLongPress;
  final ValueChanged<HtmlArtifactTarget>? onTarget;

  /// Test seam: a platform WebView cannot run in widget tests.
  final Widget Function(Uint8List bytes)? previewBuilder;

  @override
  State<ArtifactFullViewBody> createState() => _ArtifactFullViewBodyState();
}

class _ArtifactFullViewBodyState extends State<ArtifactFullViewBody> {
  String? _path;
  Uint8List? _bytes;
  Object? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.shown.addListener(_onShown);
    _load();
  }

  @override
  void didUpdateWidget(ArtifactFullViewBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shown != widget.shown) {
      oldWidget.shown.removeListener(_onShown);
      widget.shown.addListener(_onShown);
      _load();
    }
  }

  @override
  void dispose() {
    widget.shown.removeListener(_onShown);
    super.dispose();
  }

  void _onShown() => _load();

  void _load() {
    final path = widget.shown.value.path;
    if (path == _path && (_bytes != null || _error == null)) return;
    final generation = ++_generation;
    setState(() {
      _path = path;
      _bytes = null;
      _error = null;
    });
    unawaited(() async {
      try {
        final client = widget.filesClient();
        final Uint8List bytes;
        try {
          bytes = (await client.download(path)).bytes;
        } finally {
          if (client is RemoteFilesClient) client.close();
        }
        if (!mounted || generation != _generation) return;
        setState(() => _bytes = bytes);
      } catch (error) {
        debugPrint('full view download failed: $error');
        if (!mounted || generation != _generation) return;
        setState(() => _error = error);
      }
    }());
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    final path = _path ?? widget.shown.value.path;
    final Widget body;
    if (bytes != null && bytes.length <= kMaxPreviewBytes) {
      body =
          widget.previewBuilder?.call(bytes) ??
          HtmlArtifactPreview(
            key: ValueKey('full-view-preview-$path-${bytes.length}'),
            bytes: bytes,
            backgroundColor: Theme.of(context).colorScheme.surface,
            enableZoom: true,
            targeting: widget.targeting,
            targetByLongPress: widget.targetByLongPress,
            onTarget: widget.onTarget,
          );
    } else if (_error != null || bytes != null) {
      // The unavailable state names the file and, for a durable artifact,
      // its own revision (never another revision's content). The raw error
      // stays in the log, not on screen.
      final design = DesignArtifactRef.fromPath(path);
      final l10n = context.l10n;
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            key: const Key('full-view-document-error'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                bytes != null
                    ? MediaTagRef(path: path).filename
                    : l10n.could_not_preview_file,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                design == null
                    ? MediaTagRef(path: path).filename
                    : l10n.design_artifact_revision(design.n),
                key: const Key('full-view-document-error-label'),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    } else {
      body = const Center(child: ExpressiveLoadingIndicator());
    }
    return Semantics(
      container: true,
      label: MediaTagRef(path: path).filename,
      child: KeyedSubtree(key: Key('full-view-document-$path'), child: body),
    );
  }
}

/// The reply to a message sent from full view, above the composer (D11,
/// owner decision R11): the actual text, readable and scrollable within a
/// bounded area, and nothing at all until there is text.
class FullViewReply extends StatelessWidget {
  const FullViewReply({required this.reply, super.key});

  final ValueListenable<String?> reply;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: reply,
      builder: (context, text, _) {
        if (text == null || text.trim().isEmpty) {
          return const SizedBox.shrink();
        }
        final theme = Theme.of(context);
        // Deviation (no M3 source): a hand-chosen bound so the reply never
        // hides the composer or the whole document (R11); recorded in
        // surface-guardrails-and-baseline design.md.
        final maxHeight = MediaQuery.sizeOf(context).height * 0.3;
        return Semantics(
          key: const Key('full-view-reply'),
          container: true,
          label: context.l10n.full_view_reply,
          child: Material(
            color: theme.colorScheme.surfaceContainerLow,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: SingleChildScrollView(
                // Sides: the M3 compact window margin (16dp, layout /
                // window size classes). Top and bottom: a recorded
                // deviation (surface-guardrails-and-baseline design.md).
                padding: const EdgeInsets.fromLTRB(
                  HermesSpacing.lg,
                  HermesSpacing.md,
                  HermesSpacing.lg,
                  HermesSpacing.sm,
                ),
                child: MarkdownBody(
                  data: text,
                  selectable: false,
                  styleSheet: fullViewReplyStyleSheet(theme),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The reply's Markdown: flutter_markdown's theme sheet for type and
/// spacing, with every colour taken from a scheme role as
/// `threadMarkdownStyleSheet` (thread_markdown.dart) does. The library's own link blue and blue
/// quote fill fail the 4.5:1 text floor (hmy-b9hc.17).
MarkdownStyleSheet fullViewReplyStyleSheet(ThemeData theme) {
  final scheme = theme.colorScheme;
  final sheet = MarkdownStyleSheet.fromTheme(legacyThemeOf(theme));
  return sheet.copyWith(
    a: TextStyle(color: scheme.primary),
    // Same inline code and code block fill as chat messages.
    code: sheet.code?.copyWith(backgroundColor: scheme.surfaceContainerHighest),
    codeblockDecoration: BoxDecoration(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
    ),
    // No fill: the quote text sits on the reply surface, marked by a rule.
    blockquote: sheet.blockquote?.copyWith(color: scheme.onSurfaceVariant),
    blockquoteDecoration: BoxDecoration(
      border: Border(left: BorderSide(color: scheme.primary, width: 3)),
    ),
    blockquotePadding: const EdgeInsets.only(left: 12),
    checkbox: sheet.checkbox?.copyWith(color: scheme.primary),
    tableBorder: TableBorder.all(color: scheme.outlineVariant),
    // The M3 divider: 1dp, outlineVariant.
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(color: scheme.outlineVariant)),
    ),
  );
}
