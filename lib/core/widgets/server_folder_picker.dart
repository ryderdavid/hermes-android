/// A full-screen browser of directories on the gateway host.
///
/// Built from the same pieces as the Files screen (path header, card rows,
/// skeleton, error and empty states) but lists directories only and ends in
/// a choice: "Use this folder" pops the current directory's path.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../services/server_folder_source.dart';
import '../theme/hermes_theme.dart';
import 'hermes_components.dart';
import 'approval_notice.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Opens the picker and resolves to the chosen absolute path, or `null` when
/// the user backed out.
Future<String?> showServerFolderPicker(
  BuildContext context, {
  required ServerFolderSource source,
}) => Navigator.of(context, rootNavigator: true).push<String>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => ServerFolderPicker(source: source),
  ),
);

class ServerFolderPicker extends StatefulWidget {
  final ServerFolderSource source;

  const ServerFolderPicker({required this.source, super.key});

  @override
  State<ServerFolderPicker> createState() => _ServerFolderPickerState();
}

class _Crumb {
  final String label;
  final String path;

  const _Crumb(this.label, this.path);
}

class _ServerFolderPickerState extends State<ServerFolderPicker> {
  ServerFolderListing? _listing;

  /// The path of the request in flight or last failed; `null` is the
  /// server's starting directory.
  String? _requested;
  Object? _error;
  bool _loading = true;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_open(null));
  }

  Future<void> _open(String? path) async {
    final generation = ++_generation;
    setState(() {
      _requested = path;
      _loading = true;
      _error = null;
    });
    try {
      final listing = await widget.source.list(path);
      if (!mounted || generation != _generation) return;
      setState(() {
        _listing = listing;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  /// Where "up" leads from the folder on screen, never above the locked root.
  String? get _parent {
    final listing = _listing;
    if (listing == null) return null;
    final parent = listing.parent;
    final root = listing.lockedRoot;
    if (parent == null) return null;
    if (root != null && !isWithinServerFolder(parent, root)) return null;
    return parent;
  }

  /// The trail from the top of what may be browsed down to the current
  /// folder. With a locked root the trail starts there, so no crumb can lead
  /// above it.
  List<_Crumb> _crumbs(ServerFolderListing listing) {
    final path = listing.path;
    final root = listing.lockedRoot;
    if (root != null && isWithinServerFolder(path, root)) {
      final base = root.endsWith('/') && root.length > 1
          ? root.substring(0, root.length - 1)
          : root;
      final rootName = serverFolderName(base);
      final crumbs = [_Crumb(rootName.isEmpty ? base : rootName, base)];
      var current = base;
      final rest = path.length > base.length ? path.substring(base.length) : '';
      for (final segment in rest.split('/')) {
        if (segment.isEmpty) continue;
        current = current.endsWith('/')
            ? '$current$segment'
            : '$current/$segment';
        crumbs.add(_Crumb(segment, current));
      }
      return crumbs;
    }
    if (!path.startsWith('/')) return [_Crumb(path, path)];
    final crumbs = [const _Crumb('/', '/')];
    var current = '';
    for (final segment in path.split('/')) {
      if (segment.isEmpty) continue;
      current = '$current/$segment';
      crumbs.add(_Crumb(segment, current));
    }
    return crumbs;
  }

  Widget _breadcrumbs(ServerFolderListing listing) {
    final tokens = HermesTokens.of(context);
    final crumbs = _crumbs(listing);
    return SingleChildScrollView(
      key: const Key('folder-picker-breadcrumbs'),
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Row(
        children: [
          for (var i = 0; i < crumbs.length; i++) ...[
            if (i > 0)
              Icon(HermesIcons.chevronRight, size: 16, color: tokens.muted),
            if (i == crumbs.length - 1)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HermesSpacing.sm,
                ),
                child: Text(
                  crumbs[i].label,
                  style: tokens.typography.label.copyWith(
                    color: tokens.onSurface,
                  ),
                ),
              )
            else
              TextButton(
                key: Key('folder-crumb-${crumbs[i].path}'),
                onPressed: () => unawaited(_open(crumbs[i].path)),
                child: Text(crumbs[i].label),
              ),
          ],
        ],
      ),
    );
  }

  Widget _body() {
    final listing = _listing;
    if (_loading) return const LoadingSkeleton(rows: 6);
    if (_error != null || listing == null) {
      return Center(
        child: ErrorState(
          title: context.l10n.folder_picker_error_title,
          message: context.l10n.check_the_dashboard_connection_and_try_again,
          onRetry: () => unawaited(_open(_requested)),
        ),
      );
    }
    if (listing.directories.isEmpty) {
      return Center(
        child: EmptyState(
          icon: HermesIcons.folderOpen,
          title: context.l10n.folder_picker_empty_title,
          message: context.l10n.folder_picker_empty_message,
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _open(listing.path),
      child: ListView.separated(
        padding: const EdgeInsets.all(HermesSpacing.lg),
        itemCount: listing.directories.length,
        separatorBuilder: (_, _) => const SizedBox(height: HermesSpacing.sm),
        itemBuilder: (context, index) {
          final entry = listing.directories[index];
          return HermesCard(
            key: Key('folder-entry-${entry.path}'),
            padding: const EdgeInsets.symmetric(
              horizontal: HermesSpacing.lg,
              vertical: HermesSpacing.md,
            ),
            onTap: () => unawaited(_open(entry.path)),
            child: Row(
              children: [
                Icon(
                  HermesIcons.folder,
                  color: HermesTokens.of(context).accent,
                ),
                const SizedBox(width: HermesSpacing.md),
                Expanded(child: Text(entry.name)),
                const Icon(HermesIcons.chevronRight),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final listing = _listing;
    final parent = _parent;
    final ready = !_loading && _error == null && listing != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(HermesIcons.close),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        ),
        title: Text(context.l10n.folder_picker_title),
        bottom: listing == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    HermesSpacing.sm,
                    0,
                    HermesSpacing.lg,
                    0,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        key: const Key('folder-picker-up'),
                        onPressed: ready && parent != null
                            ? () => unawaited(_open(parent))
                            : null,
                        icon: const Icon(HermesIcons.arrowUpward),
                        tooltip: context.l10n.folder_picker_up,
                      ),
                      Expanded(child: _breadcrumbs(listing)),
                    ],
                  ),
                ),
              ),
      ),
      body: HeaderNoticeArea(child: _body()),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(HermesSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ready) ...[
                Text(
                  listing.path,
                  key: const Key('folder-picker-current-path'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tokens.typography.mono.copyWith(color: tokens.muted),
                ),
                const SizedBox(height: HermesSpacing.sm),
              ],
              FilledButton.icon(
                key: const Key('folder-picker-use'),
                onPressed: ready
                    ? () => Navigator.pop(context, listing.path)
                    : null,
                icon: const Icon(HermesIcons.check),
                label: Text(context.l10n.folder_picker_use_this),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
