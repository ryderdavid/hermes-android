import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'mock_wire.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Reads one poster's PNG by reference; `null` when it cannot be had.
typedef MockPosterLoader = Future<Uint8List?> Function(String posterId);

/// The transcript row of a mock (design MS8): a strip of static posters of
/// its first target pack at compact width (populated, empty, error), with
/// no WebView and no two-dimensional gesture. Its height is known from the
/// poster aspect before any image arrives. When the Mac's posters cannot be
/// shown the card shows the strip the phone drew itself ([captured], design
/// MS8a), the same way; failing both, the mock's text fallback and Open
/// Studio.
class MockPosterCard extends StatefulWidget {
  const MockPosterCard({
    required this.fallbackText,
    required this.strip,
    required this.load,
    this.captured,
    this.onOpen,
    super.key,
  });

  final String fallbackText;

  /// The three posters, or `null` when the worker has none to show.
  final List<MockPoster>? strip;
  final MockPosterLoader load;

  /// The strip the phone drew itself, one PNG per state, or `null`. The
  /// Mac's posters win once they load.
  final List<Uint8List>? captured;

  /// Opens the live Studio. `null` when it cannot open here.
  final VoidCallback? onOpen;

  @override
  State<MockPosterCard> createState() => _MockPosterCardState();
}

class _MockPosterCardState extends State<MockPosterCard> {
  List<Future<Uint8List?>>? _images;
  List<String>? _ids;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(MockPosterCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _fetch();
  }

  void _fetch() {
    final strip = widget.strip;
    final ids = strip?.map((p) => p.posterId).toList();
    if (ids != null && _ids != null && _listEquals(ids, _ids!)) return;
    _ids = ids;
    _failed = false;
    _images = strip == null
        ? null
        : [for (final poster in strip) widget.load(poster.posterId)];
    for (final image in _images ?? const <Future<Uint8List?>>[]) {
      image.then((bytes) {
        if (bytes == null && mounted && identical(_ids, ids)) {
          setState(() => _failed = true);
        }
      });
    }
  }

  static bool _listEquals(List<String> a, List<String> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((x) => x);

  @override
  Widget build(BuildContext context) {
    final captured = widget.captured;
    // The Mac's posters, else the phone's own: each slot shows the phone's
    // poster until the Mac's has loaded.
    final images = _images != null && !_failed
        ? _images!
        : captured == null
        ? null
        : [for (final _ in captured) Future<Uint8List?>.value()];
    if (images == null) {
      return _Fallback(text: widget.fallbackText, onOpen: widget.onOpen);
    }
    final l10n = context.l10n;
    final labels = [
      l10n.mock_state_populated,
      l10n.mock_state_empty,
      l10n.mock_state_error,
    ];
    final theme = Theme.of(context);
    return Semantics(
      key: const Key('mock-poster-card'),
      container: true,
      image: true,
      button: widget.onOpen != null,
      label: widget.fallbackText,
      onTap: widget.onOpen,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          // A tap only: a vertical drag still scrolls the chat.
          onTap: widget.onOpen,
          borderRadius: BorderRadius.circular(HermesRadius.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < images.length; i++) ...[
                if (i > 0) const SizedBox(width: HermesSpacing.sm),
                Expanded(
                  child: Column(
                    children: [
                      AspectRatio(
                        aspectRatio: MockPoster.compactAspect,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(HermesRadius.md),
                          child: ColoredBox(
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: FutureBuilder<Uint8List?>(
                              future: images[i],
                              builder: (context, snapshot) {
                                final bytes = snapshot.data;
                                if (bytes == null) {
                                  return captured == null ||
                                          i >= captured.length
                                      ? const SizedBox.expand()
                                      : Image.memory(
                                          captured[i],
                                          key: ValueKey(
                                            'mock-device-poster-$i',
                                          ),
                                          fit: BoxFit.cover,
                                          gaplessPlayback: true,
                                          errorBuilder: (_, _, _) =>
                                              const SizedBox.expand(),
                                        );
                                }
                                return Image.memory(
                                  bytes,
                                  key: ValueKey('mock-poster-$i'),
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.expand(),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: HermesSpacing.xs),
                      Text(
                        labels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.text, this.onOpen});

  final String text;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('mock-poster-fallback'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: Theme.of(context).textTheme.bodyMedium),
        if (onOpen != null) ...[
          const SizedBox(height: HermesSpacing.md),
          FilledButton.tonalIcon(
            key: const Key('mock-open-studio'),
            onPressed: onOpen,
            icon: const Icon(HermesIcons.designServices),
            label: Text(context.l10n.mock_open_studio),
          ),
        ],
      ],
    );
  }
}
