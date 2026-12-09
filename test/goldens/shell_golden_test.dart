import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart' show M3EFab;
import 'package:hermes_android/core/widgets/hermes_shell.dart';

import 'app_golden_harness.dart';
import 'golden_harness.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

class _FakePane extends StatelessWidget {
  const _FakePane(this.destination);

  final HermesDestination destination;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(destination.name)),
      body: ListView(
        children: [
          for (var i = 1; i <= 4; i++)
            ListTile(
              leading: const Icon(HermesIcons.chatBubble),
              title: Text('Conversation $i'),
              subtitle: const Text('Last message preview'),
            ),
        ],
      ),
    );
  }
}

void main() {
  for (final variant in goldenMatrix) {
    for (final (form, size) in [
      ('phone', goldenPhoneSize),
      ('tablet', const Size(1280, 800)),
    ]) {
      testWidgets('shell $form ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          HermesShell(
            initialDestination: HermesDestination.home,
            badges: const {HermesDestination.activity: 3},
            builder: (context, destination) => _FakePane(destination),
          ),
          variant: variant,
          size: size,
        );
        await matchGolden(tester, 'shell/${form}_${variant.name}.png');
      });
    }

    testWidgets('connection dialog ${variant.name}', (tester) async {
      await pumpGoldenApp(tester, variant: variant);
      // M3EFab's tooltip is the library's, not a material Tooltip.
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is M3EFab && w.tooltip == 'Add Connection',
        ),
      );
      await tester.pumpAndSettle();
      await matchGolden(tester, 'fields/connection_dialog_${variant.name}.png');
    });
  }
}
