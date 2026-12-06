# Tasks

Branch: hermes-android `feature/now-line`. App only; no gateway change.

## 1. First application: the end button

- [x] 1.1 `ChatEndAffordanceMotion` on Expressive springs, mirroring Compose `animateFloatingActionButton`: scale 0.2→1 on the fast spatial spring, opacity on the fast effects spring, centre pivot, mid-flight retargeting, reduced motion at once, hidden = no taps or semantics (D2; bead hmy-7apd)
- [x] 1.2 Label width follows the label on the kit shape spring (D2)
- [x] 1.3 Widget tests: the springs used, overshoot on scale only, 0.2 start, hide, interruption, reduced motion (`test/chat_end_affordance_motion_test.dart`)
- [x] 1.4 Check HermesSprings against the Expressive motion tokens (D3); difference in playback filed as hmy-3ylg

## 2. Specs and defaults

- [x] 2.1 New capability `material-expressive-design`
- [x] 2.2 Widen `expressive-components` "Spring motion"; add the end-button scenario
- [x] 2.3 `openspec/config.yaml`: context and rules for UI proposals, designs and tasks
- [ ] 2.4 One-line pointer in the app repository's `CLAUDE.md` to `material-expressive-design` (needs Ryder's direct OK; see the report)

## 3. Audit

- [x] 3.1 Audit this week's UI (worm, spinner colours, pill, end button, Models card) against `material-expressive-design`; deviations in design.md, one bead each (hmy-99om, hmy-prd9, hmy-fipa, hmy-ws1z, hmy-3ylg)

## 4. Build

- [x] 4.1 Conformance check before the build: the end button's motion matches D2; no new deviation without a record
- [x] 4.2 Signed ARM64 release you.92, tagged; Taildrop to the Fold8 (not installed)
- [ ] 4.3 Device check on the Fold8: the end button's show, hide and turn-around feel (bead hmy-7apd, `needs-device-check`)
