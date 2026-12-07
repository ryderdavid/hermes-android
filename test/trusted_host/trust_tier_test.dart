// Task 8.4 (W3, W4): tiers never share a view, and each has its own profile.
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/trusted_host/trust_tier.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:hermes_android/core/widgets/trusted_host_view.dart';

import '../support/fake_platform_views.dart';

void main() {
  test('a view hosts only its own tier, and T3 is never reused', () {
    expect(TrustTier.t1.mayHost(TrustTier.t1), isTrue);
    expect(TrustTier.t2.mayHost(TrustTier.t2), isTrue);
    expect(TrustTier.t1.mayHost(TrustTier.t2), isFalse);
    expect(TrustTier.t2.mayHost(TrustTier.t1), isFalse);
    expect(TrustTier.t1.mayHost(TrustTier.t3), isFalse);
    expect(TrustTier.t3.mayHost(TrustTier.t3), isFalse);
    // T0 is native: no view ever hosts it.
    expect(TrustTier.t0.mayHost(TrustTier.t0), isFalse);
    expect(TrustTier.t1.mayHost(TrustTier.t0), isFalse);
  });

  test('each web tier has its own profile', () {
    final names = {
      for (final tier in TrustTier.values)
        if (!tier.isNative) tier.profileName,
    };
    expect(names, {'hermes-t1', 'hermes-t2', 'hermes-t3'});
  });

  testWidgets('the trusted host view is created as T1 with the T1 profile', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final views = FakeAndroidPlatformViews(
      tester,
      viewType: PlatformTrustedHostBackend.viewType,
    );
    final controller = TrustedHostController();
    addTearDown(controller.dispose);
    expect(
      (controller.backend as PlatformTrustedHostBackend).tier,
      TrustTier.t1,
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TrustedHostView(controller: controller),
      ),
    );
    expect(views.createParams[views.created.single], {
      'tier': 't1',
      'profile': 'hermes-t1',
    });
    debugDefaultTargetPlatformOverride = null;
  });
}
