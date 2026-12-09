import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../artifacts/html_poster.dart';
import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../utils/html_artifact_preview.dart' show ArtifactColorScheme;
import '../a2ui/hermes_provenance.dart';
import 'vega_lite_protocol.dart';
import 'vega_lite_theme.dart';
import 'vega_lite_wire.dart';

/// How long a theme change has to hold before a view is drawn again: the
/// theme transition of [MaterialApp] (`kThemeAnimationDuration`) and a
/// margin. The views in between are not drawn.
const Duration vegaLiteThemeSettle = Duration(milliseconds: 300);

/// The source chip of a Vega-Lite view, as a catalog `Chart` shows it:
/// `unit · as_of · estimate`.
HermesSourceNote vegaLiteSourceNote(VegaLitePayload payload) {
  final provenance = HermesProvenance.parse(payload.provenance);
  return HermesSourceNote(
    provenance: provenance,
    unit: payload.unit,
    asOf: payload.asOf,
    estimates: {if (provenance != null && provenance.isEstimate) provenance},
  );
}

/// The transcript row of a Vega-Lite view (C3-D9a, placement rule W1): a
/// static poster captured on the device by the same offscreen capture the
/// HTML artifacts use, here of the bundled T1 page in the Hermes theme, with
/// no WebView in the list. Its height is known from the view's aspect before
/// the poster arrives. Under it the source chip a catalog chart has. A tap
/// opens the live view in the workspace. When no poster can be made (the
/// page refused the spec, or this device cannot capture), [onFailed] is
/// told, and the card shows the fallback text.
class VegaLitePosterCard extends StatefulWidget {
  const VegaLitePosterCard({
    required this.surfaceId,
    required this.revision,
    required this.payload,
    required this.fallbackText,
    required this.onFailed,
    this.aspectHint,
    this.onOpen,
    this.posterService,
    super.key,
  });

  final String surfaceId;
  final int revision;
  final VegaLitePayload payload;
  final String fallbackText;

  /// The envelope's size hint aspect, used when the spec gives no size.
  final double? aspectHint;

  /// Opens the live view. `null` when it cannot open here.
  final VoidCallback? onOpen;

  /// The poster could not be made.
  final VoidCallback onFailed;

  /// Test seam; [HtmlPosterService.instance] when null.
  final HtmlPosterService? posterService;

  static const cardKey = Key('vega-lite-poster-card');
  static const imageKey = Key('vega-lite-poster');

  @override
  State<VegaLitePosterCard> createState() => _VegaLitePosterCardState();
}

class _VegaLitePosterCardState extends State<VegaLitePosterCard> {
  HtmlPosterKey? _key;
  Future<Uint8List?>? _poster;

  /// A changed key (theme or width) waits [vegaLiteThemeSettle] before its
  /// poster is asked for; the poster already shown stays meanwhile.
  HtmlPosterKey? _waiting;
  Timer? _settle;

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  HtmlPosterService get _posters =>
      widget.posterService ?? HtmlPosterService.instance;

  /// Asks for the poster of this payload, theme and width; the same key
  /// keeps the request already made.
  Future<Uint8List?> _posterFor(
    BuildContext context,
    double width,
    double height,
  ) {
    final theme = Theme.of(context);
    final hermesTheme = vegaLiteTheme(theme);
    final message = vegaLiteRenderMessage(
      surfaceId: widget.surfaceId,
      revision: widget.revision,
      payload: widget.payload.raw,
      theme: hermesTheme,
      poster: true,
    );
    // The view and its theme (light, dark, pure black, the seed) name the
    // poster; the surface id and revision do not change what is drawn.
    final drawn = utf8.encode(
      jsonEncode({'payload': widget.payload.raw, 'theme': hermesTheme}),
    );
    final key = HtmlPosterKey.of(
      drawn,
      width: width,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
      scheme: ArtifactColorScheme.fromBrightness(theme.brightness),
    );
    if (key == _key && _poster != null) return _poster!;
    if (_poster != null && key != _waiting) {
      _waiting = key;
      _settle?.cancel();
      _settle = Timer(vegaLiteThemeSettle, () {
        if (mounted && _waiting == key) setState(() => _waiting = null);
      });
    }
    if (_poster != null && _waiting == key) return _poster!;
    _key = key;
    final background = theme.cardTheme.color ?? theme.colorScheme.surface;
    final poster = _posters.poster(
      key,
      request: () => HtmlPosterRequest.trusted(
        trustedPage: TrustedPosterPage(
          assetPath: vegaLitePageAsset,
          allowedTypes: VegaLitePageProtocol.types,
          message: message,
        ),
        width: width,
        height: height,
        background: background,
      ),
      wanted: () => mounted && _key == key,
    );
    poster.then((png) {
      if (png == null && mounted && _key == key) widget.onFailed();
    });
    return _poster = poster;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final aspect = widget.payload.aspect(fallback: widget.aspectHint);
    final l10n = context.l10n;
    return Column(
      key: VegaLitePosterCard.cardKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          image: true,
          button: widget.onOpen != null,
          label: widget.fallbackText,
          hint: widget.onOpen == null ? null : l10n.vega_lite_open_live_hint,
          onTap: widget.onOpen,
          excludeSemantics: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = posterWidthBucket(constraints.maxWidth);
              final height = (width / aspect).roundToDouble();
              final poster = _posterFor(context, width, height);
              return AspectRatio(
                aspectRatio: aspect,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    // A tap only: a vertical drag still scrolls the chat.
                    onTap: widget.onOpen,
                    borderRadius: BorderRadius.circular(HermesRadius.md),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(HermesRadius.md),
                      child: FutureBuilder<Uint8List?>(
                        future: poster,
                        initialData: _posters.peek(_key!),
                        builder: (context, snapshot) {
                          final bytes = snapshot.data;
                          if (bytes == null) {
                            // Until the poster lands: the frame it fills.
                            return ColoredBox(
                              color: theme.colorScheme.surfaceContainerHigh,
                              child: const SizedBox.expand(),
                            );
                          }
                          return Image.memory(
                            bytes,
                            key: VegaLitePosterCard.imageKey,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const SizedBox.expand(),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: HermesSpacing.sm),
        // The chip leaves itself out of semantics; its facts are read here.
        Semantics(
          label: vegaLiteSourceNote(widget.payload).spokenLabel(context),
          child: HermesSourceChip(vegaLiteSourceNote(widget.payload)),
        ),
      ],
    );
  }
}
