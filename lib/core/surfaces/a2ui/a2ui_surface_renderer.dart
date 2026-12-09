import 'dart:convert';

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/legacy_material.dart';
import '../surface_renderer.dart';
import '../surface_wire.dart';
import 'hermes_catalog.dart';
import 'hermes_catalog_checks.dart';
import 'hermes_payload_guard.dart';
import 'hermes_support.dart' show hermesHasUnsafeNumber;
import 'hermes_surface_scope.dart';

/// Draws renderer `a2ui` surfaces with `a2ui_flutter`, under the Hermes
/// catalog. This file and its neighbours are the only code that touches the
/// A2UI packages.
///
/// One message processor per surface is fed the envelope's complete
/// `payload.messages`. Before anything is mounted every component type is
/// checked against the catalog, because the stock renderer draws an unknown
/// type as nothing and would leave an empty card. A payload that is
/// incomplete, names another catalog, fails validation or names an unknown
/// component is reported as a failure, and the card shows the fallback text.
///
/// Hermes catalog 1.1 and version 1 are both drawn, by the same builders:
/// each surface is validated against the catalog it names.
class A2uiSurfaceRenderer implements SurfaceRenderer, SurfaceWorkspaceRenderer {
  A2uiSurfaceRenderer({CatalogImplementation? catalog})
    : catalogs = catalog == null ? hermesCatalogs : [catalog];

  /// The catalogs a surface may name; the first is used when it names none.
  final List<CatalogImplementation> catalogs;

  /// The catalog a surface that names none is drawn with.
  CatalogImplementation get catalog => catalogs.first;

  @override
  String get id => SurfaceRendererId.a2ui;

  @override
  bool supportsVersion(String version) =>
      SurfaceClientCapabilities.a2uiVersions.contains(version);

  @override
  Widget build(BuildContext context, SurfaceRenderRequest request) =>
      _A2uiSurfaceView(
        key: ValueKey<String>('a2ui:${request.envelope.surfaceId}'),
        catalogs: catalogs,
        request: request,
      );

  /// The expanded view (openspec `contextual-visual-replies`, D13): the same
  /// native surface, full width and scrollable, its content visible with no
  /// further tap.
  @override
  Widget buildWorkspace(BuildContext context, SurfaceRenderRequest request) =>
      SingleChildScrollView(
        key: ValueKey<String>('a2ui-workspace:${request.envelope.surfaceId}'),
        padding: const EdgeInsets.all(16),
        child: _A2uiSurfaceView(
          key: ValueKey<String>('a2ui:${request.envelope.surfaceId}'),
          catalogs: catalogs,
          request: request,
          expanded: true,
        ),
      );
}

/// Why a payload cannot be drawn. The codes go to the log; none carries
/// payload content.
class A2uiPayloadProblem implements Exception {
  const A2uiPayloadProblem(this.code);
  final String code;

  @override
  String toString() => 'A2uiPayloadProblem($code)';
}

