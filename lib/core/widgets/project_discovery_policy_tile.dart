/// Profile-scoped Project folders discovery setting (`desktop.repo_scan_*`).
///
/// Listing folders populates the owner's project picker only and grants no chat
/// access until the owner explicitly binds a chat or approves a scope decision.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/session_scope.dart';
import '../services/app_notices.dart';
import '../services/connection_manager.dart';
import '../services/desktop_gateway_client.dart';
import '../services/projects_gateway_client.dart';
import '../theme/hermes_theme.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

class ProjectDiscoveryPolicyTile extends StatefulWidget {
  final SavedConnection connection;
  final ProjectsGatewayClient? testProjectsClient;

  const ProjectDiscoveryPolicyTile({
    super.key,
    required this.connection,
    this.testProjectsClient,
  });

  @override
  State<ProjectDiscoveryPolicyTile> createState() =>
      _ProjectDiscoveryPolicyTileState();
}

class _ProjectDiscoveryPolicyTileState
    extends State<ProjectDiscoveryPolicyTile> {
  DesktopGatewayClient? _ownedGateway;
  ProjectDiscoveryPolicy? _policy;
  bool _loading = true;
  bool _saving = false;
  bool _unsupported = false;
  String? _error;

  ProjectsGatewayClient? get _client {
    if (widget.testProjectsClient != null) return widget.testProjectsClient;
    final hasGateway =
        widget.connection.desktopGatewayUrl?.trim().isNotEmpty == true ||
        widget.connection.dashboardProxied ||
        (widget.connection.dashboardUsername?.trim().isNotEmpty == true &&
            widget.connection.dashboardPassword?.trim().isNotEmpty == true);
    if (!hasGateway) return null;
    try {
      _ownedGateway ??= DesktopGatewayClient.fromConnection(widget.connection);
      return _ownedGateway!.projects;
    } on ArgumentError {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _ownedGateway?.close();
    super.dispose();
  }

  Future<void> _load() async {
    final client = _client;
    if (client == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _unsupported = true;
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final policy = await client.getDiscoveryPolicy();
      if (!mounted) return;
      setState(() {
        _policy = policy;
        _loading = false;
        _unsupported = false;
      });
    } on ProjectsUnsupportedException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _unsupported = true;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.toString();
      });
    }
  }

  Future<void> _save({
    bool? enabled,
    List<String>? roots,
    List<String>? excludePaths,
  }) async {
    final client = _client;
    if (client == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final updated = await client.setDiscoveryPolicy(
        enabled: enabled,
        roots: roots,
        excludePaths: excludePaths,
      );
      if (!mounted) return;
      setState(() {
        _policy = updated;
        _saving = false;
      });
      appNotices.info('Project folders saved');
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = err.toString();
      });
      appNotices.error('Could not save project folders: $err');
    }
  }

  Future<void> _openEditor() async {
    final current = _policy ?? const ProjectDiscoveryPolicy();
    final saved = await showDialog<({bool enabled, List<String> roots})>(
      context: context,
      builder: (_) => _ProjectDiscoveryPolicyDialog(initial: current),
    );
    if (saved == null || !mounted) return;
    await _save(enabled: saved.enabled, roots: saved.roots);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final policy = _policy;

    String subtitle;
    if (_loading) {
      subtitle = 'Loading project discovery folders…';
    } else if (_unsupported) {
      subtitle = 'Requires a Hermes gateway with project discovery policy.';
    } else if (_error != null) {
      subtitle = _error!;
    } else if (policy == null || (!policy.enabled && policy.roots.isEmpty)) {
      subtitle =
          'Off (no folders scanned). Listing folders populates the picker only and grants no chat access.';
    } else {
      final rootsSummary = policy.roots.isEmpty
          ? 'No roots configured'
          : policy.roots.join(', ');
      subtitle =
          '${policy.enabled ? 'Scanning' : 'Paused'}: $rootsSummary. Picker only — grants no chat access.';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: HermesSpacing.lg,
        vertical: HermesSpacing.md,
      ),
      child: InkWell(
        key: const Key('project-discovery-policy-tile'),
        borderRadius: BorderRadius.circular(HermesRadius.md),
        onTap: (_loading || _unsupported || _saving) ? null : _openEditor,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(HermesIcons.folder, color: scheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Project folders',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (_saving)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (!_unsupported)
                Icon(HermesIcons.chevronRight, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectDiscoveryPolicyDialog extends StatefulWidget {
  final ProjectDiscoveryPolicy initial;

  const _ProjectDiscoveryPolicyDialog({required this.initial});

  @override
  State<_ProjectDiscoveryPolicyDialog> createState() =>
      _ProjectDiscoveryPolicyDialogState();
}

class _ProjectDiscoveryPolicyDialogState
    extends State<_ProjectDiscoveryPolicyDialog> {
  late final TextEditingController _rootsController;
  late bool _enabled;

  @override
  void initState() {
    super.initState();
    _rootsController = TextEditingController(
      text: widget.initial.roots.join('\n'),
    );
    _enabled = widget.initial.enabled;
  }

  @override
  void dispose() {
    _rootsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Project folders'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Folders listed here populate the project picker only. '
              'They never grant a chat access to another repository.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Discover repositories'),
              value: _enabled,
              onChanged: (value) => setState(() => _enabled = value),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('project-discovery-roots-field'),
              controller: _rootsController,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Scan roots (one path per line)',
                hintText: '~/Code',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('project-discovery-save-button'),
          onPressed: () {
            final parsed = _rootsController.text
                .split('\n')
                .map((line) => line.trim())
                .where((line) => line.isNotEmpty)
                .toList(growable: false);
            Navigator.of(context).pop((enabled: _enabled, roots: parsed));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
