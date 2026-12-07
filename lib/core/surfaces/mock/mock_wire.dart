/// The `mock` renderer's wire format (hermes-agent `docs/ui-surfaces.md`,
/// "Mock", M2; openspec `mock-studio`). The gateway sends a sanitized node
/// tree and rule list, never markup; the app only passes them to the
/// bundled Studio page, which builds them with element and CSSOM APIs.
abstract final class MockRenderer {
  static const String id = 'mock';
  static const Set<String> versions = {'1'};
}

/// The four bundled token packs (design MS4), in the order the Studio offers
/// them.
const List<String> mockPacks = [
  'android-m3e',
  'ios-26',
  'macos-26',
  'web-saas',
];

/// The states a mock declares with `data-state` (design MS5).
enum MockState { populated, loading, empty, error }

/// The Studio's width classes (design MS4): compact below 600, medium below
/// 840, expanded from 840.
enum MockWidthClass {
  compact,
  medium,
  expanded;

  static MockWidthClass forWidth(double width) => width < 600
      ? compact
      : width < 840
      ? medium
      : expanded;
}

/// What the Studio shows a mock as: view state, never a new revision.
class MockView {
  const MockView({
    required this.pack,
    this.state = MockState.populated,
    this.widthClass = MockWidthClass.compact,
    this.dark = false,
  });

  final String pack;
  final MockState state;
  final MockWidthClass widthClass;
  final bool dark;

  MockView copyWith({
    String? pack,
    MockState? state,
    MockWidthClass? widthClass,
    bool? dark,
  }) => MockView(
    pack: pack ?? this.pack,
    state: state ?? this.state,
    widthClass: widthClass ?? this.widthClass,
    dark: dark ?? this.dark,
  );

  Map<String, dynamic> toWire() => {
    'pack': pack,
    'state': state.name,
    'width_class': widthClass.name,
    'theme': dark ? 'dark' : 'light',
  };

  @override
  bool operator ==(Object other) =>
      other is MockView &&
      other.pack == pack &&
      other.state == state &&
      other.widthClass == widthClass &&
      other.dark == dark;

  @override
  int get hashCode => Object.hash(pack, state, widthClass, dark);
}

/// The parts of a `mock` payload the app uses. The tree and rules are kept
/// as the gateway sent them and checked again by the page.
class MockPayload {
  const MockPayload({
    required this.pack,
    required this.targets,
    required this.tree,
    required this.rules,
  });

  final String pack;
  final List<String> targets;
  final List<dynamic> tree;
  final List<dynamic> rules;

  /// The payload, or `null` when it is not a mock this build can draw.
  static MockPayload? parse(Map<String, dynamic>? payload) {
    if (payload == null) return null;
    final pack = payload['pack'];
    final tree = payload['tree'];
    final rules = payload['rules'] ?? const <dynamic>[];
    if (pack is! String || !mockPacks.contains(pack)) return null;
    if (tree is! List || rules is! List) return null;
    final rawTargets = payload['targets'];
    final targets = rawTargets is List
        ? [
            for (final t in rawTargets)
              if (t is String && mockPacks.contains(t)) t,
          ]
        : <String>[];
    return MockPayload(
      pack: pack,
      targets: targets.isEmpty ? [pack] : targets,
      tree: tree,
      rules: rules,
    );
  }
}
