# Proposal: Material 3 Expressive by default

## Why

Ryder wants new UI in this app to look and move like Material 3 Expressive without asking each time.
Until now, Expressive was a kit (`lib/core/expressive/`) that some screens used. Nothing said new work
must start there, where values must come from, or what to do when a design departs from the spec.
This week's rounds show the gap. The end button ("Latest" / "New activity") still used the older
fixed-duration motion. The audit below found five more departures, including a text contrast failure.

## What changes

- **New capability `material-expressive-design`.** It turns Material 3 Expressive's design principles
  into testable requirements:
  - build from M3 Expressive components and the repo's tokens first;
  - take every value from the spec or the kit, and cite where it came from;
  - use spring motion;
  - meet the accessibility floors: contrast, touch targets and reduced motion;
  - deviate only on purpose, and record each deviation.
- **`expressive-components` "Spring motion" is widened.** It now covers every element that enters,
  leaves or changes shape, not only primary controls. A new scenario covers the end button.
- **OpenSpec defaults.** `openspec/config.yaml` says UI work defaults to the M3 Expressive spec. Its
  rules require:
  - each UI proposal names the M3 Expressive components and tokens it uses;
  - each design.md has a "Material Expressive conformance" section;
  - tasks include a conformance check before a device build.
- **Agent pointer.** A short line in the app repository's `CLAUDE.md` tells any agent doing UI work
  to read `material-expressive-design` first.
- **First application (task 1).**
  - The end button now shows and hides on Expressive springs, as Compose's
    `Modifier.animateFloatingActionButton` does.
  - This week's UI was audited against the new spec. Each deviation found has its own bead.

## Components and tokens used

- **The end button:**
  - M3 extended FAB, small size (56 dp);
  - fast spatial spring for scale;
  - fast effects spring for opacity;
  - kit shape spring for label width.
- **Springs:** taken from `HermesSprings`, which matches the Expressive motion tokens (see
  design.md).

## Out of scope

- Fixing the other deviations the audit found. Each has a bead (design.md, "Deviations found").
- Restyling screens built before this week.
- Any gateway change.

## Impact

- **App code:** only `lib/core/widgets/chat_end_affordance.dart` and a new widget test.
- **Specs:** one new capability; one modified requirement in `expressive-components`.
- **Tooling:** `openspec/config.yaml`, plus a one-line pointer in `CLAUDE.md`.
