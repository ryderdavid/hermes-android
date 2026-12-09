import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_studio_protocol.dart';
import 'package:hermes_android/core/surfaces/mock/mock_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hermes_android/l10n/app_localizations.dart';
import 'fake_mock_gateway.dart';
import 'fake_studio_page.dart';

/// One Studio over a fake page, a fake gateway and a recording submit.
class StudioHarness {
  StudioHarness({Map<String, Object> prefs = const {}}) {
    SharedPreferences.setMockInitialValues(prefs);
    binding = ChatMockBinding(
      store: SurfaceStore(),
      comments: testCommentStore(),
      newController: () {
        final page = FakeStudioPage();
        pages.add(page);
        return TrustedHostController(
          backend: page,
          protocol: const MockStudioPageProtocol(),
        );
      },
    )..gateway = gateway;
    binding.submit = (text, context, {onRefused}) async {
      sends.add((text, context));
      refuse = onRefused;
      return submitOk;
    };
  }

  final gateway = FakeMockGateway();
  late final ChatMockBinding binding;
  final pages = <FakeStudioPage>[];
  final sends = <(String, Map<String, dynamic>?)>[];
  bool submitOk = true;

  /// Refuses the last send after it was written, as the gateway can.
  VoidCallback? refuse;
  SurfaceEnvelope envelope = mockEnvelope();

  FakeStudioPage get page => pages.last;

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(412, 892),
    double textScale = 1,
    SurfaceEnvelope? envelope,
    ThemeData? theme,
  }) async {
    if (envelope != null) this.envelope = envelope;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: MockScope(
            binding: binding,
            child: Builder(
              builder: (c) => MockSurfaceRenderer().buildWorkspace(
                c,
                SurfaceRenderRequest(
                  envelope: this.envelope,
                  onFailure: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// The page says ready and reports its labelled parts.
  Future<void> ready(WidgetTester tester) async {
    page.ready();
    await tester.pump();
    page.say('rendered', {
      'surface_id': envelope.surfaceId,
      'revision': envelope.revision,
      'path': 'adopted',
      'parts': [
        {'mid': 'row_1', 'label': 'Fix the flaky test'},
        {'mid': 'row_2', 'label': 'Rotate the key'},
        {'mid': 'row_3', 'label': 'Ship the build'},
      ],
    });
    await tester.pump();
  }

  /// A tap on [mid] inside the mock, as the page reports it.
  Future<void> pick(
    WidgetTester tester,
    String mid, {
    Rect box = const Rect.fromLTWH(16, 120, 300, 56),
    Map<String, String>? frame,
  }) async {
    page.say('pick', {
      'surface_id': envelope.surfaceId,
      'mid': mid,
      'label': 'Label of $mid',
      'box': {'x': box.left, 'y': box.top, 'w': box.width, 'h': box.height},
      'frame': ?frame,
    });
    await tester.pump();
    await tester.pumpAndSettle();
  }

  Future<void> commentMode(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('mock-comment-toggle')));
    await tester.pump();
  }

  /// Writes [text] in the open comment box and confirms it.
  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('mock-comment-field')), text);
    await tester.pump();
    await tester.tap(find.byKey(const Key('mock-comment-confirm')));
    await tester.pumpAndSettle();
  }

  List<Map<String, dynamic>> lastPins() =>
      (page.of('pins').last['pins'] as List).cast<Map<String, dynamic>>();
}
