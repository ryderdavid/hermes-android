/// Remembers where a renderer placed the parts of a surface, so the next
/// revision of that surface can keep them where they were (openspec
/// `hermes-catalog-v1-1`, design C3-D5).
///
/// It is held beside the local state store, above the transcript, so a
/// surface that scrolls away or is rebuilt keeps its basis. Entries are
/// kept per surface id and per part (a component id), in memory only, and
/// the oldest surfaces are dropped past [maxSurfaces].
class SurfaceLayoutMemory {
  SurfaceLayoutMemory({this.maxSurfaces = 40});

  /// The most surfaces remembered; the least recently drawn go first.
  final int maxSurfaces;

  final Map<String, Map<String, _Placed>> _surfaces = {};

  /// The placement to keep when drawing [part] of [surfaceId] at
  /// [revision]: the one drawn for the last earlier revision. Drawing the
  /// same revision again gets the same basis, so a rebuild, a stream of
  /// patches or a second view never drifts. `null` for a first draw, or
  /// for a revision older than the one remembered.
  T? basis<T>(String surfaceId, String part, int revision) {
    final placed = _touch(surfaceId)?[part];
    if (placed == null) return null;
    if (placed.revision == revision) return placed.basis as T?;
    if (placed.revision < revision) return placed.placement as T?;
    return null;
  }

  /// Records the [placement] drawn for [part] of [surfaceId] at
  /// [revision], from [basis].
  void remember<T>(
    String surfaceId,
    String part,
    int revision, {
    required T placement,
    required T? basis,
  }) {
    final parts = _touch(surfaceId) ?? (_surfaces[surfaceId] = {});
    final placed = parts[part];
    if (placed != null && placed.revision > revision) return;
    parts[part] = _Placed(revision, placement, basis);
    while (_surfaces.length > maxSurfaces) {
      _surfaces.remove(_surfaces.keys.first);
    }
  }

  /// Forgets [surfaceId]: it was removed.
  void remove(String surfaceId) => _surfaces.remove(surfaceId);

  /// Moves [surfaceId] to the most recently used end.
  Map<String, _Placed>? _touch(String surfaceId) {
    final parts = _surfaces.remove(surfaceId);
    if (parts != null) _surfaces[surfaceId] = parts;
    return parts;
  }
}

class _Placed {
  const _Placed(this.revision, this.placement, this.basis);
  final int revision;
  final Object? placement;

  /// What [placement] was laid out from.
  final Object? basis;
}
