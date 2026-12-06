import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/project_beads.dart';
import '../services/projects_gateway_client.dart';
import '../theme/hermes_theme.dart';
import 'hermes_components.dart';

typedef ProjectBeadsLoader =
    Future<ProjectBeadsSnapshot> Function(String projectId);

/// Project-only, read-only board. A request belongs to both a project and a
/// generation: neither a late previous-project read nor an older refresh may
/// replace the currently selected project's contents.
class ProjectBeadsBoard extends StatefulWidget {
  final String projectId;
  final ProjectBeadsLoader? load;

  const ProjectBeadsBoard({required this.projectId, this.load, super.key});

  @override
  State<ProjectBeadsBoard> createState() => _ProjectBeadsBoardState();
}

class _ProjectBeadsBoardState extends State<ProjectBeadsBoard> {
  ProjectBeadsSnapshot? _snapshot;
  Object? _error;
  bool _loading = true;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(ProjectBeadsBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.projectId != oldWidget.projectId ||
        widget.load != oldWidget.load) {
      _snapshot = null;
      _read();
    }
  }

  Future<void> _read() async {
    final generation = ++_generation;
    final projectId = widget.projectId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final load = widget.load;
      if (load == null) {
        throw const ProjectsUnsupportedException(
          'projects.beads',
          'Unavailable',
        );
      }
      final snapshot = await load(projectId);
      if (snapshot.projectId != projectId) {
        throw const FormatException('Wrong project in board response');
      }
      if (!mounted || generation != _generation) return;
      setState(() {
        _snapshot = snapshot;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        // Do not show old cards as if they were a successful current read.
        _snapshot = null;
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: HermesSpacing.md),
          child: Row(
            children: [
              Expanded(child: Text(context.l10n.beads_read_only)),
              IconButton(
                tooltip: context.l10n.refresh,
                onPressed: _loading ? null : _read,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? ErrorState(
                  title: context.l10n.beads_unavailable,
                  message: _error is ProjectsUnsupportedException
                      ? context.l10n.beads_unsupported
                      : context.l10n.beads_read_error,
                  onRetry: _read,
                )
              : snapshot == null || !snapshot.hasDatabase
              ? Center(child: Text(context.l10n.beads_no_database))
              : snapshot.issues.isEmpty
              ? Center(child: Text(context.l10n.beads_empty))
              : _columns(snapshot),
        ),
      ],
    );
  }

  Widget _columns(ProjectBeadsSnapshot snapshot) {
    final columns = snapshot.columns.entries.toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 32).clamp(240.0, 340.0);
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(HermesSpacing.md),
          itemCount: columns.length,
          separatorBuilder: (_, _) => const SizedBox(width: HermesSpacing.md),
          itemBuilder: (context, index) {
            final column = columns[index];
            return SizedBox(
              key: ValueKey('beads-column-${column.key}'),
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${_statusLabel(column.key)} · ${column.value.length}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: HermesSpacing.sm),
                  Expanded(
                    child: ListView.builder(
                      key: PageStorageKey('${widget.projectId}/${column.key}'),
                      itemCount: column.value.length,
                      itemBuilder: (context, index) {
                        final issue = column.value[index];
                        return Card.outlined(
                          key: ValueKey(issue.id),
                          child: Padding(
                            padding: const EdgeInsets.all(HermesSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${issue.id} · P${issue.priority}',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.labelMedium,
                                ),
                                const SizedBox(height: HermesSpacing.xs),
                                Text(issue.title),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _statusLabel(String status) => switch (status) {
    'open' => context.l10n.beads_status_open,
    'in_progress' => context.l10n.beads_status_in_progress,
    'blocked' => context.l10n.beads_status_blocked,
    'deferred' => context.l10n.beads_status_deferred,
    'closed' => context.l10n.beads_status_closed,
    _ => status,
  };
}
