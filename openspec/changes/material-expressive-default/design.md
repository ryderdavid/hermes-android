# Design: Material 3 Expressive by default

## D1. Where the rules live

The requirements live in a new capability, `material-expressive-design`. They are written as
paraphrase, with links to m3.material.io; no Google text is copied. The kit spec,
`expressive-components`, keeps describing what the kit provides. Its "Spring motion" requirement is
widened so the kit and the design rules agree. `openspec/config.yaml` makes every future UI change
name its components and tokens and carry a conformance section. The `CLAUDE.md` pointer reaches
agents that do not open OpenSpec first.

## D2. The end button follows Compose's FAB show/hide motion

Reference: compose-material3, androidx-main, `FloatingActionButton.kt`,
`Modifier.animateFloatingActionButton` → `FabVisibleNode` (read 2026-12-05).

| Part | Compose | This app (`ChatEndAffordanceMotion`) |
|---|---|---|
| Scale | `lerp(targetScale, 1, s)`; `ShowHideTargetScale` = 0.2 | `lerpDouble(0.2, 1, s)` |
| Scale spring | `motionScheme.fastSpatialSpec()` | `HermesSprings.spatialFast` |
| Opacity spring | `motionScheme.fastEffectsSpec()` | `HermesSprings.effectsFast` |
| Pivot | the caller's `alignment` | centre (`Transform.scale` default) |
| Interrupt | `Animatable.animateTo` keeps value and velocity | `animateWith(SpringSimulation(…, value, target, velocity))` |
| Hidden | measures 0 × 0 at alpha 0 | builds `SizedBox.shrink()` once the fade reaches 0 |

Spring values, expressive scheme:
- fast spatial: damping 0.6, stiffness 800;
- fast effects: damping 1.0, stiffness 3800.

Sources:
- androidx `ExpressiveMotionTokens.kt` (token version 41.1.19);
- the m3.material.io motion specs page, Expressive context (read 2026-12-05).

The scale controller is unbounded, so the spatial spring can overshoot 1 a little on the way in.
Opacity stays in 0–1 because the effects spring is critically damped.

The springs land exactly on their targets (`snapToEnd`), so "fully faded" is a real state. These
behaviours are kept from before: under reduced motion it swaps at once; while hiding it takes no taps
or semantics; while showing it is announced at once (`alwaysIncludeSemantics`).

The label can change between "Latest", "New activity" and "N new". The button's width now follows the
label on the kit's shape spring (`HermesSprings.shape`) instead of jumping. This uses the kit's
implicit spring curve, which has its own deviation (hmy-3ylg).

## D3. HermesSprings against the Expressive tokens

All six values match the androidx tokens and the m3.material.io specs page (Expressive, Android
context, read 2026-12-05). The table gives damping ratio / stiffness:

| Spring | Token | HermesSprings |
|---|---|---|
| Spatial fast | 0.6 / 800 | 0.6 / 800 |
| Spatial default | 0.8 / 380 | 0.8 / 380 |
| Spatial slow | 0.8 / 200 | 0.8 / 200 |
| Effects fast | 1.0 / 3800 | 1.0 / 3800 |
| Effects default | 1.0 / 1600 | 1.0 / 1600 |
| Effects slow | 1.0 / 800 | 1.0 / 800 |

One mismatch was in how the kit played a spring, not in its values. `HermesSprings.shape` was a
`SpringCurve` that spanned 0.5 s of spring time, played over a 350 ms implicit animation. The spring
therefore ran about 1.43 times faster than the token, and a curve cannot carry velocity when
interrupted. Fixed in you.93 (D4; hmy-3ylg).

## D4. How the kit plays springs (you.93, hmy-3ylg)

- **Implicit curves at real speed.** Each kit curve now spans exactly its duration of spring time.
  The durations are the ones m3.material.io gives for these springs in its "convert springs to
  curves" table:
  - `shape`: fast spatial over 350 ms;
  - `spatial`: default spatial over 500 ms;
  - `effect`: default effects over 200 ms.

  Each spring is within 0.5 % of its target by the end, so pinning the curve's end is no jump.
  `HermesSprings.curveOver(spring, duration)` builds others.
- **Spring-driven widgets** (`spring_widgets.dart`), for anything that can be interrupted. Each runs
  a `SpringSimulation` and restarts from the current value and velocity when its target changes:
  - `SpringValueBuilder`: a number;
  - `SpringColorBuilder`: a colour, one spring per channel;
  - `SpringReveal`: content that opens and closes, replacing `AnimatedSize`;
  - `SpringSwitcher`: replaces `AnimatedSwitcher`; a child that comes back while leaving turns
    around.
- **Existing users moved onto them:**
  - Send/Stop corners: `SpringValueBuilder`, fast spatial;
  - connected buttons: shape and padding on fast spatial, fill on `SpringColorBuilder`;
  - theme colour swatches: the morph on `SpringValueBuilder`;
  - the model sheet's effort section: `SpringReveal`.

  The model sheet's scroll-to-selection keeps `Scrollable.ensureVisible` with the now-real-speed
  `shape` curve. Their goldens are unchanged.

## Material Expressive conformance

### Used in this change

- **End button component:** M3 extended FAB (`FloatingActionButton.extended`), 56 dp, styled by
  `hermesTheme`; arrow_downward icon.
