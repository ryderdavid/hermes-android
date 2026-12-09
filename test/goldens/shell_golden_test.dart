import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/widgets/hermes_shell.dart';
import 'package:hermes_android/core/widgets/nav_rail_preference.dart';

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
          for (var i = 1; i <= 12; i++)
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
    // Cover (floating bar + docked new chat) and unfolded (expressive rail,
    // expanded and collapsed): openspec expressive-navigation.
    for (final (form, size, railExpanded) in [
      ('phone', goldenPhoneSize, true),
      ('tablet', const Size(1280, 800), true),
      ('unfolded', const Size(884, 1000), true),
      ('unfolded_collapsed', const Size(884, 1000), false),
    ]) {
      testWidgets('shell $form ${variant.name}', (tester) async {
        navRailExpanded.value = railExpanded;
        addTearDown(() => navRailExpanded.value = true);
        await pumpGolden(
          tester,
          HermesShell(
            initialDestination: HermesDestination.home,
            badges: const {
              HermesDestination.home: 3,
              HermesDestination.activity: 1,
            },
            onNewChat: () {},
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
      await tester.tap(find.byTooltip('Add Connection'));
      await tester.pumpAndSettle();
      await matchGolden(tester, 'fields/connection_dialog_${variant.name}.png');
    });
  }
}
