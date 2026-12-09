// Finders for widgets that either Material library may draw.
//
// The app is on material_ui; a2ui_flutter's basic components (text fields,
// check boxes, buttons, sliders, choice pickers) are still drawn with the
// bundled package:flutter/material.dart, whose widget classes are separate
// types with the same names. Surface tests look for either.

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Widgets of type [M] (material_ui) or [L] (bundled Material).
Finder findEither<M extends Widget, L extends Widget>({
  bool skipOffstage = true,
}) =>
    find.byWidgetPredicate((w) => w is M || w is L, skipOffstage: skipOffstage);

Finder get anyTextField => findEither<TextField, legacy.TextField>();
Finder get anyCheckbox => findEither<Checkbox, legacy.Checkbox>();
Finder get anySlider => findEither<Slider, legacy.Slider>();
Finder get anyButtonStyleButton =>
    findEither<ButtonStyleButton, legacy.ButtonStyleButton>();
Finder get anyTextButton => findEither<TextButton, legacy.TextButton>();
Finder get anyIconButton => findEither<IconButton, legacy.IconButton>();
Finder get anyInkWell => findEither<InkWell, legacy.InkWell>();
Finder get anyMaterial => findEither<Material, legacy.Material>();
Finder get anyDatePickerDialog =>
    findEither<DatePickerDialog, legacy.DatePickerDialog>();

extension EitherButton on Widget {
  /// Whether this button-like widget, from either library, is enabled.
  bool get eitherEnabled => switch (this) {
    ButtonStyleButton b => b.enabled,
    legacy.ButtonStyleButton b => b.enabled,
    IconButton b => b.onPressed != null,
    legacy.IconButton b => b.onPressed != null,
    Checkbox c => c.onChanged != null,
    legacy.Checkbox c => c.onChanged != null,
    Slider s => s.onChanged != null,
    legacy.Slider s => s.onChanged != null,
    _ => throw ArgumentError('Not a button-like widget: $runtimeType'),
  };

  /// This button's onPressed, from either library.
  VoidCallback? get eitherOnPressed => switch (this) {
    ButtonStyleButton b => b.onPressed,
    legacy.ButtonStyleButton b => b.onPressed,
    IconButton b => b.onPressed,
    legacy.IconButton b => b.onPressed,
    _ => throw ArgumentError('Not a button: $runtimeType'),
  };
}
