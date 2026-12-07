import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'a2ui_payloads.dart';
import 'catalog_payloads.dart';

/// Charts whose data their kind cannot draw (openspec `hermes-catalog-v1-1`,
/// task 3.1): each is shown as a table of its values.

/// A stored pie whose slices come from the data model: 20, more than a pie
/// draws. (The catalog schema refuses a literal pie over 12 slices, so data
/// is the only way one reaches the renderer.)
SurfaceEnvelope twentySlicePieSurface() => catalogSurface(
  's_pie20',
  'Disk',
  [
    a2uiCard('root', 'chart'),
    {
      ...chartComponent('chart', 'pie', [
        {'name': 'Share', 'points': a2uiPath('/slices')},
      ], summary: 'Folder 20 holds the most.'),
      ...honesty('measured', unit: '%', asOf: 'scan, 2026-12'),
    },
  ],
  data: {
    'slices': [
      for (var i = 1; i <= 20; i++) {'x': 'Folder $i', 'y': i},
    ],
  },
  catalogId: hermesCatalogId,
);

/// A line whose x values mix numbers and text.
SurfaceEnvelope mixedXLineSurface() => honestSurface('s_mixed', 'Latency', [
  a2uiCard('root', 'chart'),
  {
    ...chartComponent(
      'chart',
      'line',
      [
        chartSeries('p50', [(1, 80), ('two', 82), (3, 95)]),
        chartSeries('p95', [(1, 180), ('two', 190), (3, 320)]),
      ],
      summary: 'p95 peaked at 320 ms.',
      xLabel: 'Hour',
    ),
    ...honesty('estimated', unit: 'ms', asOf: 'sampled, last hour'),
  },
]);
