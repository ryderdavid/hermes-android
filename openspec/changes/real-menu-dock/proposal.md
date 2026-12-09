# The app's real menu for the server menu; the chat's own composer on Home

## Why

On the Fold8, you.110's server menu looked half-made: it popped in with no motion, its
shadow was weak, it was too wide, and content showed through the gap between its two
segments. It was Flutter's stock `MenuAnchor` with its own surface made transparent and
custom segments painted on top, so it lost the surface's motion and shadow. The app
already had a real menu, used by the thread picker and the Copy pill
(`ExpressiveMenuSurface` and `ExpressiveMenuTransition`), and it was not used.

Home's dock was a lookalike of the chat composer, with its own copy of the styling and a
different tap effect (an ink ripple across the whole pill). The owner asked for the real
composer, folded to one row, with search added to it.

## What changes

- A shared `showExpressiveMenu` (`lib/core/expressive/menu.dart`): the Copy pill's popup
  route generalised. One `ExpressiveMenuSurface` (28dp, surfaceContainerHigh, elevation
  3), sized to its widest item within the M3 112-280dp limits, anchored under its trigger
  with end edges aligned (above it when there is no room below), unfolding from the
  trigger with emphasized easing. Sections are separated by 8dp of plain surface, no line.
  Items are 48dp, inset 8dp, with 20dp highlights concentric with the surface.
- The avatar's server menu opens with it. The `MenuAnchor` skin, the per-group segments
  and the gap/divider options are removed. This supersedes the "Expressive grouped menu"
  requirement of `home-edges`, which is dropped from that change.
- Home's composer is the chat's own `ChatComposer`, configured as a launcher: folded to
  its one row, never typed into on Home. Its field opens an unfiled Quick chat with the
  keyboard up; its + and mic open that chat picking an attachment or listening
  (`ChatScreen.openAction`). Search is added to its trailing controls as a
  `ComposerIconButton`; Send is hidden (nothing to send). `HomeDock` is deleted.
- `ChatComposer` gains `onLaunch`, `foldedHint`, `extraTrailing` and `showSend`, and its
  `voiceComposer` becomes optional (a launcher does not dictate itself). The chat's own
  use is unchanged (its goldens are unchanged).

## Deviations

- Selected menu item: secondaryContainer, not the spec's tertiaryContainer. Against this
  app's blue schemes tertiary reads as a foreign pink; secondaryContainer is the app's
  selection colour (navigation indicator).

## Notes

- The Copy pill keeps its own route for now (it places above or below a bubble); it can
  move onto `showExpressiveMenu` later.
- The dark outline seen in mid-opening golden frames was a harness artifact: real shadows
  are switched on only until the first golden of a test is saved.
- Checked at device density (2.625x) in light and dark before release.
