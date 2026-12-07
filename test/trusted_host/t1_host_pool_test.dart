// The chat's one T1 host page (placement rule W3, transcript-placement P9,
// task 8.4): kept for 60 s after a workspace hands it back, reused only for
// the same page, destroyed after the grace, on background and trim memory.
// The widget side (the view moving to the parked slot and back) is in
// test/canvas/canvas_workspace_test.dart.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/trusted_host/t1_host_pool.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:hermes_android/core/trusted_host/webview_reclaim.dart';

import '../support/fake_canvas.dart';

const _canvas = 'assets/canvas/index.html';
const _other = 'assets/other/index.html';

void main() {
  late List<FakeCanvasPage> pages;
  late T1HostPool pool;

  setUp(() {
    WebViewReclaim.instance = WebViewReclaim();
    pages = [];
  });
  tearDown(() => WebViewReclaim.instance.dispose());

  T1HostPool newPool({Duration grace = T1HostPool.defaultGrace}) => T1HostPool(
    create: () {
      final page = FakeCanvasPage();
      pages.add(page);
      return TrustedHostController(backend: page);
    },
    grace: grace,
  );

  Future<void> settle(WidgetTester tester) => tester.pump();

  testWidgets('released and acquired again within the grace: the same page, '
      'not loaded again', (tester) async {
    pool = newPool();
    addTearDown(pool.dispose);
    final first = pool.acquire(_canvas);
    expect(first.reused, isFalse);
    await settle(tester);
    expect(pages.single.channelId, first.controller.channelId);
    first.release();
    expect(pool.keeping, isTrue);

    await tester.pump(const Duration(seconds: 59));
    final second = pool.acquire(_canvas);
    expect(second.reused, isTrue);
    expect(identical(second.controller, first.controller), isTrue);
    expect(pages, hasLength(1));
    expect(pool.keeping, isFalse);
    // The grace timer was stopped: still alive long after.
    await tester.pump(const Duration(minutes: 5));
    expect(pages.single.disposed, isFalse);
    second.discard();
  });

  testWidgets('after the grace the page is destroyed and the next one is new', (
    tester,
  ) async {
    pool = newPool();
    addTearDown(pool.dispose);
    pool.acquire(_canvas).release();
    await tester.pump(T1HostPool.defaultGrace);
    expect(pages.single.disposed, isTrue);
    expect(pool.hasLivePage, isFalse);
    final next = pool.acquire(_canvas);
    expect(next.reused, isFalse);
    expect(pages, hasLength(2));
    next.discard();
  });

  testWidgets('a workspace taking the page from another: the old hold lets '
      'go of nothing', (tester) async {
    pool = newPool();
    addTearDown(pool.dispose);
    final a = pool.acquire(_canvas);
    final b = pool.acquire(_canvas);
    expect(b.reused, isTrue);
    a.release();
    a.discard();
    await settle(tester);
    expect(pool.keeping, isFalse, reason: 'b still holds it');
    expect(pages.single.disposed, isFalse);
    b.discard();
    expect(pages.single.disposed, isTrue);
  });

  testWidgets('another page is never shown in the kept one', (tester) async {
    pool = newPool();
    addTearDown(pool.dispose);
    pool.acquire(_canvas).release();
    final other = pool.acquire(_other);
    expect(other.reused, isFalse);
    await settle(tester);
    expect(pages.first.disposed, isTrue);
    expect(pages, hasLength(2));
    other.discard();
  });

  testWidgets('a page that failed or stopped is not kept', (tester) async {
    pool = newPool();
    addTearDown(pool.dispose);
    final lease = pool.acquire(_canvas);
    pages.single.crash();
    await settle(tester);
    expect(lease.controller.failed, isTrue);
    lease.release();
    await settle(tester);
    expect(pages.single.disposed, isTrue);
    expect(pool.acquire(_canvas).reused, isFalse);
  });

  testWidgets('background or trim memory destroys a kept page at once, and '
      'leaves a held one to its workspace', (tester) async {
    pool = newPool();
    addTearDown(pool.dispose);
    final held = pool.acquire(_canvas);
    WebViewReclaim.instance.onTrimMemory(WebViewReclaim.defaultTrimLevel);
    expect(pages.single.disposed, isFalse);
    held.release();
    WebViewReclaim.instance.didChangeAppLifecycleState(
      AppLifecycleState.paused,
    );
    expect(pages.single.disposed, isTrue);
    expect(pool.hasLivePage, isFalse);

    pool.acquire(_canvas).release();
    WebViewReclaim.instance.onTrimMemory(WebViewReclaim.defaultTrimLevel - 1);
    expect(pages.last.disposed, isFalse);
    WebViewReclaim.instance.onTrimMemory(WebViewReclaim.defaultTrimLevel);
    expect(pages.last.disposed, isTrue);
  });

  testWidgets('with no grace a released page is destroyed', (tester) async {
    pool = newPool(grace: Duration.zero);
    addTearDown(pool.dispose);
    pool.acquire(_canvas).release();
    await settle(tester);
    expect(pages.single.disposed, isTrue);
  });

  testWidgets('disposing the pool destroys a kept page', (tester) async {
    pool = newPool();
    pool.acquire(_canvas).release();
    pool.dispose();
    await settle(tester);
    expect(pages.single.disposed, isTrue);
  });
}
