import 'package:a2ui_core/a2ui_core.dart' show ResolvedBinding;
import 'package:flutter/material.dart';

import '../../theme/hermes_theme.dart';

/// [value] with every binding inside it replaced by its current value, at
/// any depth. Action closures and child nodes are left as they are.
Object? hermesPlain(Object? value) => switch (value) {
  final ResolvedBinding<Object?> binding => hermesPlain(binding.value),
  final Map<Object?, Object?> map => {
    for (final entry in map.entries) '${entry.key}': hermesPlain(entry.value),
  },
  final List<Object?> list => [for (final item in list) hermesPlain(item)],
  _ => value,
};

/// The JSON objects of a list property, at most [limit] of them: the first
/// ones, or the last ones with [fromEnd].
List<Map<String, Object?>> hermesObjects(
  Object? raw, {
  required int limit,
  bool fromEnd = false,
}) {
  final plain = hermesPlain(raw);
  if (plain is! List) return const [];
  final objects = [
    for (final item in plain)
      if (item is Map<String, Object?>) item,
  ];
  if (objects.length <= limit) return objects;
  return fromEnd
      ? objects.sublist(objects.length - limit)
      : objects.sublist(0, limit);
}

String? hermesText(Object? value) => switch (hermesPlain(value)) {
  final String text when text.trim().isNotEmpty => text,
  final num number => hermesNumberText(number),
  final bool flag => '$flag',
  _ => null,
};

double? hermesNumber(Object? value) => switch (hermesPlain(value)) {
  final num number when number.isFinite => number.toDouble(),
  final String text => switch (double.tryParse(text.trim())) {
    final double parsed when parsed.isFinite => parsed,
    _ => null,
  },
  _ => null,
};

/// A number as short text: no trailing `.0`, at most three decimals.
String hermesNumberText(num value) {
  if (value is int || value == value.roundToDouble()) {
    return value.round().toString();
  }
  final fixed = value.toStringAsFixed(3);
  return fixed
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

/// The colour family of a catalog `tone`. A payload names a tone; it never
/// supplies a colour.
enum HermesTone {
  neutral,
  ok,
  warn,
  bad,
  info;

  static HermesTone parse(Object? raw) => switch (raw) {
    'ok' => ok,
    'warn' => warn,
    'bad' => bad,
    'info' => info,
    _ => neutral,
  };

  /// The accent of the tone: a mark, a border or a bar. Not for text.
  Color accent(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    return switch (this) {
      neutral => scheme.outline,
      ok => tokens.success,
      warn => tokens.warning,
      bad => tokens.danger,
      info => scheme.primary,
    };
  }

  /// A quiet fill in the tone, for text in `onSurface` to sit on.
  Color fill(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (this == neutral) return scheme.surfaceContainerHighest;
    return Color.alphaBlend(
      accent(context).withValues(alpha: 0.16),
      scheme.surfaceContainerHigh,
    );
  }

  IconData? get icon => switch (this) {
    neutral => null,
    ok => Icons.check_circle,
    warn => Icons.warning_amber_rounded,
    bad => Icons.error,
    info => Icons.info,
  };
}

/// The colours data series are drawn in, in order. All come from the colour
/// scheme and its tokens, so they follow light, dark and pure black.
List<Color> hermesSeriesColors(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final tokens = HermesTokens.of(context);
  return [
    scheme.primary,
    scheme.tertiary,
    tokens.success,
    tokens.warning,
    scheme.secondary,
    tokens.danger,
  ];
}

/// Colour [index] of [count] slices: the series colours, then the same ones
/// mixed toward the surface so twelve slices stay distinct.
Color hermesSliceColor(BuildContext context, int index) {
  final base = hermesSeriesColors(context);
  final color = base[index % base.length];
  if (index < base.length) return color;
  return Color.lerp(color, Theme.of(context).colorScheme.surface, 0.45)!;
}

/// Whether surfaces should hold still (the system asks for reduced motion).
bool hermesReducedMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;
