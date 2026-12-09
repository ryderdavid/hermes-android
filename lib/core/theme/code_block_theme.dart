import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

/// Colors for fenced code: one quiet, nearly neutral slab with a hairline
/// keyline and restrained syntax hues.
///
/// Every surface role is derived from the active [ColorScheme] (so light,
/// dark and pure black all follow the theme); the syntax hues are fixed per
/// brightness and only harmonized toward the scheme primary, the one small
/// Material touch.
@immutable
class HermesCodeTheme {
  const HermesCodeTheme({
    required this.background,
    required this.border,
    required this.foreground,
    required this.label,
    required this.icon,
    required this.syntax,
  });

  /// The slab fill, a step off the page surface.
  final Color background;

  /// The hairline keyline around the slab.
  final Color border;

  /// Unhighlighted code.
  final Color foreground;

  /// The fence language, top left.
  final Color label;

  /// The copy (and wrap) glyphs.
  final Color icon;

  /// Text styles by highlight.js scope name.
  final Map<String, TextStyle> syntax;

  /// The style of the innermost scope in [scopes] that has one, or null for
  /// plain code.
  TextStyle? styleFor(List<String> scopes) {
    for (var i = scopes.length - 1; i >= 0; i--) {
      final style = syntax[scopes[i]];
      if (style != null) return style;
    }
    return null;
  }

  // Base hues, before harmonizing. Chosen so each keeps at least AA
  // contrast on its brightness's slab; harmonizing keeps tone.
  static const Color _lightKeyword = Color(0xFF2D5B86);
  static const Color _lightTitle = Color(0xFF9C2366);
  static const Color _lightString = Color(0xFF4A6A1C);
  static const Color _lightNumber = Color(0xFF9A4B00);
  static const Color _lightComment = Color(0xFF62666D);
  static const Color _lightType = Color(0xFF6B3FA0);
  static const Color _lightAttr = Color(0xFF1D6670);
  static const Color _lightSubst = Color(0xFF80501F);
  static const Color _lightAddition = Color(0xFF176B2E);
  static const Color _lightDeletion = Color(0xFFB3261E);

  static const Color _darkKeyword = Color(0xFF8DB3E2);
  static const Color _darkTitle = Color(0xFFE28BBE);
  static const Color _darkString = Color(0xFFA9C77F);
  static const Color _darkNumber = Color(0xFFE3A76A);
  static const Color _darkComment = Color(0xFF8E9399);
  static const Color _darkType = Color(0xFFC1A2E6);
  static const Color _darkAttr = Color(0xFF7FC4CB);
  static const Color _darkSubst = Color(0xFFD9A877);
  static const Color _darkAddition = Color(0xFF7DD48E);
  static const Color _darkDeletion = Color(0xFFF2978F);

  factory HermesCodeTheme.fromScheme(ColorScheme scheme) {
    final dark = scheme.brightness == Brightness.dark;
    final pureBlack = dark && scheme.surface.computeLuminance() == 0;
    // A thin veil of on-surface over the page: the scheme's near-neutral
    // ink, so the slab barely carries the wallpaper tint.
    final veil = dark ? (pureBlack ? 0.085 : 0.06) : 0.04;
    final background = Color.alphaBlend(
      scheme.onSurface.withValues(alpha: veil),
      scheme.surface,
    );
    final border = scheme.onSurface.withValues(alpha: dark ? 0.1 : 0.07);

    Color tint(Color color) => color.harmonizeWith(scheme.primary);
    TextStyle hue(Color color) => TextStyle(color: tint(color));

    final keyword = hue(dark ? _darkKeyword : _lightKeyword);
    final title = hue(dark ? _darkTitle : _lightTitle);
    final string = hue(dark ? _darkString : _lightString);
    final number = hue(dark ? _darkNumber : _lightNumber);
    final comment = hue(dark ? _darkComment : _lightComment);
    final type = hue(dark ? _darkType : _lightType);
    final attr = hue(dark ? _darkAttr : _lightAttr);
    final subst = hue(dark ? _darkSubst : _lightSubst);
    final addition = hue(dark ? _darkAddition : _lightAddition);
    final deletion = hue(dark ? _darkDeletion : _lightDeletion);

    return HermesCodeTheme(
      background: background,
      border: border,
      foreground: scheme.onSurface,
      label: scheme.onSurfaceVariant,
      icon: scheme.onSurface,
      syntax: {
        'keyword': keyword,
        'selector-tag': keyword,
        'name': keyword,
        'section': keyword,
        'doctag': keyword,
        'title': title,
        'function': title,
        'selector-id': title,
        'selector-class': title,
        'string': string,
        'regexp': string,
        'symbol': string,
        'number': number,
        'literal': number,
        'bullet': number,
        'link': number,
        'comment': comment,
        'quote': comment,
        'meta': comment,
        'type': type,
        'built_in': type,
        'builtin-name': type,
        'class': type,
        'attr': attr,
        'attribute': attr,
        'variable': attr,
        'template-variable': attr,
        'property': attr,
        'params': TextStyle(color: scheme.onSurface),
        'subst': subst,
        'template-tag': subst,
        'addition': addition,
        'deletion': deletion,
      },
    );
  }

  static ColorScheme? _lastScheme;
  static HermesCodeTheme? _last;

  /// The code colors for the ambient theme. The last derivation is reused
  /// while the scheme stays the same, so rebuilds do no color math.
  static HermesCodeTheme of(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cached = _last;
    if (cached != null && identical(scheme, _lastScheme)) return cached;
    final fresh = HermesCodeTheme.fromScheme(scheme);
    _lastScheme = scheme;
    _last = fresh;
    return fresh;
  }
}
