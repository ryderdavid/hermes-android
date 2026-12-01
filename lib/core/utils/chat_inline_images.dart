import 'dart:convert';
import 'dart:typed_data';

import '../surfaces/a2ui/hermes_image.dart';
import 'message_content.dart';
import 'posted_attachments.dart';

/// Visible fallback when an image part cannot be decoded. Copy/select may
/// still use this string; a bubble that has pixels must not show it.
const chatInlineImageFallback = '[Image]';

enum ChatInlineImageKind {
  /// `data:image/(png|jpeg|jpg|gif|webp);base64,...` — draw with [Image.memory].
  dataRaster,

  /// Gateway-host path. Bytes come from [MediaArtifactCard] / RemoteFiles,
  /// never from the phone's disk and never from a new URL scheme.
  gatewayPath,

  /// http(s) without an existing safe loader, or bytes that fail the raster
  /// checks. Show [chatInlineImageFallback] only.
  unresolved,
}

class ChatInlineImage {
  const ChatInlineImage({
    required this.url,
    required this.kind,
    this.gatewayPath,
  });

  final String url;
  final ChatInlineImageKind kind;
  final String? gatewayPath;

  bool get showsPixels =>
      kind == ChatInlineImageKind.dataRaster ||
      kind == ChatInlineImageKind.gatewayPath;
}

sealed class ChatDisplayPiece {}

class ChatTextPiece extends ChatDisplayPiece {
  ChatTextPiece(this.text);

  final String text;
}

class ChatImagePiece extends ChatDisplayPiece {
  ChatImagePiece(this.image);

  final ChatInlineImage image;
}

/// One entry of a sent message's drawn content: a text piece, or a run of
/// contiguous images that wraps as one group ([SentImageWrap]).
sealed class SentMessageSegment {}

class SentTextSegment extends SentMessageSegment {
  SentTextSegment(this.piece);

  final ChatTextPiece piece;
}

class SentImageRunSegment extends SentMessageSegment {
  SentImageRunSegment(this.images, {required this.afterText});

  /// The run's images, in attachment order.
  final List<ChatInlineImage> images;

  /// Whether drawn text precedes the run (caption clearance applies).
  final bool afterText;
}

/// Groups [pieces] into text segments and runs of contiguous images, in
/// order. Text that draws nothing ([isBlank]) neither splits a run nor counts
/// as a caption.
List<SentMessageSegment> groupSentImageRuns(
  List<ChatDisplayPiece> pieces, {
  required bool Function(ChatTextPiece piece) isBlank,
}) {
  final segments = <SentMessageSegment>[];
  List<ChatInlineImage>? run;
  for (final piece in pieces) {
    switch (piece) {
      case ChatTextPiece():
        if (isBlank(piece)) continue;
        run = null;
        segments.add(SentTextSegment(piece));
      case ChatImagePiece():
        if (run == null) {
          run = <ChatInlineImage>[];
          segments.add(
            SentImageRunSegment(
              run,
              afterText:
                  segments.isNotEmpty && segments.last is SentTextSegment,
            ),
          );
        }
        run.add(piece.image);
    }
  }
  return segments;
}

const _rasterExtensions = {'png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp', 'tiff'};

final _dataRaster = RegExp(
  r'^data:image/(png|jpeg|jpg|gif|webp);base64,',
  caseSensitive: false,
);

final _windowsPath = RegExp(r'^[A-Za-z]:[\\/]');

/// Ordered text and image pieces for a multimodal `content` list.
///
/// A non-list (legacy string) returns empty so the caller keeps its existing
/// string renderer. Image parts are not converted to the `[Image]` placeholder
/// here — that string is only the undecodable fallback.
List<ChatDisplayPiece> chatDisplayPieces(dynamic content) {
  if (content is! List) return const [];
  final pieces = <ChatDisplayPiece>[];
  for (final part in content) {
    if (_isImagePart(part)) {
      final caption = part is Map ? part['text'] : null;
      if (caption is String && caption.trim().isNotEmpty) {
        final text = stripToolResultText(messageContentToText(caption));
        if (text.isNotEmpty) pieces.add(ChatTextPiece(text));
      }
      pieces.add(ChatImagePiece(_imageFromPart(part as Map)));
      continue;
    }
    final text = stripToolResultText(messageContentToText(part));
    if (text.isNotEmpty) pieces.add(ChatTextPiece(text));
  }
  return pieces;
}

