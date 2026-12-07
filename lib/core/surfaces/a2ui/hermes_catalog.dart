import 'dart:convert';

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:json_schema_builder/json_schema_builder.dart' show Schema;

import '../surface_wire.dart';
import 'hermes_catalog_v1.g.dart';
import 'hermes_components.dart';
import 'hermes_functions.dart';

/// Opens a link for the surface whose data model is the key. Set by the
/// surface view while it is mounted; the catalog itself is shared.
final Expando<void Function(Uri url)> hermesLinkOpeners = Expando();

/// The schemes a surface may open. The basic catalog also allows `mailto`
/// and `tel`; Hermes surfaces open web links only.
const hermesLinkSchemes = {'http', 'https'};

/// The Hermes catalog document as the gateway publishes it, parsed.
final CatalogApi hermesCatalogDocument = Catalog.fromJson(
  Map<String, Object?>.from(jsonDecode(hermesCatalogV1Json) as Map),
  expectedCatalogId: hermesCatalogId,
);

/// The fields catalog 1.1 made required on its quantitative components.
const _honestyFields = {'provenance', 'unit', 'as_of'};

/// Catalog version 1 as this build reads it: the 1.1 document under the v1
/// id, with the honesty fields optional again and without `Sequence`, which
/// version 1.1 added (the gateway refuses it to a viewer of version 1
/// only). Version 1.1 only adds, so every surface written under version 1
/// validates against it and is drawn by the same builders (it then shows
/// "Source not stated").
final CatalogApi hermesCatalogV1Document = Catalog.fromJson(
  _asVersion1(jsonDecode(hermesCatalogV1Json) as Map<String, dynamic>),
  expectedCatalogId: hermesCatalogV1Id,
);

/// The components catalog version 1.1 added.
const hermesVersion11Components = {'Sequence'};

Map<String, Object?> _asVersion1(Map<String, dynamic> document) {
  final components = Map<String, dynamic>.from(document['components'] as Map)
    ..removeWhere((name, _) => hermesVersion11Components.contains(name));
  for (final name in const ['Chart', 'Metric', 'Sparkline']) {
    final schema = Map<String, dynamic>.from(components[name] as Map);
    schema['required'] = [
      for (final field in schema['required'] as List)
        if (!_honestyFields.contains(field)) field,
    ];
    components[name] = schema;
  }
  // Nor may a v1 surface name it where any component is allowed.
  final defs = Map<String, dynamic>.from(document[r'$defs'] as Map);
  final any = Map<String, dynamic>.from(defs['anyComponent'] as Map);
  any['oneOf'] = [
    for (final ref in any['oneOf'] as List)
      if (!hermesVersion11Components.any(
        (name) => (ref as Map)[r'$ref'] == '#/components/$name',
      ))
        ref,
  ];
  defs['anyComponent'] = any;
  return {
    ...document,
    'catalogId': hermesCatalogV1Id,
    'components': components,
    r'$defs': defs,
  };
}

/// The Hermes catalog, version 1.1, ready to draw: every component and
/// function the document declares, each with this build's implementation.
///
/// Component and function names, properties and argument schemas are taken
/// from the document, so the app cannot drift from the gateway without
/// regenerating `hermes_catalog_v1.g.dart`. A name in the document that this
/// build has no implementation for throws here, which the catalog test
/// catches, unless it is one of [hermesPendingComponents].
final CatalogImplementation hermesCatalog = _build(hermesCatalogDocument);

/// Catalog version 1, drawn by the same builders as [hermesCatalog].
final CatalogImplementation hermesCatalogV1 = _build(hermesCatalogV1Document);

/// The catalogs a surface may name, in the order of [hermesCatalogIds].
final List<CatalogImplementation> hermesCatalogs = [
  hermesCatalog,
  hermesCatalogV1,
];

/// Components the catalog document declares that this build does not draw
/// yet (none today; `Sequence` was one until hmy-b9hc.3.5). They are left
/// out of the implementation, so a surface that uses one is refused as an
/// unknown component and its card shows the fallback text, as for any other.
const hermesPendingComponents = <String>{};

