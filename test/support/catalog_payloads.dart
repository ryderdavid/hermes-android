import 'dart:convert';
import 'dart:io';

import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'a2ui_payloads.dart';

/// The envelope of a gateway render fixture (`render/<name>.json`).
SurfaceEnvelope gatewayRender(String name) => SurfaceEnvelope.parse(
  (jsonDecode(
        File(
          'test/fixtures/ui_surfaces/gateway/render/$name.json',
        ).readAsStringSync(),
      )
      as Map)['envelope'],
)!;

/// One Hermes component as a whole surface.
SurfaceEnvelope catalogSurface(
  String id,
  String title,
  List<Map<String, dynamic>> components, {
  Map<String, dynamic>? data,
  List<String> actions = const [],
  SurfaceStatus status = SurfaceStatus.ready,
  String catalogId = hermesCatalogV1Id,
}) => a2uiEnvelope(
  a2uiMessages(components, surfaceId: id, data: data, catalogId: catalogId),
  surfaceId: id,
  title: title,
  actions: actions,
  status: status,
  catalogId: catalogId,
);

/// One catalog 1.1 component as a whole surface.
SurfaceEnvelope honestSurface(
  String id,
  String title,
  List<Map<String, dynamic>> components,
) => catalogSurface(id, title, components, catalogId: hermesCatalogId);

/// The honesty fields catalog 1.1 requires on `Chart`, `Metric` and
/// `Sparkline`. The time is a label, so a golden does not depend on the
/// machine's time zone.
Map<String, dynamic> honesty(
  String provenance, {
  String unit = 'USD',
  String asOf = 'model, 2026-12',
}) => {'provenance': provenance, 'unit': unit, 'as_of': asOf};

/// Measured cost for three months and an estimated forecast for three more,
/// each forecast point with its 90% interval.
SurfaceEnvelope forecastChartSurface() => honestSurface('s_forecast', 'Cost', [
  a2uiCard('root', 'chart'),
  {
    ...chartComponent(
      'chart',
      'line',
      [
        chartSeries('Actual', [(1, 40), (2, 44), (3, 51)]),
        {
          ...chartSeries('Forecast', [(3, 51), (4, 55), (5, 59), (6, 63)]),
          'provenance': 'estimated',
          'level': 0.9,
          'points': [
            {
              'x': 3,
              'y': 51,
              'interval': {'lo': 51, 'hi': 51},
            },
            {
              'x': 4,
              'y': 55,
              'interval': {'lo': 51, 'hi': 59},
            },
            {
              'x': 5,
              'y': 59,
              'interval': {'lo': 53, 'hi': 65},
            },
            {
              'x': 6,
              'y': 63,
              'interval': {'lo': 55, 'hi': 71},
            },
          ],
        },
      ],
      summary: 'Cost rose to 51; the forecast reaches about 63 by month 6.',
      xLabel: 'Month',
      yLabel: 'Cost',
    ),
    ...honesty('measured'),
  },
]);

/// A bar chart of made-up numbers: every bar is an illustration.
SurfaceEnvelope illustrativeBarSurface() =>
    honestSurface('s_illustrative', 'Example split', [
      a2uiCard('root', 'chart'),
      {
        ...chartComponent('chart', 'bar', [
          chartSeries('Plan A', [('Q1', 30), ('Q2', 45), ('Q3', 40)]),
          chartSeries('Plan B', [('Q1', 20), ('Q2', 35), ('Q3', 50)]),
        ], summary: 'An example only: plan B overtakes plan A in Q3.'),
        ...honesty('illustrative', unit: 'count', asOf: 'example'),
      },
    ]);

/// A measured metric and an estimated sparkline, both under catalog 1.1.
SurfaceEnvelope honestMetricsSurface() => honestSurface('s_honest', 'Spend', [
  a2uiCard('root', 'col'),
  a2uiColumn('col', ['metric', 'spark']),
  {
    ...a2uiMetric('metric', 'Monthly cost', r'$1,240', delta: '-8%'),
    'trend': 'down',
    ...honesty('measured', asOf: 'invoice, Nov 2026'),
  },
  {
    'id': 'spark',
    'component': 'Sparkline',
    'values': [212, 198, 240, 251, 230],
    'label': 'p95 latency',
    'latest': '230 ms',
    ...honesty('estimated', unit: 'ms', asOf: 'sampled, last hour'),
  },
]);

