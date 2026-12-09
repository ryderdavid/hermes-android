# The app's real menu for the server menu, and the composer's own parts for Home's dock

## Why

On the Fold8, you.110's server menu looked half-made: it popped in with no motion, its
shadow was weak, and content showed through the gap between its two segments. It was
Flutter's stock `MenuAnchor` with its own surface made transparent and custom segments
painted on top, so it lost the surface's motion and shadow. The app already had a real
menu, used by the thread picker and the Copy pill (`ExpressiveMenuSurface` and
`ExpressiveMenuTransition`), and it was not used.

Home's dock copied the chat composer's colour, outline, corner and shadow into a new
widget instead of using the composer's parts, so the two could drift apart.

## What changes

- A shared `showExpressiveMenu` (`lib/core/expressive/menu.dart`): the Copy pill's popup
  route generalised. One `ExpressiveMenuSurface` (28dp, surfaceContainerHigh, elevation
  3), anchored under its trigger with end edges aligned (above it when there is no room
  below), unfolding from the trigger with emphasized easing. Sections are separated by
  8dp of plain surface, no line. Items are 48dp, inset 8dp, with 20dp highlights
  concentric with the surface; a selected item is a filled tertiary-container pill.
- The avatar's server menu opens with it. The custom `MenuAnchor` styling, the per-group
  segments and the gap/divider options are removed. This supersedes the "Expressive
  grouped menu" requirement of `home-edges`, which is dropped from that change.
- `FloatingComposerFrame` (margins and navigation reserve) and `FloatingComposerSurface`
  (the composer's decoration, rounded or circle, optionally tappable) are split out of
  `FloatingComposerCard`. The chat card is built from them unchanged; Home's dock pill
  and search button are built from them, and the dock's copy is deleted.

## Notes

- The Copy pill keeps its own route for now (it places above or below a bubble); it can
  move onto `showExpressiveMenu` later.
- Mid-opening golden frames draw the fading shadow as a dark outline in the test
  renderer; checked on the device.
