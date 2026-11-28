/// Checks on Hermes components that a renderer makes before it draws: the
/// catalog's list limits and enumerations, and the rules its schema cannot
/// state (the gateway's `ui_surfaces/catalog_checks.py`). The gateway refuses
/// a surface that breaks one; a client checks all the same, and shows the
/// fallback text rather than part of a card.
library;

import 'hermes_data_components.dart' show HermesLimits;

final _identifier = RegExp(r'^[a-z][a-z0-9_]{0,47}$');
const _tones = {'neutral', 'ok', 'warn', 'bad', 'info'};

bool _isBinding(Object? value) => value is Map && value.containsKey('@path');

/// A literal list within [most] items (and at least [least]), or a binding.
bool _list(Object? value, {required int most, int least = 0}) {
  if (_isBinding(value)) return true;
  return value is List && value.length >= least && value.length <= most;
}

bool _enum(Object? value, Set<String> allowed) =>
    value == null || allowed.contains(value);

bool _unique(Iterable<Object?> values) {
  final seen = <Object?>{};
  for (final value in values) {
    if (!seen.add(value)) return false;
  }
  return true;
}

Iterable<Map<Object?, Object?>> _maps(Object? list) =>
    list is List ? list.whereType<Map<Object?, Object?>>() : const [];

/// The rule [component] breaks, as a short code for the log, or `null` when
/// it is within the catalog. Components the Hermes catalog did not add are
/// not looked at.
String? hermesComponentProblem(Map<Object?, Object?> component) {
  switch (component['component']) {
    case 'Metric':
      if (!_enum(component['trend'], const {'up', 'down', 'flat'})) {
        return 'enum';
      }
    case 'StatusRow':
      if (!_enum(component['status'], const {
        'ok',
        'warning',
        'error',
        'info',
        'pending',
        'running',
      })) {
        return 'enum';
      }
    case 'Badge':
      if (!_enum(component['tone'], _tones)) return 'enum';
    case 'Table':
      final columns = component['columns'];
      if (columns is! List ||
          columns.isEmpty ||
          columns.length > HermesLimits.tableColumns) {
        return 'limit';
      }
      for (final column in _maps(columns)) {
        if (!_enum(column['align'], const {'start', 'end'}) ||
            !_enum(column['format'], const {'text', 'number'})) {
          return 'enum';
        }
      }
      if (!_unique(_maps(columns).map((column) => column['key']))) {
        return 'duplicate_id';
      }
      if (!_list(component['rows'], most: HermesLimits.tableRows)) {
        return 'limit';
      }
    case 'BarList':
      if (!_list(component['items'], most: HermesLimits.barListItems)) {
        return 'limit';
      }
    case 'Sparkline':
      if (!_list(component['values'], most: HermesLimits.sparklineValues)) {
        return 'limit';
      }
    case 'Chart':
      final kind = component['kind'];
      if (!const {'line', 'bar', 'scatter', 'pie'}.contains(kind)) {
        return 'enum';
      }
      final pie = kind == 'pie';
      final series = component['series'];
      if (!_list(series, least: 1, most: pie ? 1 : HermesLimits.chartSeries)) {
        return 'limit';
      }
      for (final one in _maps(series)) {
        if (!_list(
          one['points'],
          most: pie ? HermesLimits.pieSlices : HermesLimits.chartPoints,
        )) {
          return 'limit';
        }
      }
    case 'Diagram':
      final nodes = component['nodes'];
      final edges = component['edges'] ?? const <Object?>[];
      final groups = component['groups'] ?? const <Object?>[];
      if (nodes is! List ||
          nodes.isEmpty ||
          nodes.length > HermesLimits.diagramNodes ||
          edges is! List ||
          edges.length > HermesLimits.diagramEdges ||
          groups is! List ||
          groups.length > HermesLimits.diagramGroups) {
        return 'limit';
      }
      if (!_enum(component['direction'], const {'down', 'right'})) {
        return 'enum';
      }
      final nodeIds = [for (final node in _maps(nodes)) node['id']];
      for (final node in _maps(nodes)) {
        if (!_enum(node['tone'], _tones) ||
            !_enum(node['shape'], const {'box', 'pill', 'diamond'})) {
          return 'enum';
        }
      }
      final groupIds = [for (final group in _maps(groups)) group['id']];
      if (nodeIds.any((id) => id is! String || !_identifier.hasMatch(id)) ||
          !_unique([...nodeIds, ...groupIds])) {
        return 'duplicate_id';
      }
      final known = nodeIds.toSet();
      for (final edge in _maps(edges)) {
        if (!known.contains(edge['from']) || !known.contains(edge['to'])) {
          return 'dangling_reference';
        }
      }
      final grouped = <Object?>{};
      for (final group in _maps(groups)) {
        final members = group['members'];
        if (members is! List) return 'dangling_reference';
        for (final member in members) {
          if (!known.contains(member)) return 'dangling_reference';
          if (!grouped.add(member)) return 'duplicate_id';
        }
      }
    case 'OptionCompare':
      final options = component['options'];
      if (options is! List ||
          options.length < 2 ||
          options.length > HermesLimits.compareOptions) {
        return 'limit';
      }
      if (!_unique(_maps(options).map((option) => option['id']))) {
        return 'duplicate_id';
      }
      if (_maps(options).where((o) => o['recommended'] == true).length > 1) {
        return 'duplicate_id';
      }
      for (final option in _maps(options)) {
        final points = option['points'];
        if (points is! List || points.length > HermesLimits.comparePoints) {
          return 'limit';
        }
        if (_maps(points).any((point) => !_enum(point['tone'], _tones))) {
          return 'enum';
        }
      }
    case 'DecisionCard':
      final choices = component['choices'];
      if (choices is! List ||
          choices.length < 2 ||
          choices.length > HermesLimits.decisionChoices) {
        return 'limit';
      }
      final ids = [for (final choice in _maps(choices)) choice['id']];
      if (!_unique(ids)) return 'duplicate_id';
      if (_maps(choices).any((choice) => !_enum(choice['tone'], _tones))) {
        return 'enum';
      }
      final recommendation = component['recommendation'];
      if (recommendation != null && !ids.contains(recommendation)) {
        return 'dangling_reference';
      }
    case 'CodeBlock':
      final code = component['code'];
      if (code is! String || code.length > HermesLimits.codeCharacters) {
        return 'limit';
      }
    case 'FileRef':
      if (!_enum(component['kind'], const {'file', 'image', 'artifact'})) {
        return 'enum';
      }
  }
  return null;
}
