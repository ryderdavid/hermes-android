/// A projection of stored bd issues, never Nacre's derived workflow lanes.
class ProjectBead {
  final String id;
  final String title;
  final String status;
  final int priority;

  const ProjectBead({
    required this.id,
    required this.title,
    required this.status,
    required this.priority,
  });

  factory ProjectBead.fromJson(Map<String, dynamic> json) {
    String requiredText(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Invalid bead $key');
      }
      return value;
    }

    final priority = json['priority'];
    if (priority is! int || priority < 0 || priority > 4) {
      throw const FormatException('Invalid bead priority');
    }
    return ProjectBead(
      id: requiredText('id'),
      title: requiredText('title'),
      status: requiredText('status'),
      priority: priority,
    );
  }
}

class ProjectBeadsSnapshot {
  final String projectId;
  final bool hasDatabase;
  final List<ProjectBead> issues;

  const ProjectBeadsSnapshot({
    required this.projectId,
    this.hasDatabase = true,
    this.issues = const [],
  });

  factory ProjectBeadsSnapshot.fromJson(
    Map<String, dynamic> json, {
    required String projectId,
  }) {
    final rows = json['issues'];
    final hasDatabase = json['has_database'];
    if (json['project_id'] != projectId ||
        hasDatabase is! bool ||
        rows is! List ||
        (!hasDatabase && rows.isNotEmpty)) {
      throw const FormatException('Invalid project beads snapshot');
    }
    final ids = <String>{};
    final issues = <ProjectBead>[];
    for (final row in rows) {
      if (row is! Map) throw const FormatException('Invalid bead');
      final issue = ProjectBead.fromJson(Map<String, dynamic>.from(row));
      if (!ids.add(issue.id)) {
        throw const FormatException('Duplicate bead');
      }
      issues.add(issue);
    }
    return ProjectBeadsSnapshot(
      projectId: projectId,
      hasDatabase: hasDatabase,
      issues: List.unmodifiable(issues),
    );
  }

  /// Keep unfamiliar/custom statuses visible instead of silently losing cards.
  Map<String, List<ProjectBead>> get columns {
    final result = <String, List<ProjectBead>>{
      for (final status in [
        'open',
        'in_progress',
        'blocked',
        'deferred',
        'closed',
      ])
        status: [],
    };
    for (final issue in issues) {
      (result[issue.status] ??= []).add(issue);
    }
    for (final column in result.values) {
      column.sort((a, b) {
        final priority = a.priority.compareTo(b.priority);
        return priority == 0 ? a.id.compareTo(b.id) : priority;
      });
    }
    return result;
  }
}
