import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import 'canvas_wire.dart';

/// The image type the first bytes of [bytes] say it is (PNG, JPEG or WebP),
/// or `null`. The same test the gateway applies: never a file name.
String? canvasImageType(Uint8List bytes) {
  bool starts(List<int> magic, [int at = 0]) {
    if (bytes.length < at + magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[at + i] != magic[i]) return false;
    }
    return true;
  }

  if (starts(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return 'image/png';
  }
  if (starts(const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (starts(const [0x52, 0x49, 0x46, 0x46]) &&
      starts(const [0x57, 0x45, 0x42, 0x50], 8)) {
    return 'image/webp';
  }
  return null;
}

String _dataUrl(String type, Uint8List bytes) =>
    'data:$type;base64,${base64Encode(bytes)}';

/// The copy of a stored image that the page gets: a data URL of at most
/// [CanvasLimits.maxBridgeImageDataUrlBytes], so it fits one bridge message.
///
/// An image that already fits is sent as it is. A larger one is decoded,
/// scaled down and encoded again (JPEG, or PNG when it has transparency),
/// halving the long side until it fits. `null` when the bytes are not a
/// PNG, JPEG or WebP image or nothing small enough could be made. The
/// gateway keeps the original; the page never sees it.
Future<String?> canvasDisplayDataUrl(
  Uint8List bytes, {
  int maxDataUrlBytes = CanvasLimits.maxBridgeImageDataUrlBytes,
}) async {
  final type = canvasImageType(bytes);
  if (type == null) return null;
  final direct = _dataUrl(type, bytes);
  if (direct.length <= maxDataUrlBytes) return direct;

  for (var side = 1024; side >= 64; side ~/= 2) {
    final ui.Image image;
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final landscape = descriptor.width >= descriptor.height;
      final longest = landscape ? descriptor.width : descriptor.height;
      final target = longest < side ? longest : side;
      final codec = await descriptor.instantiateCodec(
        targetWidth: landscape ? target : null,
        targetHeight: landscape ? null : target,
      );
      image = (await codec.getNextFrame()).image;
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();
    } catch (_) {
      return null;
    }
    final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final width = image.width, height = image.height;
    image.dispose();
    if (rgba == null) return null;
    final pixels = rgba.buffer.asUint8List(
      rgba.offsetInBytes,
      rgba.lengthInBytes,
    );
    var transparent = false;
    for (var i = 3; i < pixels.length; i += 4) {
      if (pixels[i] != 0xFF) {
        transparent = true;
        break;
      }
    }
    final decoded = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: pixels.buffer,
      bytesOffset: pixels.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    final url = transparent
        ? _dataUrl('image/png', img.encodePng(decoded))
        : _dataUrl('image/jpeg', img.encodeJpg(decoded, quality: 80));
    if (url.length <= maxDataUrlBytes) return url;
  }
  return null;
}