CatalogImplementation _build(CatalogApi document) {
  final basicFunctions = BasicCatalog.v1_0().functions;
  return CatalogImplementation(
    id: document.id,
    components: [
      for (final api in document.components.values)
        if (!(hermesPendingComponents.contains(api.name) &&
            !hermesComponentBuilders.containsKey(api.name)))
          ComponentImplementation(
            name: api.name,
            schema: api.schema,
            allowedParents: api.allowedParents,
            allowedChildren: api.allowedChildren,
            builder:
                hermesComponentBuilders[api.name] ??
                (throw StateError(
                  'Hermes catalog component "${api.name}" has no builder',
                )),
          ),
    ],
    functions: [
      for (final api in document.functions.values)
        if (api.name == 'openUrl')
          _OpenUrlFunction(api)
        else if (hermesArithmetic[api.name] case final body?)
          _ArithmeticFunction(api, body)
        else
          basicFunctions[api.name] ??
              (throw StateError(
                'Hermes catalog function "${api.name}" has no implementation',
              )),
    ],
    schemaId: document.schemaId,
    title: document.title,
    description: document.description,
    protocolVersion: document.protocolVersion ?? A2uiProtocolVersion.v1_0,
    instructions: document.instructions,
    definitions: document.definitions,
  );
}

/// One arithmetic function. Its argument schema is left open on the device:
/// the catalog's rule is that a numeric string counts as its number and
/// anything else counts as 0, so no argument is ever refused.
class _ArithmeticFunction extends FunctionImplementation {
  _ArithmeticFunction(FunctionApi api, this._body)
    : super(
        name: api.name,
        argumentSchema: Schema.object(),
        returnType: api.returnType,
        description: api.description,
        allowedCallers: api.declaredAllowedCallers,
      );

  final num Function(Map<String, dynamic> args) _body;

  @override
  Object? execute(
    Map<String, dynamic> args,
    DataContext context, [
    CancellationSignal? cancellationSignal,
  ]) => _body({
    for (final entry in args.entries)
      entry.key: entry.value is ResolvedBinding<Object?>
          ? (entry.value as ResolvedBinding<Object?>).value
          : entry.value,
  });
}

/// `openUrl`: only inside a user activation (a tap), and only for web links.
class _OpenUrlFunction extends FunctionImplementation {
  _OpenUrlFunction(FunctionApi api)
    : super(
        name: api.name,
        argumentSchema: api.argumentSchema,
        returnType: api.returnType,
        description: api.description,
        allowedCallers: AllowedCallers.rendererOnly,
        requiresUserActivation: true,
      );

  @override
  Object? execute(
    Map<String, dynamic> args,
    DataContext context, [
    CancellationSignal? cancellationSignal,
  ]) {
    // The catalog invoker already refuses a call outside a user activation;
    // this holds even if that check is ever relaxed.
    if (!context.isUserActivated) {
      throw A2uiExpressionError('openUrl needs a tap', expression: 'openUrl');
    }
    final uri = hermesLinkTarget(args['url']);
    if (uri == null) {
      throw A2uiExpressionError(
        'openUrl refused: not a web link',
        expression: 'openUrl',
      );
    }
    final open = hermesLinkOpeners[context.dataModel];
    if (open == null) {
      throw A2uiExpressionError(
        'openUrl has no handler',
        expression: 'openUrl',
      );
    }
    open(uri);
    return null;
  }
}

/// The web link [url] names, or `null` when it is not an absolute `http` or
/// `https` URL with a host.
Uri? hermesLinkTarget(Object? url) {
  if (url is! String) return null;
  final uri = Uri.tryParse(url.trim());
  if (uri == null ||
      !uri.isAbsolute ||
      !hermesLinkSchemes.contains(uri.scheme.toLowerCase()) ||
      uri.host.isEmpty) {
    return null;
  }
  return uri;
}
