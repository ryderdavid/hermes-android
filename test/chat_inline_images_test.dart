import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/utils/chat_inline_images.dart';
import 'package:hermes_android/core/utils/message_content.dart';

// 1x1 PNG. Same bytes the media-card tests decode.
const _png =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

void main() {
  group('chatDisplayPieces', () {
    test('keeps caption text and a data-url raster, not the placeholder', () {
      final pieces = chatDisplayPieces([
        {'type': 'text', 'text': 'caption'},
        {
          'type': 'image_url',
          'image_url': {'url': _png},
        },
      ]);

      expect(pieces, hasLength(2));
      expect((pieces[0] as ChatTextPiece).text, 'caption');
      final image = (pieces[1] as ChatImagePiece).image;
      expect(image.kind, ChatInlineImageKind.dataRaster);
      expect(image.showsPixels, isTrue);
      expect(decodeRasterDataUrl(image.url), isNotNull);
      // Copy/select stays text-only.
      expect(
        messageContentToText([
          {'type': 'text', 'text': 'caption'},
          {
            'type': 'image_url',
            'image_url': {'url': _png},
          },
        ]),
        'caption\n\n[Image]',
      );
    });

    test('gateway file and file: urls are paths, not a new protocol', () {
      expect(gatewayRasterPath('/out/chart.png'), '/out/chart.png');
      expect(
        gatewayRasterPath('file:///home/hermes/shot.webp'),
        '/home/hermes/shot.webp',
      );
      expect(gatewayRasterPath('~/docs/note.gif'), '~/docs/note.gif');
      expect(gatewayRasterPath(r'C:\shots\a.jpeg'), r'C:\shots\a.jpeg');
      expect(gatewayRasterPath('/out/report.pdf'), isNull);
      expect(gatewayRasterPath('https://example.invalid/a.png'), isNull);
      expect(gatewayRasterPath('/tmp/../secret.png'), isNull);
    });

    test('https and undecodable data urls stay unresolved', () {
      final https = chatDisplayPieces([
        {
          'type': 'image_url',
          'image_url': {'url': 'https://example.invalid/image.png'},
        },
      ]);
      expect(
        (https.single as ChatImagePiece).image.kind,
        ChatInlineImageKind.unresolved,
      );
      expect(decodeRasterDataUrl('data:image/png;base64,not-valid'), isNull);
      expect(decodeRasterDataUrl('data:image/svg+xml;base64,PHN2Zz4='), isNull);
    });

    test('legacy string content is left to the text renderer', () {
      expect(chatDisplayPieces('hello'), isEmpty);
      expect(chatContentHasInlineImage('hello'), isFalse);
    });
  });

  test('posted image attachment is an image part, not a bracket label', () {
    final content = postedAttachmentContent(
      text: 'look',
      fileLabel: 'Attached file',
      attachments: [
        (
          id: '1',
          name: 'shot.jpg',
          isImage: true,
          dataUrl: 'data:image/jpeg;base64,aaaa',
        ),
      ],
    );
    expect(content, isA<List>());
    final parts = content as List;
    expect(parts.first['text'], 'look');
    expect(parts.last['type'], 'image_url');
    expect(
      (parts.last['image_url'] as Map)['url'],
      'data:image/jpeg;base64,aaaa',
    );
  });

  test('history refresh keeps the posted image when the text matches', () {
    const dataUrl = 'data:image/jpeg;base64,aaaa';
    final previous = [
      {
        'role': 'user',
        'content': [
          {'type': 'text', 'text': 'look'},
          {
            'type': 'image_url',
            'image_url': {'url': dataUrl},
          },
        ],
      },
    ];
    final incoming = <Map<String, dynamic>>[
      {'role': 'user', 'content': 'look'},
    ];
    restorePostedImages(previous, incoming);
    expect(chatContentHasInlineImage(incoming.single['content']), isTrue);
  });
}
