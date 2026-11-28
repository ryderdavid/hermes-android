import 'package:hermes_android/core/surfaces/surface_wire.dart';

/// A2UI v1.0 payload builders for tests: wire JSON exactly as the gateway
/// would put it in an envelope's `payload.messages`.
const a2uiSurfaceId = 's_9f2c41a07b3e';

List<Map<String, dynamic>> a2uiMessages(
  List<Map<String, dynamic>> components, {
  String surfaceId = a2uiSurfaceId,
  String catalogId = hermesCatalogId,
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
  String? catalogId = hermesCatalogId,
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
