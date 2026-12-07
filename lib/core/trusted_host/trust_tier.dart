/// Trust tiers of web content (openspec `surface-trust-tiers`): T1 pages
/// Hermes wrote and bundled, T2 model-written HTML, T3 third-party code.
enum TrustTier {
  t1('t1'),
  t2('t2'),
  t3('t3');

  const TrustTier(this.wire);

  /// The name sent to the native view.
  final String wire;

  /// The WebView profile this tier's views use where the device's WebView
  /// supports several (placement rule W4), so no tier can read another's
  /// storage. Each tier still clears its storage on load and teardown.
  String get profileName => 'hermes-$wire';

  /// Whether a view hosting this tier may be handed content of [content]'s
  /// tier (placement rule W3): never across tiers, and never for T3, which
  /// always gets a fresh view.
  bool mayHost(TrustTier content) => content == this && this != TrustTier.t3;
}
