import '../../core/surfaces/surface_wire.dart';

/// One checkpoint row of the integration summary. [status] is a Hermes
/// catalog `StatusRow` status (`ok`, `warning`, `error`, `info`,
/// `pending`, `running`); the [label] and [detail] always say the state in
/// words, so the mark is never the only cue.
typedef KanbanCheckpointRow = ({
  String id,
  String label,
  String status,
  String detail,
});

/// The integration checkpoints as a native A2UI v1.0 surface under the
/// Hermes catalog: a caption and one `StatusRow` per checkpoint. It holds
/// no Button or input, so it can send no action and change no job.
List<Map<String, dynamic>> kanbanCheckpointMessages({
  required String surfaceId,
  required String caption,
  required List<KanbanCheckpointRow> rows,
}) => [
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
          'children': ['caption', for (final row in rows) 'row_${row.id}'],
        },
        {
          'id': 'caption',
          'component': 'Text',
          'text': caption,
          'variant': 'caption',
        },
        for (final row in rows)
          {
            'id': 'row_${row.id}',
            'component': 'StatusRow',
            'label': row.label,
            'status': row.status,
            'detail': row.detail,
          },
      ],
    },
  },
];

/// [kanbanCheckpointMessages] in an envelope for `SurfaceCard`.
SurfaceEnvelope kanbanCheckpointEnvelope({
  required String title,
  required String caption,
  required List<KanbanCheckpointRow> rows,
  String surfaceId = 's_kanban_integration_checkpoints',
}) => SurfaceEnvelope(
  surfaceId: surfaceId,
  name: 'kanban_integration_checkpoints',
  renderer: SurfaceRendererId.a2ui,
  rendererVersion: '1.0',
  catalogId: hermesCatalogId,
  revision: 1,
  title: title,
  fallbackText: [
    for (final row in rows) '${row.label}: ${row.detail}',
  ].join(' · '),
  status: SurfaceStatus.ready,
  payload: {
    'messages': kanbanCheckpointMessages(
      surfaceId: surfaceId,
      caption: caption,
      rows: rows,
    ),
  },
);
