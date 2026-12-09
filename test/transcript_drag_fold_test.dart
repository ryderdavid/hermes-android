import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';

// hmy-x1qy: only the owner's own vertical drag of the outermost transcript
// folds a focused composer.
void main() {
  testWidgets('only a drag of the outer vertical list counts', (tester) async {
    final seen = <String>[];
    final outer = ScrollController();
    addTearDown(outer.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationListener<ScrollStartNotification>(
          onNotification: (notification) {
            if (isTranscriptDragStart(notification)) {
              seen.add('fold');
            } else {
              seen.add(
                'keep:${notification.depth}:${notification.metrics.axis.name}',
              );
            }
            return false;
          },
          child: ListView(
            controller: outer,
            children: [
              SizedBox(
                key: const Key('wide'),
                height: 120,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var i = 0; i < 20; i++)
                      SizedBox(width: 120, child: Text('cell $i')),
                  ],
                ),
              ),
              SizedBox(
                key: const Key('inner'),
                height: 160,
                child: ListView(
                  children: [
                    for (var i = 0; i < 20; i++)
                      SizedBox(height: 40, child: Text('inner $i')),
                  ],
                ),
              ),
              for (var i = 0; i < 40; i++)
                SizedBox(height: 60, child: Text('row $i')),
            ],
          ),
        ),
      ),
    );

    outer.jumpTo(100);
    await tester.pumpAndSettle();
    expect(seen, ['keep:0:vertical'], reason: 'a jump is not a drag');
    seen.clear();

    await tester.drag(find.text('row 2'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(seen, ['fold']);
    seen.clear();

    outer.jumpTo(0);
    await tester.pumpAndSettle();
    seen.clear();
    await tester.drag(find.byKey(const Key('wide')), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(seen, ['keep:1:horizontal']);
    seen.clear();

    await tester.drag(find.byKey(const Key('inner')), const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(seen, ['keep:1:vertical']);
  });
}
