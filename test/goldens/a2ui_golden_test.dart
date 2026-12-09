import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/a2ui_harness.dart';
import '../support/a2ui_payloads.dart';
import 'golden_harness.dart';

/// The Hermes catalog's components, drawn from real A2UI v1.0 payloads by the
/// real renderer inside the surface card.
Widget _page(List<Widget> cards) => Scaffold(
  appBar: AppBar(title: const Text('Hermes catalog')),
  body: ListView(
    padding: const EdgeInsets.symmetric(vertical: 8),
    children: cards,
  ),
);

Widget _surface(
  String id,
  String title,
  List<Map<String, dynamic>> components, {
  Map<String, dynamic>? data,
}) => a2uiSurfaceCard(
  a2uiEnvelope(
    a2uiMessages(components, surfaceId: id, data: data),
    surfaceId: id,
    title: title,
  ),
);

Map<String, dynamic> _metric(
  String id,
  String label,
  String value, {
  String? delta,
  String? trend,
  String? caption,
}) => {
  'id': id,
  'component': 'Metric',
  'label': label,
  'value': value,
  'delta': ?delta,
  'trend': ?trend,
  'caption': ?caption,
  'weight': 1,
};

Map<String, dynamic> _status(
  String id,
  String label,
  String status, [
  String? detail,
]) => {
  'id': id,
  'component': 'StatusRow',
  'label': label,
  'status': status,
  'detail': ?detail,
};

final _pages = <String, (bool, Widget Function())>{
  'card_text': (
    true,
    () => _page([
      _surface('s_text', 'Release notes', [
        a2uiCard('root', 'col'),
        a2uiColumn('col', ['h1', 'h2', 'h3', 'body', 'cap']),
        a2uiText('h1', '# Heading one'),
        a2uiText('h2', '## Heading two'),
        a2uiText('h3', '### Heading three'),
        a2uiText(
          'body',
          'Body text sits at the chat size, so a card reads as part of the '
              'conversation and headings step down to match.',
        ),
        a2uiText('cap', 'A caption, as of 14:02', variant: 'caption'),
      ]),
    ]),
  ),
  'metric': (
    true,
    () => _page([
      _surface('s_metric', 'Homelab', [
        a2uiCard('root', 'col'),
        a2uiColumn('col', ['row1', 'row2']),
        a2uiRow('row1', ['m1', 'm2']),
        a2uiRow('row2', ['m3', 'm4']),
        _metric('m1', 'CPU', '23%', delta: '+4.2%', trend: 'up'),
        _metric('m2', 'Memory', '41 GB', delta: '-1.1 GB', trend: 'down'),
        _metric('m3', 'Uptime', '32 d', trend: 'flat', caption: 'since 27 Oct'),
        _metric('m4', 'Monthly cost', r'$1,240', caption: 'as of 14:02'),
      ]),
    ]),
  ),
  'status_row': (
    false,
    () => _page([
      _surface('s_status', 'Deploy checks', [
        a2uiCard('root', 'col'),
        a2uiColumn('col', ['s1', 's2', 's3', 's4', 's5', 's6']),
        _status('s1', 'Unit tests', 'ok', '412 passed'),
        _status('s2', 'Lint', 'warning', '3 warnings'),
        _status('s3', 'Integration tests', 'error', '2 failed'),
        _status('s4', 'Release notes', 'info', 'draft'),
        _status('s5', 'Build image', 'running'),
        _status('s6', 'Publish', 'pending'),
      ]),
    ]),
  ),
  'progress': (
    false,
    () => _page([
      _surface(
        's_progress',
        'Backup',
        [
          a2uiCard('root', 'col'),
          a2uiColumn('col', ['p1', 'p2', 'p3', 'p4']),
          {
            'id': 'p1',
            'component': 'Progress',
            'label': 'Uploading',
            'value': a2uiPath('/done'),
          },
          {
            'id': 'p2',
            'component': 'Progress',
            'label': 'Files',
            'value': 3,
            'max': 12,
          },
          {'id': 'p3', 'component': 'Progress', 'label': 'Verifying'},
          {'id': 'p4', 'component': 'Progress', 'value': 100},
        ],
        data: {'done': 62},
      ),
    ]),
  ),
  'calculator': (
    true,
    () => _page([
      a2uiSurfaceCard(
        a2uiEnvelope(a2uiCalculator(a: 12, b: 3.5), title: 'Calculator'),
      ),
    ]),
  ),
};

/// Unfolded: the pane is wider than a card's cap.
const _wideSize = Size(900, 620);

final _widePages = <String, Widget Function()>{
  'wide_metrics': () => _page([
    a2uiSurfaceCard(a2uiEnvelope(a2uiMetricsCard(), title: 'Homelab · now')),
  ]),
  'wide_form': () => _page([
    a2uiSurfaceCard(
      a2uiEnvelope(
        a2uiForm(name: 'Nightly vault backup'),
        title: 'Nightly vault backup',
        actions: ['not_now', 'submit_backup'],
      ),
    ),
  ]),
};

void main() {
  for (final variant in goldenMatrix) {
    for (final entry in _widePages.entries) {
      testWidgets('a2ui ${entry.key} ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          entry.value(),
          variant: variant,
          size: _wideSize,
        );
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        await matchGolden(
          tester,
          'surfaces/a2ui_${entry.key}_${variant.name}.png',
        );
      });
    }
  }
  for (final variant in goldenMatrix) {
    for (final entry in _pages.entries) {
      testWidgets('a2ui ${entry.key} ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          entry.value.$2(),
          variant: variant,
          settle: entry.value.$1,
        );
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        await matchGolden(
          tester,
          'surfaces/a2ui_${entry.key}_${variant.name}.png',
        );
      });
    }
  }
}
