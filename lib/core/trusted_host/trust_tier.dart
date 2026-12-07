/// Trust tiers (openspec `surface-trust-tiers`, design GB-D1): T0 drawn by
/// Hermes native code, T1 pages Hermes wrote and bundled, T2 model-written
/// HTML, T3 third-party code. Which renderer has which tier is decided in
/// one place, `lib/core/surfaces/surface_renderers.dart`.
enum TrustTier {
  t0('t0'),
  t1('t1'),
  t2('t2'),
  t3('t3');

  const TrustTier(this.wire);

  /// The name sent to the native view.
  final String wire;

  /// T0 is drawn by Flutter and never gets a WebView, so it has no storage
  /// profile and no view may host it.
  bool get isNative => this == TrustTier.t0;

  /// The WebView profile this tier's views use where the device's WebView
  /// supports several (placement rule W4), so no tier can read another's
  /// storage. Each tier still clears its storage on load and teardown.
  String get profileName => 'hermes-$wire';

  /// Whether a view hosting this tier may be handed content of [content]'s
  /// tier (placement rule W3): never across tiers, never for T3, which
  /// always gets a fresh view, and never for native T0.
  bool mayHost(TrustTier content) =>
      content == this && this != TrustTier.t3 && !isNative;
}