- **End button motion:**
  - fast spatial spring for scale, starting from 0.2;
  - fast effects spring for opacity;
  - kit shape spring for label width.
- **Accessibility:**
  - 56 dp target;
  - the semantics label and value are unchanged;
  - reduced motion is honoured.

### Deviations in this change

- **Pivot is the centre, not a corner.** The button sits centred above the composer, so it grows
  from its centre. Compose takes the pivot from the caller; centre is what Ryder asked for.
- **Label width uses the kit's implicit spring curve.** No spring-driven implicit size widget exists
  yet, so the label uses the kit's curve, with the timing caveat in D3 (hmy-3ylg).

### Audit of this week's UI

Checked against `material-expressive-design`. Contrast was measured with the app's own
`hermesColorScheme`: the fallback seed plus four other seeds, in light and dark.

| UI | Result |
|---|---|
| Worm on the live step (hmy-h1vj) | Conforms, with one recorded deviation: MDC timing and cubics (the spec defines this loop as fixed-duration), a 4 dp track, a 4 dp gap and no stop indicator. Indicator on track measures 5.0:1 or more, and on the card 5.2:1 or more. **Deviations:** duration scale 2 instead of the spec's default 1, at Ryder's request for a gentler motion (comment in `linear_indeterminate.dart`); and a small painter instead of Flutter's indicator, which has no duration scale |
| Spinner colours (hmy-5bvf) | Conforms. Contained loading indicator: on-primary-container on primary-container, 7.2:1 or more. Running marks use primary |
| Composer pill and tray (hmy-tpmt, thread-composer-tray) | **Deviation:** the rise uses a cubic curve imitating the spatial spring (350 ms in, 150 ms out) that restarts when interrupted. The urgency colour cross-fade is 250 ms linear. Bead **hmy-ws1z**. The pill is a custom component, because M3 has none for it. Its colours, type and corners come from tokens, but its 10 dp overlap under the composer is hand-tuned (deliberate; it makes the pill read as attached to the composer) |
| End button (hmy-cf2g) | Was fixed-duration easing (400 ms emphasized-decelerate in, 200 ms emphasized-accelerate out). **Fixed in this change** (hmy-7apd) |
| Models card (hmy-5zkh) | **Deviation, accessibility:** the warning chip's text measures 3.74–3.77:1 in light (7.5:1 in dark), under 4.5:1, on a background blended at the call site. Bead **hmy-99om** (P1). **Deviations, motion and shape:** rows open with 200 ms easeOutCubic; rows are separated by dividers, not segmented tiles; the CLI badge's 6 dp corner is not on the radius scale. Bead **hmy-prd9** |
| Live step card around the worm | **Deviation:** it opens with 220 ms easeOutCubic and changes step with 280 ms easeOutCubic. The tappable current-call row is 40 dp tall, under the 48 dp floor. Bead **hmy-fipa** |

### you.93: deviations fixed

| Bead | Fix |
|---|---|
| hmy-99om | `HermesTokens.warningContainer` / `onWarningContainer`: the warning hue's tonal palette at the M3 container tones. The chip measures 7.2:1 or more in light and dark (was 3.76:1 in light) |
| hmy-prd9 | Models card is a kit `SegmentedListGroup`: 2 dp gaps, 24 / 4 dp corners, surface-container-high tiles. Run detail on `SpringReveal`, chevron on fast spatial, CLI badge corner 8 dp (small) |
| hmy-fipa | Live step card: earlier calls on `SpringReveal`; a new step slides on default spatial and fades on default effects (real-speed curves over 500 ms); tap row 48 dp |
| hmy-ws1z | Composer slot on `SpringSwitcher` (default spatial for size, default effects for opacity, turns around mid-flight); pill colour on `SpringColorBuilder` |
| hmy-3ylg | D4 |

### Still deviating after you.93

- **Live step card, step switch.** It plays spring curves over an `AnimatedSwitcher`. The timing is
  real, but an interrupted switch doesn't carry velocity. Each new step is a new child, so this
  shows only if steps change faster than about 0.5 s. Deliberate: a `SpringSwitcher` would stack
  the steps instead of sliding one in.
- **End button label width.** It plays the real-speed `shape` curve over `AnimatedSize`. A label
  change mid-resize restarts from the current width with no velocity. Deliberate: labels rarely
  change twice within 350 ms.
- **Found by the you.93 scan** (bead **hmy-oyu3**):
  - colours blended in the widget instead of theme roles: the live step card's background and rail,
    and three pill/tray state colours;
  - corners off the M3 scale in the tray (22 dp, 18 dp, and 2–3 dp bar segments) and in the model
    sheet (6 dp).

### Deviations found (beads)

- hmy-99om — Models card: warning chip text below 4.5:1 in light (P1 bug).
- hmy-prd9 — Models card: spring motion, segmented rows, a corner on the radius scale.
- hmy-fipa — Live step card: springs for opening and step changes; a 48 dp tap row.
- hmy-ws1z — Composer pill and tray: springs for the rise and the colour change.
- hmy-3ylg — Springs kit: the implicit `SpringCurve` runs faster than the token.
- hmy-oyu3 — Colours blended in the widget, and corners off the radius scale, in the live step card
  and thread tray (found in the you.93 scan).