Map<String, dynamic> chartComponent(
  String id,
  String kind,
  List<Map<String, dynamic>> series, {
  String summary = 'A chart.',
  String? xLabel,
  String? yLabel,
}) => {
  'id': id,
  'component': 'Chart',
  'kind': kind,
  'series': series,
  'summary': summary,
  'xLabel': ?xLabel,
  'yLabel': ?yLabel,
};

Map<String, dynamic> chartSeries(String name, List<(Object, num)> points) => {
  'name': name,
  'points': [
    for (final (x, y) in points) {'x': x, 'y': y},
  ],
};

/// Latency over six hours, two series.
SurfaceEnvelope lineChartSurface() => catalogSurface('s_line', 'Latency', [
  a2uiCard('root', 'chart'),
  chartComponent(
    'chart',
    'line',
    [
      chartSeries('p50', [
        (0, 80),
        (1, 82),
        (2, 95),
        (3, 90),
        (4, 84),
        (5, 81),
      ]),
      chartSeries('p95', [
        (0, 180),
        (1, 190),
        (2, 320),
        (3, 240),
        (4, 200),
        (5, 185),
      ]),
    ],
    summary: 'Latency peaked at hour 2: p95 reached 320 ms.',
    xLabel: 'Hour',
    yLabel: 'ms',
  ),
]);

SurfaceEnvelope barChartSurface() => catalogSurface('s_bar', 'Spend', [
  a2uiCard('root', 'chart'),
  chartComponent(
    'chart',
    'bar',
    [
      chartSeries('2025', [
        ('Compute', 620),
        ('Storage', 240),
        ('Network', 90),
      ]),
      chartSeries('2026', [
        ('Compute', 540),
        ('Storage', 310),
        ('Network', 120),
      ]),
    ],
    summary: 'Compute fell to 540 while storage rose to 310.',
    yLabel: r'$ per month',
  ),
]);

SurfaceEnvelope scatterChartSurface() => catalogSurface('s_scatter', 'Runs', [
  a2uiCard('root', 'chart'),
  chartComponent(
    'chart',
    'scatter',
    [
      chartSeries('Runs', [(1, 12), (2, 19), (3, 17), (5, 31), (8, 44)]),
    ],
    summary: 'Duration grows with input size.',
    xLabel: 'Size (GB)',
    yLabel: 'Minutes',
  ),
]);

SurfaceEnvelope pieChartSurface() => catalogSurface('s_pie', 'Disk', [
  a2uiCard('root', 'chart'),
  chartComponent('chart', 'pie', [
    chartSeries('Disk', [('Media', 61), ('Backups', 24), ('Other', 15)]),
  ], summary: 'Media is 61% of the disk.'),
]);

SurfaceEnvelope tableSurface({int rows = 3, int columns = 3}) =>
    catalogSurface('s_table', 'Test runs', [
      a2uiCard('root', 'table'),
      {
        'id': 'table',
        'component': 'Table',
        'columns': [
          {'key': 'suite', 'label': 'Suite'},
          {'key': 'passed', 'label': 'Passed', 'format': 'number'},
          {'key': 'ok', 'label': 'Green'},
          for (var extra = 3; extra < columns; extra++)
            {'key': 'c$extra', 'label': 'Column $extra', 'align': 'end'},
        ],
        'rows': [
          for (var row = 0; row < rows; row++)
            {
              'suite': ['Unit', 'Integration', 'Golden'][row % 3],
              'passed': [2534, 318, 1204][row % 3],
              'ok': row % 3 != 1,
              for (var extra = 3; extra < columns; extra++)
                'c$extra': 'value $row.$extra',
            },
        ],
        'caption': 'As of 14:02',
      },
    ]);

SurfaceEnvelope barListSurface() => catalogSurface('s_bars', 'Top talkers', [
  a2uiCard('root', 'bars'),
  {
    'id': 'bars',
    'component': 'BarList',
    'items': [
      {'label': 'Mac Studio', 'value': 41.2, 'display': '41.2 GB'},
      {'label': 'Shield TV', 'value': 18.9, 'display': '18.9 GB'},
      {'label': 'Synology', 'value': 9.4, 'display': '9.4 GB'},
      {'label': 'Pixel 10', 'value': 2.1, 'display': '2.1 GB'},
    ],
  },
]);

SurfaceEnvelope sparklineSurface() => catalogSurface('s_spark', 'WAN', [
  a2uiCard('root', 'spark'),
  {
    'id': 'spark',
    'component': 'Sparkline',
    'values': [12, 13, 12, 14, 30, 16, 13, 12, 14, 13, 14],
    'label': 'WAN latency, 24 h',
    'latest': '14 ms now',
  },
]);

