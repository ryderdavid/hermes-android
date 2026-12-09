import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/chat_icons/chat_mark.dart';
import 'package:hermes_android/core/expressive/shapes.dart';
import 'package:hermes_android/core/utils/chat_header.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';

import 'golden_harness.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The chat app bar with the scope pill on line two (openspec
/// chat-header-scope-pill): Quick chat, a bound project, and a project
/// being bound, still (reduced motion) and at the bottom of a breath.
class _Bar extends StatelessWidget {
  const _Bar({this.project, this.binding = false, this.reduceMotion = true});

  final String? project;
  final bool binding;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    const title = 'Release 3.2 planning';
    final project = this.project;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          centerTitle: false,
          titleSpacing: 0,
          toolbarHeight: ChatTitleBlock.baseToolbarHeight,
          title: Row(
            children: [
              ChatMark(
                sessionId: 'mock',
                title: title,
                letterStyle: project == null
                    ? MarkStyle.unassigned
                    : MarkStyle.forKey(project),
                letterLabel: project ?? title,
                letterIcon: project == null ? HermesIcons.chatBubble : null,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ChatTitleBlock(
                  chatName: title,
                  project: project,
                  binding: binding,
                  quickChat: project == null,
                  connection: HeaderConnection.normal,
                  counts: null,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () {},
              icon: const Icon(HermesIcons.moreVert),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  const variants = [
    GoldenVariant('light_blue', Brightness.light, goldenBlueSeed),
    GoldenVariant('dark_blue', Brightness.dark, goldenBlueSeed),
    GoldenVariant(
      'black_blue',
      Brightness.dark,
      goldenBlueSeed,
      pureBlack: true,
    ),
  ];
  const cases = <String, _Bar>{
    'quick_chat': _Bar(),
    'project': _Bar(project: 'Hermes Android'),
    'binding_still': _Bar(project: 'Hermes Android', binding: true),
    'binding_breath': _Bar(
      project: 'Hermes Android',
      binding: true,
      reduceMotion: false,
    ),
  };
  for (final variant in variants) {
    for (final entry in cases.entries) {
      testWidgets('scope pill ${entry.key} ${variant.name}', (tester) async {
        final breathing = !entry.value.reduceMotion;
        await pumpGolden(
          tester,
          entry.value,
          variant: variant,
          size: const Size(360, 96),
          settle: !breathing,
        );
        if (breathing) {
          // pumpGolden stepped 300ms; land at the bottom of the first breath.
          await tester.pump(const Duration(milliseconds: 1100));
        }
        await matchGolden(
          tester,
          'header/chat_scope_pill_${entry.key}_${variant.name}.png',
        );
      });
    }
  }
}
