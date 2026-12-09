import 'package:material_ui/material_ui.dart';

/// Gap between thumbnails in a sent-image run, and between its rows.
const double kSentImageTileGap = 8;

/// Gap between a caption (or other text) and the run of thumbnails below it.
const double kSentImageCaptionGap = 12;

/// Outer vertical space of a run with no caption above it; matches the 4 dp
/// a lone thumbnail always had, so a single image looks unchanged.
const double kSentImageRunEdge = 4;

/// A contiguous run of images in a sent user message, laid out left to
/// right in attachment order within the bubble's content width. A tile
/// starts a new row only when it does not fit on the current one; tiles
/// keep their own size, crop, gestures and semantics.
class SentImageWrap extends StatelessWidget {
  const SentImageWrap({
    required this.children,
    required this.afterText,
    super.key,
  });

  /// One tile per image, in attachment order.
  final List<Widget> children;

  /// Whether text precedes the run, which then sits [kSentImageCaptionGap]
  /// below it.
  final bool afterText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: afterText ? kSentImageCaptionGap : kSentImageRunEdge,
        bottom: kSentImageRunEdge,
      ),
      child: Wrap(
        spacing: kSentImageTileGap,
        runSpacing: kSentImageTileGap,
        children: children,
      ),
    );
  }
}