/// A release flow. With [direction] `null` the surface does not say which
/// way it runs.
SurfaceEnvelope diagramSurface({String? direction = 'down'}) =>
    catalogSurface('s_diagram', 'Release flow', [
      a2uiCard('root', 'diagram'),
      {
        'id': 'diagram',
        'component': 'Diagram',
        'direction': ?direction,
        'nodes': [
          {'id': 'start', 'label': 'Merge', 'shape': 'pill'},
          {'id': 'build', 'label': 'Build', 'tone': 'ok'},
          {'id': 'tests', 'label': 'Tests pass?', 'shape': 'diamond'},
          {'id': 'ship', 'label': 'Ship', 'tone': 'info', 'shape': 'pill'},
          {'id': 'fix', 'label': 'Fix', 'tone': 'bad'},
        ],
        'edges': [
          {'from': 'start', 'to': 'build'},
          {'from': 'build', 'to': 'tests'},
          {'from': 'tests', 'to': 'ship', 'label': 'yes'},
          {'from': 'tests', 'to': 'fix', 'label': 'no'},
          {'from': 'fix', 'to': 'build', 'directed': true},
        ],
        'groups': [
          {
            'id': 'ci',
            'label': 'CI',
            'members': ['build', 'tests'],
          },
        ],
        'summary':
            'A merge is built and tested; green ships, red goes back to a fix.',
      },
    ]);

/// The gateway's Diagram with five walkthrough frames (catalog 1.1).
SurfaceEnvelope framesDiagramSurface() =>
    gatewayRender('valid_diagram_frames_v1_1');

/// A thirty-node service map: larger than any phone's inline box, so it is
/// drawn scaled to fit with an expand control (placement rule G1).
SurfaceEnvelope largeDiagramSurface() =>
    catalogSurface('s_diagram_large', 'Service map', [
      a2uiCard('root', 'diagram'),
      {
        'id': 'diagram',
        'component': 'Diagram',
        'nodes': [
          for (var index = 0; index < 30; index++)
            {
              'id': 'n$index',
              'label': 'Service $index',
              if (index % 7 == 0) 'tone': 'info',
            },
        ],
        'edges': [
          for (var index = 1; index < 30; index++)
            {'from': 'n${(index - 1) ~/ 3}', 'to': 'n$index'},
        ],
        'summary': 'Thirty services; each calls up to three below it.',
      },
    ]);

Map<String, dynamic> _event(String name, Map<String, dynamic> context) => {
  'event': {'name': name, 'context': context},
};

SurfaceEnvelope optionCompareSurface({int options = 3}) => catalogSurface(
  's_compare',
  'Storage plans',
  [
    a2uiCard('root', 'compare'),
    {
      'id': 'compare',
      'component': 'OptionCompare',
      'options': [
        {
          'id': 'a',
          'title': 'Plan A',
          'summary': 'Balanced',
          'points': [
            {'label': 'Cost', 'value': '40 GBP / month'},
            {'label': 'Space', 'value': '2 TB'},
            {'label': 'Egress', 'value': 'Metered', 'tone': 'warn'},
          ],
          'action': _event('choose', {'option': 'a'}),
        },
        {
          'id': 'b',
          'title': 'Plan B',
          'summary': 'Cheapest',
          'recommended': true,
          'points': [
            {'label': 'Cost', 'value': '28 GBP / month', 'tone': 'ok'},
            {'label': 'Space', 'value': '1 TB'},
            {'label': 'Egress', 'value': 'Free', 'tone': 'ok'},
          ],
          'action': _event('choose', {'option': 'b'}),
        },
        if (options >= 3)
          {
            'id': 'c',
            'title': 'Plan C',
            'points': [
              {'label': 'Cost', 'value': '55 GBP / month', 'tone': 'bad'},
              {'label': 'Space', 'value': '4 TB'},
            ],
            'action': _event('choose', {'option': 'c'}),
          },
      ],
    },
  ],
  actions: ['choose'],
);

