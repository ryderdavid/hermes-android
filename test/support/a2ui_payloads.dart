import 'package:hermes_android/core/surfaces/surface_wire.dart';

/// A2UI v1.0 payload builders for tests: wire JSON exactly as the gateway
/// would put it in an envelope's `payload.messages`.
///
/// The builders write Hermes catalog version 1 components (no `provenance`,
/// `unit` or `as_of`), so they name catalog version 1 unless told otherwise;
/// a test of a version 1.1 component passes `catalogId: hermesCatalogId`.
const a2uiSurfaceId = 's_9f2c41a07b3e';

List<Map<String, dynamic>> a2uiMessages(
  List<Map<String, dynamic>> components, {
  String surfaceId = a2uiSurfaceId,
  String catalogId = hermesCatalogV1Id,
  Map<String, dynamic>? data,
}) => [
  {
    'version': '1.0',
    'createSurface': {'surfaceId': surfaceId, 'catalogId': catalogId},
  },
  {
    'version': '1.0',
    'updateComponents': {'surfaceId': surfaceId, 'components': components},
  },
  if (data != null)
    {
      'version': '1.0',
      'updateDataModel': {'surfaceId': surfaceId, 'path': '/', 'value': data},
    },
];

SurfaceEnvelope a2uiEnvelope(
  List<Map<String, dynamic>> messages, {
  String surfaceId = a2uiSurfaceId,
  int revision = 1,
  String title = 'Option comparison',
  String fallbackText = 'Three options; B is cheapest. (as of 14:02)',
  SurfaceStatus status = SurfaceStatus.ready,
  List<String> actions = const [],
  String? catalogId = hermesCatalogV1Id,
  String rendererVersion = '1.0',
}) => SurfaceEnvelope(
  surfaceId: surfaceId,
  name: 'test_surface',
  renderer: 'a2ui',
  rendererVersion: rendererVersion,
  catalogId: catalogId,
  revision: revision,
  title: title,
  fallbackText: fallbackText,
  status: status,
  actions: actions,
  payload: {'messages': messages},
);

Map<String, dynamic> a2uiText(String id, Object text, {String? variant}) => {
  'id': id,
  'component': 'Text',
  'text': text,
  'variant': ?variant,
};

Map<String, dynamic> a2uiColumn(String id, List<String> children) => {
  'id': id,
  'component': 'Column',
  'children': children,
};

Map<String, dynamic> a2uiRow(String id, List<String> children) => {
  'id': id,
  'component': 'Row',
  'children': children,
};

Map<String, dynamic> a2uiCard(String id, String child) => {
  'id': id,
  'component': 'Card',
  'child': child,
};

Map<String, dynamic> a2uiButton(
  String id,
  String child,
  Map<String, dynamic> action, {
  String variant = 'primary',
}) => {
  'id': id,
  'component': 'Button',
  'child': child,
  'variant': variant,
  'action': action,
};

Map<String, dynamic> a2uiPath(String path) => {'@path': path};

Map<String, dynamic> a2uiCall(String name, Map<String, dynamic> args) => {
  '@call': name,
  'args': args,
};

/// A local calculator: two number fields bound to `/a` and `/b`, and their
/// sum and product computed on the device.
List<Map<String, dynamic>> a2uiCalculator({num a = 2, num b = 3}) =>
    a2uiMessages(
      [
        a2uiCard('root', 'col'),
        a2uiColumn('col', ['fa', 'fb', 'sum', 'product']),
        {
          'id': 'fa',
          'component': 'TextField',
          'label': 'First number',
          'variant': 'number',
          'value': a2uiPath('/a'),
        },
        {
          'id': 'fb',
          'component': 'TextField',
          'label': 'Second number',
          'variant': 'number',
          'value': a2uiPath('/b'),
        },
        a2uiText(
          'sum',
          a2uiCall('formatString', {
            'value': r'Sum: ${add(a: ${/a}, b: ${/b})}',
          }),
        ),
        a2uiText(
          'product',
          a2uiCall('formatNumber', {
            'value': a2uiCall('multiply', {
              'a': a2uiPath('/a'),
              'b': a2uiPath('/b'),
            }),
          }),
        ),
      ],
      data: {'a': a, 'b': b},
    );

/// One `Metric`.
Map<String, dynamic> a2uiMetric(
  String id,
  String label,
  String value, {
  String? delta,
  String? trend,
  String? caption,
}) => {
  'id': id,
  'component': 'Metric',
  'label': label,
  'value': value,
  'delta': ?delta,
  'trend': ?trend,
  'caption': ?caption,
};

/// A card of three metrics in one `Row`, with a line of text under them.
List<Map<String, dynamic>> a2uiMetricsCard() => a2uiMessages([
  a2uiCard('root', 'col'),
  a2uiColumn('col', ['row', 'note']),
  a2uiRow('row', ['m1', 'm2', 'm3']),
  a2uiMetric('m1', 'CPU', '23%', delta: '+4.2%', trend: 'up'),
  a2uiMetric('m2', 'Memory', '61%', caption: '78 of 128 GB'),
  a2uiMetric('m3', 'NAS', '87%', delta: '~3 wks left', trend: 'down'),
  a2uiText('note', 'One thing needs attention: the NAS fills in three weeks.'),
]);

/// A form: two labelled fields (the first required), a check box, and a
/// submit button that is disabled while the name is empty. Its submit event
/// is `submit_backup`.
List<Map<String, dynamic>> a2uiForm({
  String name = '',
  String time = '02:30',
}) => a2uiMessages(
  [
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['intro', 'name', 'time', 'quiet', 'buttons']),
    a2uiText('intro', 'I filled in what I could infer.'),
    {
      'id': 'name',
      'component': 'TextField',
      'label': 'Job name',
      'value': a2uiPath('/name'),
      '@checks': [
        {
          'condition': a2uiCall('required', {'value': a2uiPath('/name')}),
          'message': 'Give the job a name',
        },
      ],
    },
    {
      'id': 'time',
      'component': 'TextField',
      'label': 'Time',
      'value': a2uiPath('/time'),
    },
    {
      'id': 'quiet',
      'component': 'CheckBox',
      'label': 'Message me only if it fails',
      'value': a2uiPath('/quiet'),
    },
    a2uiRow('buttons', ['later', 'submit']),
    a2uiButton('later', 'later_label', {
      'event': {'name': 'not_now', 'context': <String, dynamic>{}},
    }, variant: 'borderless'),
    a2uiText('later_label', 'Not now'),
    {
      ...a2uiButton('submit', 'submit_label', {
        'event': {
          'name': 'submit_backup',
          'context': {
            'name': a2uiPath('/name'),
            'time': a2uiPath('/time'),
            'quiet': a2uiPath('/quiet'),
          },
        },
      }),
      '@checks': [
        {
          'condition': a2uiCall('required', {'value': a2uiPath('/name')}),
          'message': 'Give the job a name',
        },
      ],
    },
    a2uiText('submit_label', 'Create job'),
  ],
  data: {'name': name, 'time': time, 'quiet': true},
);
