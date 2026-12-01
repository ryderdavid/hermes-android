import 'chat_inline_images.dart';
import 'message_content.dart';

/// One composer attachment the app itself uploaded with `file.attach`.
///
/// [gatewayPath] is the `path` from that call's own receipt, never a path
/// read out of message text, so replay can only fetch files this device
/// attached.
class PostedAttachmentItem {
  const PostedAttachmentItem({
    required this.name,
    required this.isImage,
    this.gatewayPath,
  });

  final String name;
  final bool isImage;
  final String? gatewayPath;

  Map<String, dynamic> toJson() => {
    'name': name,
    'is_image': isImage,
    if (gatewayPath != null) 'path': gatewayPath,
  };

  static PostedAttachmentItem? fromJson(Object? json) {
    if (json is! Map) return null;
    final name = json['name'];
    final isImage = json['is_image'];
    final path = json['path'];
    if (name is! String || isImage is! bool) return null;
    return PostedAttachmentItem(
      name: name,
      isImage: isImage,
      gatewayPath: path is String && path.isNotEmpty ? path : null,
    );
  }
}

/// What this device sent for one turn with attachments: the exact wire
/// [prompt] (typed caption plus the gateway's `@file:` refs), the typed
/// [caption] alone, and the attachments in order.
class PostedAttachmentRecord {
  const PostedAttachmentRecord({
    required this.prompt,
    required this.caption,
    required this.items,
    required this.createdAtMs,
  });

  final String prompt;
  final String caption;
  final List<PostedAttachmentItem> items;
  final int createdAtMs;

  Map<String, dynamic> toJson() => {
    'prompt': prompt,
    'caption': caption,
    'items': [for (final item in items) item.toJson()],
    'created_at_ms': createdAtMs,
  };

  static PostedAttachmentRecord? fromJson(Object? json) {
    if (json is! Map) return null;
    final prompt = json['prompt'];
    final caption = json['caption'];
    final items = json['items'];
    final createdAt = json['created_at_ms'];
    if (prompt is! String ||
        prompt.trim().isEmpty ||
        caption is! String ||
        items is! List ||
        createdAt is! int) {
      return null;
    }
    final parsed = [
      for (final item in items) ?PostedAttachmentItem.fromJson(item),
    ];
    if (parsed.isEmpty || parsed.length != items.length) return null;
    return PostedAttachmentRecord(
      prompt: prompt,
      caption: caption,
      items: parsed,
      createdAtMs: createdAt,
    );
  }
}

/// Footers the gateway appends after expanding `@file:` refs
/// (`agent/context_references.py`). Only these exact separators, directly
/// after the app's own wire prompt, count as the same message.
const _gatewayContextFooters = [
  '\n\n--- Context Warnings ---\n',
  '\n\n--- Attached Context ---\n\n',
];

/// Whether a stored user row's [stored] text is the [prompt] this device
/// sent, as the gateway persisted it (verbatim, or with its context footer).
///
/// This is an exact-prefix comparison against a prompt the app recorded at
/// send, which contains the gateway-minted attachment refs; it never
/// classifies text by pattern.
bool postedPromptMatches(String stored, String prompt) {
  final wire = prompt.trim();
  if (wire.isEmpty) return false;
  final text = stored.trim();
  if (text == wire) return true;
  for (final footer in _gatewayContextFooters) {
    if (text.startsWith('$wire$footer')) return true;
  }
  return false;
}

/// Display content for a posted turn: the typed caption, then each
/// attachment in order. Images with a gateway raster path become structured
/// `image_url` parts (downloaded through the files client); anything else
/// keeps the short file label.
dynamic postedRecordContent(
  PostedAttachmentRecord record, {
  required String fileLabel,
}) {
  final parts = <Map<String, dynamic>>[];
  final caption = record.caption.trim();
  if (caption.isNotEmpty) parts.add({'type': 'text', 'text': caption});
  for (final item in record.items) {
    final path = item.gatewayPath;
    if (item.isImage && path != null && gatewayRasterPath(path) != null) {
      parts.add({
        'type': 'image_url',
        'image_url': {'url': path},
      });
      continue;
    }
    parts.add({'type': 'text', 'text': '[$fileLabel: ${item.name}]'});
  }
  if (parts.length == 1 && parts.first['type'] == 'text') {
    return parts.first['text'];
  }
  return parts;
}

/// Replaces stored user rows that are this device's own attachment turns
/// with caption + attachment content. Each record claims at most one row,
/// matched oldest first; rows that already carry images, typed gateway rows
/// (`display_kind`) and any text that is not exactly a recorded prompt are
/// left untouched.
void applyPostedAttachmentRecords(
  List<Map<String, dynamic>> rows,
  List<PostedAttachmentRecord> records, {
  required String fileLabel,
}) {
  if (records.isEmpty) return;
  final unused = List<PostedAttachmentRecord>.from(records)
    ..sort((a, b) => a.createdAtMs.compareTo(b.createdAtMs));
  for (var index = 0; index < rows.length && unused.isNotEmpty; index++) {
    final row = rows[index];
    if (row['role'] != 'user') continue;
    final kind = row['display_kind'];
    if (kind != null && kind.toString().isNotEmpty) continue;
    final content = row['content'];
    if (chatContentHasInlineImage(content)) continue;
    final text = messageContentToText(content);
    final match = unused.indexWhere(
      (record) => postedPromptMatches(text, record.prompt),
    );
    if (match < 0) continue;
    final record = unused.removeAt(match);
    rows[index] = Map<String, dynamic>.from(row)
      ..['content'] = postedRecordContent(record, fileLabel: fileLabel)
      ..['_posted_prompt'] = record.prompt;
  }
}
