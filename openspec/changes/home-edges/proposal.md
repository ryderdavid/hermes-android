# Home edges, dock styling and the server menu

Owner decision 2026-12-09, from his screenshot of Home on you.109: cards were clipped hard under
the tab header, a row peeked out between the dock and the navigation bar, the "and N more" note
was cut off, and the dock did not look like the chat composer.

## What changes

- The shared tab header uses M3 scroll-under: the page colour at rest, surfaceContainer once
  content scrolls beneath it, no divider. Scoped to that header (other screens host scrolling
  panels that are not under their bar, such as the canvas chat drawer).
- Home's dock sits in the chat composer's own layer: the same solid band behind it and the same
  fade above it, clearing when the list reaches its end.
- The dock's composer pill and search button share the chat composer card's decoration
  (colour, hairline outline, 28dp radius, two-layer shadow), margins and control size, through
  one shared constant.
- Home's list bottom padding is the dock layer's measured height plus the fade, so the last
  row and the overflow note scroll fully clear.
- The avatar's server menu becomes an M3E grouped menu: servers and Settings as two rounded
  segments with a gap (no divider), the current server a filled tertiary pill at full strength
  (no greyed text, no check), anchored under the avatar and aligned to its end edge. The style is
  one shared definition (`lib/core/expressive/menu.dart`) for other menus to adopt.

## Notes

- `m3e_menu` (the Flutter M3E menu package) needs Flutter 3.47 and `material_ui`, so the style
  is custom on 3.44, built from the published M3E "Menus - Common" tokens on m3.material.io:
  surfaceContainerLow; container 16dp, group 8dp, gap 2dp; item 44dp, 16dp leading/trailing,
  12dp between, 20dp icons; item 4dp, selected item 12dp (tertiaryContainer). The container
  elevation value is not published as text; 3 is used.
- The gap version (as in Google's picture) ships for the owner's on-device check; the divider
  version is the `separator` argument away.
- Menus still on Flutter's stock 4dp style, unchanged here: the overflow menus in main.dart,
  cron, chat, session list (5), spaces, workspace sessions (2), project detail (2) and projects
  pane, plus the MenuAnchor menus in expressive/buttons.dart, message selection and the chat
  model sheet.
- Superseded before archive: the server menu's grouped-segment style is replaced by the app's
  Expressive menu in `real-menu-dock`, and its requirement is dropped from this change.
