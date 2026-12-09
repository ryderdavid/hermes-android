// The one place the app touches Flutter's bundled Material library.
//
// The app builds on package:material_ui. A few dependencies (flutter_markdown,
// a2ui_flutter, fl_chart, webview_flutter) still import
// package:flutter/material.dart, whose ThemeData, Theme and localizations are
// separate types. This file hands them the app's theme in their types, so
// their widgets use the app's colours and type instead of Material defaults.
// Delete it once those packages move to material_ui (OpenSpec
// material-ui-library, "Legacy Material bridge").

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart' as legacy;
import 'package:flutter_localizations/flutter_localizations.dart'
    as legacy_l10n;
import 'package:material_ui/material_ui.dart';

import 'hermes_theme.dart' show hermesTheme;
import 'legacy_hermes_theme.g.dart' as legacy_theme;

/// The app theme in the bundled library's types, built by the generated
/// copy of [hermesTheme] from [theme]'s colour scheme, so component styling
/// (fields, buttons, chips, type) matches. Used by
/// flutter_markdown's `MarkdownStyleSheet.fromTheme` and the bridge.
///
/// The type scale is taken from [theme] itself, so a subtree that tunes it
/// (the a2ui `Text` builder steps headings down) carries that across.
///
/// A theme with motion switched off (the surface card's reduced-motion
/// theme, which drops the ink splash) stays still on this side too.
legacy.ThemeData legacyThemeOf(ThemeData theme) {
  final text = theme.textTheme;
  final converted = legacy_theme
      .hermesTheme(
        theme.brightness,
        colorScheme: _legacyScheme(theme.colorScheme),
      )
      .copyWith(
        textTheme: legacy.TextTheme(
          displayLarge: text.displayLarge,
          displayMedium: text.displayMedium,
          displaySmall: text.displaySmall,
          headlineLarge: text.headlineLarge,
          headlineMedium: text.headlineMedium,
          headlineSmall: text.headlineSmall,
          titleLarge: text.titleLarge,
          titleMedium: text.titleMedium,
          titleSmall: text.titleSmall,
          bodyLarge: text.bodyLarge,
          bodyMedium: text.bodyMedium,
          bodySmall: text.bodySmall,
          labelLarge: text.labelLarge,
          labelMedium: text.labelMedium,
          labelSmall: text.labelSmall,
        ),
      );
  return identical(theme.splashFactory, NoSplash.splashFactory)
      ? _still(converted)
      : converted;
}

/// The bundled-Material counterpart of `surfaceStillTheme`.
legacy.ThemeData _still(legacy.ThemeData theme) {
  legacy.ButtonStyle still(legacy.ButtonStyle? style) =>
      (style ?? const legacy.ButtonStyle()).copyWith(
        animationDuration: Duration.zero,
      );
  return theme.copyWith(
    splashFactory: legacy.NoSplash.splashFactory,
    filledButtonTheme: legacy.FilledButtonThemeData(
      style: still(theme.filledButtonTheme.style),
    ),
    elevatedButtonTheme: legacy.ElevatedButtonThemeData(
      style: still(theme.elevatedButtonTheme.style),
    ),
    outlinedButtonTheme: legacy.OutlinedButtonThemeData(
      style: still(theme.outlinedButtonTheme.style),
    ),
    textButtonTheme: legacy.TextButtonThemeData(
      style: still(theme.textButtonTheme.style),
    ),
    iconButtonTheme: legacy.IconButtonThemeData(
      style: still(theme.iconButtonTheme.style),
    ),
    segmentedButtonTheme: legacy.SegmentedButtonThemeData(
      style: still(theme.segmentedButtonTheme.style),
      selectedIcon: theme.segmentedButtonTheme.selectedIcon,
    ),
    sliderTheme: theme.sliderTheme.copyWith(
      overlayShape: legacy.SliderComponentShape.noOverlay,
      showValueIndicator: legacy.ShowValueIndicator.never,
    ),
    checkboxTheme: theme.checkboxTheme.copyWith(splashRadius: 0),
    radioTheme: theme.radioTheme.copyWith(splashRadius: 0),
    switchTheme: theme.switchTheme.copyWith(splashRadius: 0),
  );
}

