import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';

import 'golden_harness.dart';

/// Photos the user attached: squircle thumbnails in their bubbles, a
/// captioned portrait (top kept) and a landscape (leading edge kept).
const _size = Size(412, 760);

/// A [width]×[height] photo-like PNG with a marked top-left corner, so the
/// golden shows which part of the image the crop keeps.
Future<Uint8List> _photo(ColorScheme scheme, int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final w = width.toDouble();
  final h = height.toDouble();
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()..color = scheme.tertiaryContainer,
  );
  canvas.drawRect(
    Rect.fromLTWH(0, h * 0.6, w, h * 0.4),
    Paint()..color = scheme.secondary,
  );
  canvas.drawCircle(
    Offset(w * 0.2, h * 0.2),
    math(w, h) * 0.12,
    Paint()..color = scheme.primary,
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

double math(double a, double b) => a < b ? a : b;

Map<String, dynamic> _user(Uint8List png, {String? caption}) => {
  'role': 'user',
  'content': [
    if (caption != null) {'type': 'text', 'text': caption},
    {
      'type': 'image_url',
      'image_url': {'url': 'data:image/png;base64,${base64Encode(png)}'},
    },
  ],
};

Future<void> _decodeImages(WidgetTester tester) async {
  for (final element in find.byType(Image).evaluate()) {
    final image = element.widget as Image;
    await tester.runAsync(() => precacheImage(image.image, element));
  }
  await tester.pumpAndSettle();
}

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('user image squircles ${variant.name}', (tester) async {
      final scheme = variant.theme.colorScheme;
      final portrait = (await tester.runAsync(() => _photo(scheme, 300, 480)))!;
      final landscape = (await tester.runAsync(
        () => _photo(scheme, 480, 300),
      ))!;
      await pumpGolden(
        tester,
        Scaffold(
          body: SafeArea(
            child: ListView(
              children: [
                MessageBubble(
                  content: 'From the walk\n\n[Image]',
                  isUser: true,
                  metadata: _user(portrait, caption: 'From the walk'),
                ),
                MessageBubble(
                  content: '[Image]',
                  isUser: true,
                  metadata: _user(landscape),
                ),
              ],
            ),
          ),
        ),
        variant: variant,
        size: _size,
      );
      await _decodeImages(tester);
      await matchGolden(
        tester,
        'artifacts/user_image_squircles_${variant.name}.png',
      );
    });
  }
}
