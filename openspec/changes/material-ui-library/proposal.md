# Proposal: Flutter 3.50.2 and Material from the material_ui library

## Why

Ryder, 2026-12-09: "Yes upgrade to flutter 3.50.2 and make everything come
from material_ui rather than approximations." (bead `hmy-3rfl`, follows the
research bead `hmy-xfw`).

The app's Material 3 Expressive look was hand-built in `lib/core/expressive/`
(polar-curve shapes, a spring table, a home-made menu, a shape loading
indicator, connected buttons) because Flutter's bundled Material library had
no M3E components. Flutter 3.47 deprecated the bundled library in favour of
the standalone `material_ui` package, which ships the M3E springs, the M3E
shape library and the expressive button variants. `material_3_expressive`,
built on `material_ui`, adds the M3E components `material_ui` still lacks
(flexible navigation bar and rail, M3E menu, button group, split button,
loading indicator, wavy progress, FAB).

## What changes

- **Toolchain.** Flutter 3.50.2 (Dart 3.14.2), pinned in `pubspec.yaml`,
  the release script, CI and `CLAUDE.md`. See `design.md` for the decision
  and what it costs when syncing from upstream.
- **Library.** Every `package:flutter/material.dart` import becomes
  `package:material_ui/material_ui.dart`. Added: `material_ui` ^1.13.0,
  `material_3_expressive` ^1.2.4 (and `dynamic_color` ^2.1.0 for the resolve).
- **Components.** Each hand-built approximation is replaced by the library's
  component; kit names many screens use stay as thin adapters over it.
  Where the library cannot cover something, the widget stays custom and the
  reason is recorded in `design.md`.
- **Bridge.** Packages still on the bundled library (`a2ui_flutter`,
  `flutter_markdown`, `fl_chart`, `webview_flutter`) get a bundled-Material
  theme generated from `hermes_theme.dart` and bundled-Material
  localizations through `LegacyMaterialBridge`, so they keep the app's look.
- **Visible differences.** Modal scrims are 32% (the M3 value; was 54%);
  component shapes and motion follow the library's M3E tokens. Phosphor icons
  and the accent selection in the navigation bar and rail
  (`nav-accent-selection`) stay.

## Out of scope

Moving the legacy packages to material_ui (see follow-ups in `design.md`).