legacy.ColorScheme _legacyScheme(ColorScheme scheme) {
  return legacy.ColorScheme(
    brightness: scheme.brightness,
    primary: scheme.primary,
    onPrimary: scheme.onPrimary,
    primaryContainer: scheme.primaryContainer,
    onPrimaryContainer: scheme.onPrimaryContainer,
    primaryFixed: scheme.primaryFixed,
    primaryFixedDim: scheme.primaryFixedDim,
    onPrimaryFixed: scheme.onPrimaryFixed,
    onPrimaryFixedVariant: scheme.onPrimaryFixedVariant,
    secondary: scheme.secondary,
    onSecondary: scheme.onSecondary,
    secondaryContainer: scheme.secondaryContainer,
    onSecondaryContainer: scheme.onSecondaryContainer,
    secondaryFixed: scheme.secondaryFixed,
    secondaryFixedDim: scheme.secondaryFixedDim,
    onSecondaryFixed: scheme.onSecondaryFixed,
    onSecondaryFixedVariant: scheme.onSecondaryFixedVariant,
    tertiary: scheme.tertiary,
    onTertiary: scheme.onTertiary,
    tertiaryContainer: scheme.tertiaryContainer,
    onTertiaryContainer: scheme.onTertiaryContainer,
    tertiaryFixed: scheme.tertiaryFixed,
    tertiaryFixedDim: scheme.tertiaryFixedDim,
    onTertiaryFixed: scheme.onTertiaryFixed,
    onTertiaryFixedVariant: scheme.onTertiaryFixedVariant,
    error: scheme.error,
    onError: scheme.onError,
    errorContainer: scheme.errorContainer,
    onErrorContainer: scheme.onErrorContainer,
    surface: scheme.surface,
    onSurface: scheme.onSurface,
    surfaceDim: scheme.surfaceDim,
    surfaceBright: scheme.surfaceBright,
    surfaceContainerLowest: scheme.surfaceContainerLowest,
    surfaceContainerLow: scheme.surfaceContainerLow,
    surfaceContainer: scheme.surfaceContainer,
    surfaceContainerHigh: scheme.surfaceContainerHigh,
    surfaceContainerHighest: scheme.surfaceContainerHighest,
    onSurfaceVariant: scheme.onSurfaceVariant,
    outline: scheme.outline,
    outlineVariant: scheme.outlineVariant,
    shadow: scheme.shadow,
    scrim: scheme.scrim,
    inverseSurface: scheme.inverseSurface,
    onInverseSurface: scheme.onInverseSurface,
    inversePrimary: scheme.inversePrimary,
    surfaceTint: scheme.surfaceTint,
  );
}

/// Gives widgets from packages still on the bundled Material library the
/// app's theme and Material localizations. Sits in `MaterialApp.builder`,
/// and around each subtree such a package draws ([material]: true), whose
/// ink and text fields need a bundled-Material `Material` ancestor that the
/// app's material_ui surfaces don't provide.
class LegacyMaterialBridge extends StatelessWidget {
  const LegacyMaterialBridge({
    required this.child,
    this.material = false,
    this.localizations = true,
    super.key,
  });

  final Widget child;

  /// Whether to supply bundled-Material localizations. A nested bridge that
  /// only re-themes (inside a `Theme` override) leaves them to the outer one.
  final bool localizations;

  /// Whether to add a transparent bundled-Material `Material` for the
  /// subtree's ink and text fields.
  final bool material;

  @override
  Widget build(BuildContext context) {
    final body = material
        ? legacy.Material(
            type: legacy.MaterialType.transparency,
            // Keep the surrounding text style: a Material otherwise
            // resets it to bodyMedium.
            textStyle: DefaultTextStyle.of(context).style,
            child: child,
          )
        : child;
    return legacy.Theme(
      data: legacyThemeOf(Theme.of(context)),
      child: localizations
          ? legacy.Localizations.override(
              context: context,
              delegates: const [
                legacy_l10n.GlobalMaterialLocalizations.delegate,
                legacy_l10n.GlobalCupertinoLocalizations.delegate,
              ],
              child: body,
            )
          : body,
    );
  }
}
