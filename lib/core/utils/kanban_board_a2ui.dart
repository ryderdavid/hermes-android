import '../models/kanban_board.dart';
import '../surfaces/surface_wire.dart';

/// The board summary module as a native A2UI v1.0 surface under the Hermes
/// catalog: two headline counts and one status line per column. It is
/// drawn by the app's real A2UI renderer (catalog checks, payload guard)
/// and holds no Button or input, so it can send no action and change no job.
///
/// [caption] says where the numbers came from: the synthetic-fixture note,
/// or the time of a live read. The counts' `as_of` (catalog 1.1) is the time
/// of a live read, else [asOf], else the caption; the catalog allows 40
/// characters.
List<Map<String, dynamic>> kanbanBoardSummaryMessages(
  KanbanBoardSnapshot board, {
  required String surfaceId,
  required String caption,
  required String Function(KanbanColumn column) columnLabel,
  String? asOf,
}) {
  // The two columns that wait on a person; every column has its own row.
  const headline = [KanbanColumn.blocked, KanbanColumn.review];
  final readAt = board.isLive ? board.readAt : null;
  final label = asOf ?? caption;
  final countsAsOf =
      readAt?.toUtc().toIso8601String() ??
      (label.length > 40 ? label.substring(0, 40) : label);
  return [
    {
      'version': '1.0',
      'createSurface': {'surfaceId': surfaceId, 'catalogId': hermesCatalogId},
    },
    {
      'version': '1.0',
      'updateComponents': {
        'surfaceId': surfaceId,
        'components': [
          {
            'id': 'root',
            'component': 'Column',
            'children': ['caption', 'headline', 'columns'],
          },
          {
            'id': 'caption',
            'component': 'Text',
            'text': caption,
            'variant': 'caption',
          },
          {
            'id': 'headline',
            'component': 'Row',
            'children': [
              for (final column in headline) 'metric_${column.wire}',
            ],
          },
          for (final column in headline)
            {
              'id': 'metric_${column.wire}',
              'component': 'Metric',
              'label': columnLabel(column),
              'value': '${board.count(column)}',
              // Catalog 1.1: counted from a live read, or a made-up board.
              'provenance': board.isLive ? 'measured' : 'illustrative',
              'unit': 'count',
              'as_of': countsAsOf,
              'weight': 1,
            },
          {
            'id': 'columns',
            'component': 'Column',
            'children': [
              for (final column in KanbanColumn.values) 'row_${column.wire}',
            ],
          },
          for (final column in KanbanColumn.values)
            {
              'id': 'row_${column.wire}',
              'component': 'StatusRow',
              'label': columnLabel(column),
              'status': _rowStatus(column),
              'detail': '${board.count(column)}',
            },
        ],
      },
    },
  ];
}

/// The StatusRow mark for a column. The row's label always names the
/// column, so the mark is never the only cue.
String _rowStatus(KanbanColumn column) => switch (column) {
  KanbanColumn.blocked => 'warning',
  KanbanColumn.review => 'info',
  KanbanColumn.running => 'running',
  KanbanColumn.done => 'ok',
  KanbanColumn.triage ||
  KanbanColumn.todo ||
  KanbanColumn.scheduled ||
  KanbanColumn.ready => 'pending',
};

/// [kanbanBoardSummaryMessages] in an envelope for `SurfaceCard`.
SurfaceEnvelope kanbanBoardSummaryEnvelope(
  KanbanBoardSnapshot board, {
  required String title,
  required String caption,
  required String Function(KanbanColumn column) columnLabel,
  String surfaceId = 's_kanban_board_summary',
  String? asOf,
}) {
  final fallback = [
    for (final column in KanbanColumn.values)
      '${columnLabel(column)} ${board.count(column)}',
  ].join(' · ');
  return SurfaceEnvelope(
    surfaceId: surfaceId,
    name: 'kanban_board_summary',
    renderer: SurfaceRendererId.a2ui,
    rendererVersion: '1.0',
    catalogId: hermesCatalogId,
    revision: 1,
    title: title,
    fallbackText: '$fallback ($caption)',
    status: SurfaceStatus.ready,
    payload: {
      'messages': kanbanBoardSummaryMessages(
        board,
        surfaceId: surfaceId,
        caption: caption,
        columnLabel: columnLabel,
        asOf: asOf,
      ),
    },
  );
}