SurfaceEnvelope decisionCardSurface() => catalogSurface(
  's_decision',
  'Release',
  [
    a2uiCard('root', 'decision'),
    {
      'id': 'decision',
      'component': 'DecisionCard',
      'question': 'Ship the release today?',
      'context': 'The changelog is not reviewed yet.',
      'recommendation': 'ship',
      'choices': [
        {
          'id': 'ship',
          'label': 'Ship',
          'detail': 'All 412 tests pass',
          'action': _event('decide', {'choice': 'ship'}),
        },
        {
          'id': 'wait',
          'label': 'Wait until Monday',
          'tone': 'warn',
          'action': _event('decide', {'choice': 'wait'}),
        },
        {
          'id': 'drop',
          'label': 'Drop the release',
          'detail': 'Deletes the branch',
          'tone': 'bad',
          'action': _event('decide', {'choice': 'drop'}),
        },
      ],
    },
  ],
  actions: ['decide'],
);

SurfaceEnvelope contentSurface() => catalogSurface(
  's_content',
  'Run summary',
  [
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['badges', 'code', 'file', 'toggle']),
    {
      'id': 'badges',
      'component': 'Row',
      'children': ['b1', 'b2', 'b3', 'b4', 'b5'],
    },
    {'id': 'b1', 'component': 'Badge', 'label': 'beta'},
    {'id': 'b2', 'component': 'Badge', 'label': 'passing', 'tone': 'ok'},
    {'id': 'b3', 'component': 'Badge', 'label': 'slow', 'tone': 'warn'},
    {'id': 'b4', 'component': 'Badge', 'label': 'blocked', 'tone': 'bad'},
    {'id': 'b5', 'component': 'Badge', 'label': 'new', 'tone': 'info'},
    {
      'id': 'code',
      'component': 'CodeBlock',
      'language': 'bash',
      'code': 'restic backup ~/ObsidianVault \\\n  --repo b2:vault --verbose',
    },
    {
      'id': 'file',
      'component': 'FileRef',
      'path': 'reports/2026-11/backup-summary.md',
      'label': 'Backup summary',
    },
    {
      'id': 'toggle',
      'component': 'Toggle',
      'label': 'Notify me',
      'detail': 'When the run finishes',
      'icon': 'notifications',
      'value': a2uiPath('/notify'),
      'action': _event('set_notify', {'on': a2uiPath('/notify')}),
    },
  ],
  data: {'notify': true},
  actions: ['set_notify'],
);

/// The basic-catalog inputs a form can use, each labelled.
SurfaceEnvelope inputsSurface() => catalogSurface(
  's_inputs',
  'Backup settings',
  [
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['name', 'keep', 'kind', 'extras', 'when', 'quiet']),
    {
      'id': 'name',
      'component': 'TextField',
      'label': 'Job name',
      'value': a2uiPath('/name'),
    },
    {
      'id': 'keep',
      'component': 'Slider',
      'label': 'Days to keep',
      'min': 1,
      'max': 30,
      'steps': 29,
      'value': a2uiPath('/keep'),
    },
    {
      'id': 'kind',
      'component': 'ChoicePicker',
      'label': 'Destination',
      'variant': 'mutuallyExclusive',
      'options': [
        {'label': 'B2', 'value': 'b2'},
        {'label': 'NAS', 'value': 'nas'},
      ],
      'value': a2uiPath('/kind'),
    },
    {
      'id': 'extras',
      'component': 'ChoicePicker',
      'label': 'Include',
      'variant': 'multipleSelection',
      'displayStyle': 'chips',
      'options': [
        {'label': 'Vault', 'value': 'vault'},
        {'label': 'Photos', 'value': 'photos'},
      ],
      'value': a2uiPath('/extras'),
    },
    {
      'id': 'when',
      'component': 'DateTimeInput',
      'label': 'Start',
      'enableDate': true,
      'enableTime': true,
      'value': a2uiPath('/when'),
    },
    {
      'id': 'quiet',
      'component': 'CheckBox',
      'label': 'Only tell me on failure',
      'value': a2uiPath('/quiet'),
    },
  ],
  data: {
    'name': 'Nightly',
    'keep': 7,
    'kind': ['b2'],
    'extras': ['vault'],
    'when': '2026-12-01T02:30:00',
    'quiet': true,
  },
);

SurfaceEnvelope tabsSurface() => catalogSurface('s_tabs', 'Report', [
  a2uiCard('root', 'tabs'),
  {
    'id': 'tabs',
    'component': 'Tabs',
    'tabs': [
      {'title': 'Summary', 'child': 'one'},
      {'title': 'Details', 'child': 'two'},
    ],
  },
  a2uiText('one', 'All green.'),
  a2uiText('two', 'Three suites ran.'),
]);