/// Checks [messages] before they reach a processor: each is a v1.0 message
/// for [surfaceId], and every component names a type [catalog] has. Throws
/// [A2uiPayloadProblem] otherwise.
void guardA2uiMessages(
  List<Map<String, dynamic>> messages, {
  required String surfaceId,
  required CatalogImplementation catalog,
  bool requireCreate = true,
}) {
  // Bounds on the shape of the whole payload come first: nothing below
  // walks a structure that has not passed them.
  final structure = hermesStructureProblem(messages);
  if (structure != null) throw A2uiPayloadProblem(structure);
  var created = false;
  for (final message in messages) {
    // No widget is given a number that is not finite or is absurdly large:
    // the chart package's axis arithmetic does not end for one.
    if (hermesHasUnsafeNumber(message)) {
      throw const A2uiPayloadProblem('number_out_of_range');
    }
    if (message['version'] != '1.0') {
      throw const A2uiPayloadProblem('unsupported_message_version');
    }
    for (final entry in message.entries) {
      if (entry.key == 'version') continue;
      // A stored surface is built from these three. Anything else an agent
      // may send (a function call to run on the device, a delete) has no
      // place in a payload and is not run.
      if (!_payloadMessageTypes.contains(entry.key)) {
        throw const A2uiPayloadProblem('unsupported_message');
      }
      final body = entry.value;
      if (body is! Map) throw const A2uiPayloadProblem('incomplete_message');
      // Every message in a surface's list is about that surface.
      if (body.containsKey('surfaceId') && body['surfaceId'] != surfaceId) {
        throw const A2uiPayloadProblem('foreign_surface_id');
      }
      if (entry.key == 'createSurface') {
        created = true;
        final catalogId = body['catalogId'];
        if (catalogId != null && catalogId != catalog.id) {
          throw const A2uiPayloadProblem('unsupported_catalog');
        }
      }
      final components = body['components'];
      if (components == null) continue;
      if (components is! List) {
        throw const A2uiPayloadProblem('incomplete_message');
      }
      for (final component in components) {
        final type = component is Map ? component['component'] : null;
        if (type is! String) {
          throw const A2uiPayloadProblem('incomplete_message');
        }
        if (!catalog.components.containsKey(type)) {
          throw const A2uiPayloadProblem('unknown_component');
        }
        final problem = hermesComponentProblem(
          component as Map,
          version1: catalog.id == hermesCatalogV1Id,
        );
        if (problem != null) {
          throw A2uiPayloadProblem('invalid_payload:$problem');
        }
      }
    }
  }
  if (requireCreate && !created) {
    throw const A2uiPayloadProblem('incomplete_messages');
  }
}

const _payloadMessageTypes = {
  'createSurface',
  'updateComponents',
  'updateDataModel',
};

/// Renderer error codes that mean the surface as drawn is wrong or partly
/// missing. Anything else (an expression that failed on a tap, a binding to
/// data that has not arrived) leaves the surface in place.
const _fatalRendererErrors = {
  'UNKNOWN_COMPONENT_TYPE',
  'UNALLOWED_PARENT',
  'UNALLOWED_CHILD',
  'VALIDATION_FAILED',
  'INVALID_RESERVED_KEY',
};

class _A2uiSurfaceView extends StatefulWidget {
  const _A2uiSurfaceView({
    required this.catalogs,
    required this.request,
    this.expanded = false,
    super.key,
  });

  final List<CatalogImplementation> catalogs;
  final SurfaceRenderRequest request;

  /// Drawn in the expanded view: row text is shown in full.
  final bool expanded;

  @override
  State<_A2uiSurfaceView> createState() => _A2uiSurfaceViewState();
}

class _A2uiSurfaceViewState extends State<_A2uiSurfaceView> {
  MessageProcessor<ComponentImplementation>? _processor;
  SurfaceModel<ComponentImplementation>? _surface;
  DataSubscription<Object?>? _dataSubscription;

  /// The catalog the mounted messages were checked and processed with.
  CatalogImplementation? _catalog;

  /// The messages the processor has been given, in order.
  List<Map<String, dynamic>> _applied = const [];

  /// The messages were last processed with the relaxed rules of a surface
  /// that is still streaming in.
  bool _relaxed = false;
  bool _failed = false;

