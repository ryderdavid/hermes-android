import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/chat_icons/chat_mark.dart';
import 'package:hermes_android/core/expressive/shapes.dart';
import 'package:hermes_android/core/utils/chat_header.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';

import 'golden_harness.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The chat app bar on a narrow (320dp) phone with the thread-status
/// counters on line two (approved mock: thread-status-header-v3). Reduced
/// motion keeps the Working arc still, so the image is deterministic.
class _Bar extends StatelessWidget {
  const _Bar({required this.counts});

  final ThreadCounts? counts;

  @override
  Widget build(BuildContext context) {
    const title = 'Evaluate open source agentic chat visuals';
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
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
                letterStyle: MarkStyle.unassigned,
                letterLabel: title,
                letterIcon: HermesIcons.chatBubble,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ChatTitleBlock(
                  chatName: title,
                  project: null,
                  connection: HeaderConnection.normal,
                  counts: counts,
                  onTap: () {},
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
  ];
  const cases = <String, ThreadCounts>{
    'mixed': ThreadCounts(
      total: 10,
      running: 3,
      needYou: 1,
      failed: 1,
      done: 5,
    ),
    'finished': ThreadCounts(total: 10, done: 10),
    'one_working': ThreadCounts(total: 1, running: 1),
  };
  for (final variant in variants) {
    for (final entry in cases.entries) {
      testWidgets('thread counters ${entry.key} ${variant.name}', (
        tester,
      ) async {
        await pumpGolden(
          tester,
          _Bar(counts: entry.value),
          variant: variant,
          size: const Size(320, 96),
        );
        await matchGolden(
          tester,
          'threads/thread_counters_${entry.key}_${variant.name}.png',
        );
      });
    }
  }
}