bool chatContentHasInlineImage(dynamic content) =>
    chatDisplayPieces(content).any((piece) => piece is ChatImagePiece);

bool _isImagePart(dynamic part) {
  if (part is! Map) return false;
  final type = part['type']?.toString() ?? '';
  return type.contains('image') ||
      part.containsKey('image_url') ||
      part.containsKey('image');
}

ChatInlineImage _imageFromPart(Map<dynamic, dynamic> part) {
  final url = _urlFromImagePart(part);
  if (url == null) {
    return const ChatInlineImage(url: '', kind: ChatInlineImageKind.unresolved);
  }
  if (_dataRaster.hasMatch(url)) {
    return ChatInlineImage(url: url, kind: ChatInlineImageKind.dataRaster);
  }
  final path = gatewayRasterPath(url);
  if (path != null) {
    return ChatInlineImage(
      url: url,
      kind: ChatInlineImageKind.gatewayPath,
      gatewayPath: path,
    );
  }
  return ChatInlineImage(url: url, kind: ChatInlineImageKind.unresolved);
}

String? _urlFromImagePart(Map<dynamic, dynamic> part) {
  final imageUrl = part['image_url'];
  if (imageUrl is String && imageUrl.trim().isNotEmpty) return imageUrl.trim();
  if (imageUrl is Map) {
    final url = imageUrl['url'];
    if (url is String && url.trim().isNotEmpty) return url.trim();
  }
  final image = part['image'];
  if (image is String && image.trim().isNotEmpty) return image.trim();
  if (image is Map) {
    final url = image['url'] ?? image['path'];
    if (url is String && url.trim().isNotEmpty) return url.trim();
  }
  final source = part['source'];
  if (source is Map) {
    final data = source['data'];
    if (data is String && data.trim().isNotEmpty) {
      final trimmed = data.trim();
      if (trimmed.startsWith('data:')) return trimmed;
      final media =
          source['media_type']?.toString() ??
          source['mediaType']?.toString() ??
          'image/png';
      if (media.startsWith('image/')) return 'data:$media;base64,$trimmed';
    }
    final url = source['url'];
    if (url is String && url.trim().isNotEmpty) return url.trim();
  }
  return null;
}

/// Absolute, `~/`, Windows, or `file:` raster path on the gateway host.
/// http(s) is never a gateway path — there is no safe image loader for an
/// arbitrary URL, so those stay unresolved.
String? gatewayRasterPath(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty || trimmed.contains('..')) return null;
  String? path;
  final lower = trimmed.toLowerCase();
  if (lower.startsWith('file:')) {
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme.toLowerCase() != 'file') return null;
    if (uri.path.isEmpty) return null;
    path = uri.path;
  } else if (trimmed.startsWith('/') ||
      trimmed.startsWith('~/') ||
      _windowsPath.hasMatch(trimmed)) {
    path = trimmed;
  } else {
    return null;
  }
  final filename = path.split(RegExp(r'[/\\]')).last;
  final dot = filename.lastIndexOf('.');
  if (dot <= 0 || dot == filename.length - 1) return null;
  final ext = filename.substring(dot + 1).toLowerCase();
  if (!_rasterExtensions.contains(ext)) return null;
  return path;
}

