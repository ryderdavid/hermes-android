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

## 5. you.93: fix the audit's deviations

- [x] 5.1 hmy-3ylg: kit curves play springs at real speed; spring-driven value, colour, reveal and switcher widgets; Send/Stop, connected buttons, swatches and the model sheet moved onto them (D4)
- [x] 5.2 hmy-99om: warning container role pair; chip text 7.2:1 or more
- [x] 5.3 hmy-prd9: Models card as segmented tiles, spring reveal, 8 dp badge corner
- [x] 5.4 hmy-fipa: live step card on springs; 48 dp tap row
- [x] 5.5 hmy-ws1z: composer slot and pill colour on springs
- [x] 5.6 Conformance scan of the touched files; new findings filed as hmy-oyu3
- [x] 5.7 Signed ARM64 release, tagged; Taildrop to the Fold8 (not installed). Shipped as you.94, merged with the you.93 model sheet redesign (hmy-26fh), because another session's you.93 took that number
- [ ] 5.8 Device check on the Fold8: Send/Stop, connected buttons, theme swatches, Models card, live step card, pill and tray