  SurfaceEnvelope get _envelope => widget.request.envelope;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_A2uiSurfaceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.request.envelope;
    if (!identical(previous, _envelope) &&
        (previous.revision != _envelope.revision ||
            !identical(previous.payload, _envelope.payload))) {
      _load();
    }
  }

  @override
  void dispose() {
    _teardown();
    super.dispose();
  }

  void _teardown() {
    _dataSubscription?.unsubscribe();
    _dataSubscription = null;
    final surface = _surface;
    if (surface != null) hermesLinkOpeners[surface.dataModel] = null;
    _surface = null;
    _processor?.dispose();
    _processor = null;
    _catalog = null;
    _applied = const [];
    _relaxed = false;
  }

  /// The catalog a surface is drawn with: the one the envelope names, else
  /// the one its `createSurface` names, else the first. `null` when it names
  /// a catalog this build does not draw.
  CatalogImplementation? _catalogFor(
    String? envelopeCatalogId,
    List<Map<String, dynamic>> messages,
  ) {
    var id = envelopeCatalogId;
    if (id == null) {
      for (final message in messages) {
        if (message['createSurface'] case {'catalogId': final String named}) {
          id = named;
          break;
        }
      }
    }
    if (id == null) return widget.catalogs.first;
    for (final catalog in widget.catalogs) {
      if (catalog.id == id) return catalog;
    }
    return null;
  }

  void _fail(String code) {
    _failed = true;
    _teardown();
    widget.request.onFailure(code);
  }

  /// Brings the processor up to the envelope's message list: the new tail
  /// when the list only grew (a patch), otherwise from nothing.
  void _load() {
    _failed = false;
    final envelope = _envelope;
    final messages = envelope.a2uiMessages;
    if (messages == null || messages.isEmpty) {
      _fail('incomplete_messages');
      return;
    }
    final catalog = _catalogFor(envelope.catalogId, messages);
    if (catalog == null) {
      _fail('unsupported_catalog');
      return;
    }
    // A surface that has stopped streaming must be whole. What is mounted
    // may only ever have been checked with the relaxed rules, and the
    // change of status need not bring a message with it: the graph as it
    // stands is then checked under the strict ones (below).
    final settle = _relaxed && envelope.status != SurfaceStatus.streaming;
    final grows =
        _processor != null &&
        identical(_catalog, catalog) &&
        _surface != null &&
        messages.length >= _applied.length &&
        _applied.indexed.every(
          (item) => _sameMessage(messages[item.$1], item.$2),
        );
    try {
      if (grows) {
        final tail = messages.sublist(_applied.length);
        if (tail.isNotEmpty) {
          guardA2uiMessages(
            tail,
            surfaceId: envelope.surfaceId,
            catalog: catalog,
            requireCreate: false,
          );
          _process(tail);
        }
      } else {
        _teardown();
        guardA2uiMessages(
          messages,
          surfaceId: envelope.surfaceId,
          catalog: catalog,
        );
        _catalog = catalog;
        _processor = MessageProcessor<ComponentImplementation>(
          catalogs: [catalog],
          defaultVersion: A2uiProtocolVersion.v1_0,
          onAction: _onAction,
          onError: _onRendererError,
        );
        _process(messages);
        final surface = _processor!.model.getSurface(envelope.surfaceId);
        if (surface == null) {
          throw const A2uiPayloadProblem('no_surface');
        }
        _surface = surface;
        _restoreLocalState(surface);
        _dataSubscription = surface.dataModel.subscribe<Object?>(
          '/',
          (_) => _saveLocalState(),
        );
      }
      _applied = messages;
      final surface = _surface!;
      _showAnswer(surface, rebuilt: !grows);
      if (settle) {
        final problems = surface.componentsModel.validateReferences();
        if (problems.isNotEmpty) {
          throw A2uiPayloadProblem('invalid_payload:${problems.first.code}');
        }
        _relaxed = false;
      }
      hermesLinkOpeners[surface.dataModel] = _openLink;
      if (grows) _saveLocalState();
    } on A2uiPayloadProblem catch (problem) {
      _fail(problem.code);
    } catch (_) {
      // Anything the packages throw: the fallback, never a broken chat.
      _fail('renderer_exception');
    }
  }

  /// Whether two messages are the same message. A surface read again after
  /// only its status changed (a form that was answered) carries equal
  /// messages in new objects; rebuilding from them would throw away what the
  /// owner entered.
  static bool _sameMessage(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (identical(a, b)) return true;
    try {
      return jsonEncode(a) == jsonEncode(b);
    } catch (_) {
      return false;
    }
  }

  void _process(List<Map<String, dynamic>> messages) {
    // A finished surface must be whole: no dangling child, no missing root,
    // no orphan. While it is still streaming, parts may not have arrived.
    final relaxed = _envelope.status == SurfaceStatus.streaming;
    _relaxed = relaxed;
    final errors = _processor!.processMessagesWithErrors(
      messages,
      validationConfig: relaxed
          ? ValidationConfig.relaxed
          : ValidationConfig.strict,
    );
    if (errors.isNotEmpty) {
      throw A2uiPayloadProblem('invalid_payload:${errors.first.error.code}');
    }
  }

  /// An answered form shows what it was answered with in its fields, where
  /// the submit action bound a context key to a data-model path. When the
  /// form is still mounted from before the answer the fields already hold
  /// what the owner typed, and are left alone; a form drawn anew (after a
  /// scroll, a restart, or on another device) is filled from the answer.
  void _showAnswer(
    SurfaceModel<ComponentImplementation> surface, {
    required bool rebuilt,
  }) {
    final envelope = _envelope;
    if (!rebuilt || envelope.status != SurfaceStatus.answered) return;
    final answer = SurfaceAnswer.ofPayload(envelope.payload);
    if (answer == null) return;
    for (final entry in surfaceAnswerDataPaths(envelope, answer).entries) {
      try {
        surface.dataModel.set(entry.key, entry.value);
      } catch (_) {
        // A path the model cannot take: the receipt still shows the value.
      }
    }
  }

  void _restoreLocalState(SurfaceModel<ComponentImplementation> surface) {
    final saved = widget.request.localState?.read(
      _envelope.surfaceId,
      _envelope.revision,
    );
    if (saved != null) surface.dataModel.set('/', saved);
  }

  void _saveLocalState() {
    final surface = _surface;
    final store = widget.request.localState;
    if (surface == null || store == null || !mounted) return;
    final data = surface.dataModel.get('/');
    if (data is Map) {
      store.write(
        _envelope.surfaceId,
        _envelope.revision,
        Map<String, dynamic>.from(data),
      );
    }
  }

  void _onAction(A2uiRendererAction action) {
    if (!mounted || action.surfaceId != _envelope.surfaceId) return;
    widget.request.onAction?.call(
      action.name,
      Map<String, dynamic>.from(action.context),
    );
  }

  void _onRendererError(A2uiRendererError error) {
    if (!mounted || _failed) return;
    if (_fatalRendererErrors.contains(error.code) ||
        error.code.contains('CYCLE') ||
        error.code.contains('RECURS')) {
      _fail('renderer_error:${error.code}');
    }
  }

  void _openLink(Uri url) {
    if (mounted) widget.request.onOpenLink?.call(url);
  }

  @override
  Widget build(BuildContext context) {
    final surface = _surface;
    if (surface == null) return const SizedBox.shrink();
    final request = widget.request;
    return HermesSurfaceScope(
      actionsEnabled: request.actionsEnabled,
      readOnly: request.readOnly,
      inert: request.inert,
      framed: request.framed,
      trustedImageOrigins: request.trustedImageOrigins,
      fileRefBuilder: request.fileRefBuilder,
      surfaceId: _envelope.surfaceId,
      revision: _envelope.revision,
      layouts: request.layouts,
      expanded: widget.expanded,
      // surface-streaming SS8: a tap on a card still streaming does nothing.
      // Each control also shows the disabled state itself.
      child: IgnorePointer(
        ignoring: request.inert,
        child: ExcludeFocus(
          excluding: request.inert,
          // a2ui_flutter's own widgets are on the bundled Material library.
          child: LegacyMaterialBridge(
            material: true,
            child: A2uiSurface(surface: surface),
          ),
        ),
      ),
    );
  }
}