/// Decoded raster bytes, or null when the URL is not a bounded raster.
/// Header size is checked before the widget ever builds an image.
Uint8List? decodeRasterDataUrl(String url) {
  final trimmed = url.trim();
  if (!_dataRaster.hasMatch(trimmed)) return null;
  final comma = trimmed.indexOf(',');
  if (comma < 0 || comma + 1 >= trimmed.length) return null;
  final encoded = trimmed.substring(comma + 1).replaceAll(RegExp(r'\s'), '');
  if (encoded.length > hermesInlineImageMaxBytes ~/ 3 * 4 + 4) return null;
  try {
    final bytes = base64.decode(base64.normalize(encoded));
    if (bytes.isEmpty || bytes.length > hermesInlineImageMaxBytes) return null;
    if (!hermesImageSizeAllowed(hermesImagePixelSize(bytes))) return null;
    return bytes;
  } catch (_) {
    return null;
  }
}

/// What a posted message should show for composer attachments.
///
/// Images become `image_url` parts so the bubble draws pixels. Other files
/// keep a short text label. A data URL is required for an image; without one
/// the image cannot be drawn and falls back to the file label.
dynamic postedAttachmentContent({
  required String text,
  required List<({String id, String name, bool isImage, String? dataUrl})>
  attachments,
  required String fileLabel,
}) {
  final parts = <Map<String, dynamic>>[];
  if (text.trim().isNotEmpty) {
    parts.add({'type': 'text', 'text': text.trim()});
  }
  for (final attachment in attachments) {
    final dataUrl = attachment.dataUrl;
    if (attachment.isImage &&
        dataUrl != null &&
        dataUrl.startsWith('data:image/')) {
      parts.add({
        'type': 'image_url',
        'image_url': {'url': dataUrl},
      });
      continue;
    }
    parts.add({
      'type': 'text',
      'text': '[$fileLabel: ${attachment.name}]',
    });
  }
  if (parts.isEmpty) return text;
  if (parts.length == 1 && parts.first['type'] == 'text') {
    return parts.first['text'];
  }
  return parts;
}

/// Keep pixels on a user row when a history refresh replaces it with text.
void restorePostedImages(
  List<Map<String, dynamic>> previous,
  List<Map<String, dynamic>> incoming,
) {
  Map<String, dynamic>? source;
  for (final message in previous.reversed) {
    if (message['role'] != 'user') continue;
    if (chatContentHasInlineImage(message['content'])) {
      source = message;
      break;
    }
  }
  if (source == null) return;
  final sourceText = messageContentToText(
    _textOnlyContent(source['content']),
  );
  for (final message in incoming.reversed) {
    if (message['role'] != 'user') continue;
    if (chatContentHasInlineImage(message['content'])) return;
    final incomingText = messageContentToText(message['content']);
    // A turn with attachments goes out as caption + the gateway's `@file:`
    // refs, and the gateway may store it expanded with its context footer.
    // Match that against the exact prompt this row recorded at send, and
    // show the typed caption rather than the model-only text.
    final postedPrompt = source['_posted_prompt'];
    final matchesPosted =
        postedPrompt is String &&
        postedPromptMatches(incomingText, postedPrompt);
    if (incomingText != sourceText && !matchesPosted) return;
    final images = chatDisplayPieces(source['content'])
        .whereType<ChatImagePiece>()
        .map(
          (piece) => {
            'type': 'image_url',
            'image_url': {'url': piece.image.url},
          },
        )
        .toList();
    if (images.isEmpty) return;
    final text = (matchesPosted ? sourceText : incomingText).trim();
    final index = incoming.indexOf(message);
    incoming[index] = Map<String, dynamic>.from(message)
      ..['content'] = [
        if (text.isNotEmpty) {'type': 'text', 'text': text},
        ...images,
      ];
    if (matchesPosted) incoming[index]['_posted_prompt'] = postedPrompt;
    return;
  }
}

dynamic _textOnlyContent(dynamic content) {
  if (content is! List) return content;
  return [
    for (final part in content)
      if (part is! Map ||
          !(part['type']?.toString().contains('image') ?? false) &&
              !part.containsKey('image_url'))
        part,
  ];
}
