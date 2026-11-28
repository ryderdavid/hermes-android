// The display copy of a stored image: small enough for one bridge message.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_images.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_messages.dart';
import 'package:image/image.dart' as img;

import '../support/fake_canvas.dart';

/// A noisy picture: it does not compress, like a photograph.
Uint8List _noise(int side, {bool alpha = false}) {
  final image = img.Image(width: side, height: side, numChannels: 4);
  var seed = 7;
  for (final pixel in image) {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    pixel
      ..r = seed & 0xff
      ..g = (seed >> 8) & 0xff
      ..b = (seed >> 16) & 0xff
      ..a = alpha && pixel.x < 4 ? 0 : 255;
  }
  return img.encodePng(image);
}

void main() {
  test('the type comes from the first bytes', () {
    expect(canvasImageType(fakePng), 'image/png');
    expect(
      canvasImageType(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])),
      'image/jpeg',
    );
    expect(
      canvasImageType(Uint8List.fromList(utf8.encode('RIFF0000WEBPVP8 '))),
      'image/webp',
    );
    expect(canvasImageType(Uint8List.fromList(utf8.encode('<svg/>'))), isNull);
    expect(canvasImageType(Uint8List.fromList(utf8.encode('GIF89a'))), isNull);
  });

  testWidgets('a small image is sent as it is', (tester) async {
    final url = await tester.runAsync(() => canvasDisplayDataUrl(fakePng));
    expect(url, 'data:image/png;base64,${base64Encode(fakePng)}');
  });

  testWidgets('a large image is scaled down to fit one bridge message', (
    tester,
  ) async {
    final big = _noise(900);
    expect(
      base64Encode(big).length,
      greaterThan(CanvasLimits.maxBridgeImageDataUrlBytes),
    );
    final url = (await tester.runAsync(() => canvasDisplayDataUrl(big)))!;
    expect(url, startsWith('data:image/jpeg;base64,'));
    expect(
      url.length,
      lessThanOrEqualTo(CanvasLimits.maxBridgeImageDataUrlBytes),
    );
    // With the envelope around it, the message is under the bridge limit.
    final message = jsonEncode({
      'v': 1,
      'channel': 'c' * 43,
      'type': 'image',
      'image_id': 'img_0123456789abcdef',
      'data_url': url,
    });
    expect(TrustedHostMessageValidator.withinLimit(message), isTrue);
    final decoded = img.decodeJpg(base64Decode(url.split(',').last))!;
    expect(decoded.width, lessThanOrEqualTo(1024));
  });

  testWidgets('transparency is kept by encoding PNG', (tester) async {
    final big = _noise(900, alpha: true);
    final url = (await tester.runAsync(() => canvasDisplayDataUrl(big)))!;
    expect(url, startsWith('data:image/png;base64,'));
    expect(
      url.length,
      lessThanOrEqualTo(CanvasLimits.maxBridgeImageDataUrlBytes),
    );
  });

  testWidgets('bytes that are not an image give nothing', (tester) async {
    final junk = Uint8List.fromList(utf8.encode('<html>${'x' * 9000}'));
    expect(await tester.runAsync(() => canvasDisplayDataUrl(junk)), isNull);
    // A PNG signature over garbage, too large to send as it is.
    final broken = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
      ...List.filled(400000, 1),
    ]);
    expect(await tester.runAsync(() => canvasDisplayDataUrl(broken)), isNull);
  });
}
