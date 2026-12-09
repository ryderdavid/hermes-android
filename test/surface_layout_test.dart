// How a surface card is laid out: the title inside the container, a width cap
// on wide panes, metrics side by side that wrap when narrow, fields with
// their labels clear of the field and of each other, and readable text.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/either_material.dart';

// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;

Future<void> _pumpAt(
  WidgetTester tester,
  Size size,
  List<Map<String, dynamic>> messages, {
  String title = 'Homelab',
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final probe = await pumpA2ui(tester, a2uiEnvelope(messages, title: title));
  expect(probe.failures, isEmpty);
  expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
}

const _frame = Key('surface-card-frame');

void main() {
  testWidgets('the title is the header inside the card container', (
    tester,
  ) async {
    await _pumpAt(tester, const Size(412, 892), a2uiMetricsCard());
    final frame = tester.getRect(find.byKey(_frame));
    final title = tester.getRect(find.byKey(const Key('surface-card-title')));
    expect(frame.contains(title.topLeft), isTrue);
    expect(frame.contains(title.bottomRight), isTrue);
    // The payload's own root Card adds no second container.
    expect(
      find.descendant(of: find.byKey(_frame), matching: find.byType(Card)),
      findsNothing,
    );
    // The first metric starts below the title, inside the same frame.
    expect(tester.getTopLeft(find.text('CPU')).dy, greaterThan(title.bottom));
    expect(frame.contains(tester.getCenter(find.text('CPU'))), isTrue);
  });

  testWidgets('on a wide pane the card is capped and sits at the start', (
    tester,
  ) async {
    await _pumpAt(tester, const Size(1000, 800), a2uiMetricsCard());
    final frame = tester.getRect(find.byKey(_frame));
    expect(frame.width, surfaceCardMaxWidth);
    expect(frame.left, 16);
    // Three metrics side by side, at equal widths.
    final tops = [
      for (final label in ['CPU', 'Memory', 'NAS'])
        tester.getTopLeft(find.text(label)).dy,
    ];
    expect(tops.toSet(), hasLength(1));
    final lefts = [
      for (final label in ['CPU', 'Memory', 'NAS'])
        tester.getTopLeft(find.text(label)).dx,
    ];
    expect(lefts[0], lessThan(lefts[1]));
    expect(lefts[1], lessThan(lefts[2]));
    expect(lefts[1] - lefts[0], closeTo(lefts[2] - lefts[1], 1.5));
  });

  testWidgets('metrics wrap when the card is narrow, without overflow', (
    tester,
  ) async {
    await _pumpAt(tester, const Size(300, 800), a2uiMetricsCard());
    final cpu = tester.getTopLeft(find.text('CPU'));
    final nas = tester.getTopLeft(find.text('NAS'));
    expect(nas.dy, greaterThan(cpu.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a field label is clear of its field and of the field above', (
    tester,
  ) async {
    await _pumpAt(tester, const Size(412, 892), a2uiForm(), title: 'Backup');
    final fields = anyTextField;
    expect(fields, findsNWidgets(2));
    final first = tester.getRect(fields.at(0));
    final second = tester.getRect(fields.at(1));
    final nameLabel = tester.getRect(find.text('Job name'));
    final timeLabel = tester.getRect(find.text('Time'));
    // Each label sits wholly above its own field…
    expect(nameLabel.bottom, lessThanOrEqualTo(first.top));
    expect(timeLabel.bottom, lessThanOrEqualTo(second.top));
    // …and below the field before it, with space between the two fields.
    expect(timeLabel.top, greaterThanOrEqualTo(first.bottom));
    expect(second.top - first.bottom, greaterThanOrEqualTo(24));
    // The field is the app's filled input, not a bare underline.
    final decorator = tester.widget(
      find.descendant(
        of: fields.at(1),
        matching: findEither<InputDecorator, legacy.InputDecorator>(),
      ),
    );
    expect((decorator as dynamic).decoration.labelText, isNull);
    // The label still names the field for a screen reader.
    expect(find.bySemanticsLabel('Time'), findsWidgets);
  });

  testWidgets('a computed result is drawn at body size', (tester) async {
    await _pumpAt(tester, const Size(412, 892), a2uiCalculator(a: 80, b: 20));
    final context = tester.element(find.text('Sum: 100'));
    final size = DefaultTextStyle.of(context).style.fontSize!;
    expect(size, Theme.of(context).textTheme.bodyLarge!.fontSize);
    expect(size, greaterThanOrEqualTo(16));
  });

  testWidgets('a ready card has no state line under it', (tester) async {
    await _pumpAt(tester, const Size(412, 892), a2uiMetricsCard());
    expect(find.byKey(const Key('surface-card-status')), findsNothing);
  });

  testWidgets('the state line under a waiting card is legible', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    await pumpA2ui(
      tester,
      a2uiEnvelope(
        a2uiMetricsCard(),
        title: 'Homelab',
        status: SurfaceStatus.waiting,
      ),
    );
    final label = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('surface-card-status')),
        matching: find.byType(Text),
      ),
    );
    final context = tester.element(
      find.byKey(const Key('surface-card-status')),
    );
    final theme = Theme.of(context);
    expect(label.style!.fontSize, theme.textTheme.labelMedium!.fontSize);
    expect(label.style!.color, HermesTokens.of(context).blocked);
  });
}
