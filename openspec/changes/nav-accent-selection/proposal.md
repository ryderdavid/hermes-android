# Proposal: Accent selection in the navigation bar and rail

## Why

Ryder found the Material 3 Expressive pill behind the selected destination plain, compared six
alternatives (https://claude.ai/artifact/MePfQBxDbiVyG6p5xvm5A6) and chose, for now, an accent
colour with a heavier label and a small motion response to the tap (owner decision 2026-12-08,
bead `hmy-kc7f`). Shape indicators from the M3E shape library may follow later.

## What changes

- **No pill.** The bottom navigation bar and the navigation rail draw no indicator container.
- **Accent.** The selected destination's icon (Phosphor fill, as today) and label take the
  `primary` colour; the label goes semibold (w600). Unselected destinations are unchanged:
  regular glyph, `onSurfaceVariant`.
- **Tap response.** When a destination becomes selected, its icon springs from 85% to full size
  with a small overshoot (M3E fast spatial spring, damping 0.6, stiffness 800). No motion when the
  system asks to reduce animations, and none on first build.
- **Deviation from M3E, recorded.** M3E specifies a `secondaryContainer` active indicator; Hermes
  uses colour, weight and motion instead, by owner choice.

## Out of scope

Shape indicators, page transitions and the Home screen layout (separate changes).
