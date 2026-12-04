# Tasks

Branch: hermes-android `feature/now-line` (or a branch cut from it). App only; no gateway change.
Beads: epic `hmy-zsoa`; tasks 1.x = `hmy-zsoa.1`–`.8`. Task 1.1 also fixes `hmy-gz1l.13`.
Visual source of truth: https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2, artboards 16–24 (layout and
behaviour; colours from the theme). Frozen copies: `mockups/` (artboard number in each file name).

## 1. App (hermes-android)

- [x] 1.1 Placement: anchor a thread's marker after the `delegate_task` row whose result carries its `delegation_id`; else after the last activity of its loaded starting turn; else no marker. Remove the newest-turn fallback (D2; artboards 13, 20)
- [x] 1.2 Markers: one-line single marker with state line and Answer; grouped marker with mark stack, +N and the state bar, folding open to two-line rows in start order; fold choice remembered per marker (D3, D4; artboards 16, 20, 21, 24)
- [ ] 1.3 Composer pill: urgency colour, up to three marks and +N, count and detail lines, state bar past three threads, Answer; failed stays until seen; all-ended pill hides after the tray opens or the next message; seen state kept per chat (D5, D7; artboards 16, 18, 21)
- [ ] 1.4 Tray: sections by urgency, finished folded; full rows up to four threads, two-line rows past that; Answer with option buttons and Reply…; Retry through `subagent.continue` when `threads.continue` is advertised; two-thirds cap with scroll and handle; closes on focus before the keyboard (D6, D8; artboards 17, 19, 22)
- [ ] 1.5 Full Threads sheet: state bar, count and slot line, filter chips with counts, full rows with rails, stop one, Stop all with confirmation, gateway-wide pause with its warning; replaces the current threads sheet (D9; artboard 23)
- [ ] 1.6 Header: drop thread counts and the thread-picker drop-down; add Threads to the overflow menu (D10; artboards 16–24)
- [ ] 1.7 Motion and reduced motion, TalkBack labels and one-time announcements, 48 dp targets, cover and unfolded widths; strings in every catalogue; widget tests for each spec scenario; goldens for markers, pill states, tray and sheet in the threads matrix (D11, D12)
- [ ] 1.8 Device build, tag, install; device check on the Fold8 against artboards 16–24 (cover and unfolded, light and dark)
