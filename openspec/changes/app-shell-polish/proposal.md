# Proposal: App shell polish

## Why

Ryder's screen-by-screen review on the Fold8 (2026-12-09, audit in the session notes
`hermes-ui-audit-cover.md`) found the shell disjointed next to the Claude and ChatGPT apps:
Home has its own header, every main tab has a back arrow to the server list, create buttons
differ per tab, developer notes show as user copy, and the unfolded screen is the phone layout
stretched. He approved the mock at https://claude.ai/artifact/QrRUgvij9qDNanjb5m33Wn and asked
for all of it (owner decision 2026-12-09, epic bead `hmy-oed6`).

## What changes

1. **One header on every main tab.** Title left (emphasized), page actions, then the server
   avatar on the right. No back arrow on main tabs. The avatar opens a menu: the servers to
   switch to, and Settings. The connection name subtitle goes away (the avatar carries it).
2. **Home.** Recent chats as one segmented list. A bottom dock: a wide "Ask Hermes" composer
   that opens the composer for a new chat, and a round search button that opens search in a
   bottom sheet over the lower half, filtering chats and projects as you type. The dock replaces
   the "New" extended FAB on Home; Chats keeps a create action in its header. The inbox moves to
   a header action with its badge.
3. **Tab transitions.** Switching main tabs slides the new page in from the side of the tab
   (from the right when moving right), with a fade: Material's shared-axis X, short and fast.
   No slide with reduced motion.
4. **Copy.** No developer notes in user copy (More's "Needs … in the Hermes Gateway" lines go;
   unavailable entries say so plainly or are hidden). Projects rows drop the server folder path
   and the "Projects N" heading. Activity's empty state in plain words.
5. **Unfolded.** The rail runs the full height on the left; each pane draws its own header
   beside it. Chats and Home show the list and the open chat side by side (list about 400dp, chat
   fills the rest); the rail stays visible. Chat transcripts cap their reading width at 720dp.
6. **Project screen.** The same header pattern (title, actions, no second big title); a rail
   instead of a bottom bar when unfolded; chat rows end in the same ⋮ menu as on Chats; the
   project Activity icon matches the main one.

## Deviations from M3E, recorded

- Home's composer-plus-search dock is Hermes's own pattern (closest M3E parts: search bar and
  docked toolbar), chosen for thumb reach.
- Server switching behind an avatar follows the Claude/ChatGPT pattern; M3E has no account
  switcher component.

## Implementation decisions (2026-12-09)

- "Ask Hermes" starts a Quick chat (the unfiled mode, 72-hour archive) with the keyboard up.
  Hermes has no third, plain chat mode, and asking which mode first would break "keyboard up".
  The mode chooser stays on Chats' + button, and Project chats also start from a project.
- Home's Recent list is the digest's resumable (14 days) and finished (7 days) chats merged,
  newest first, up to 12. Needs you and Running stay above it, capped at 5 as before.
- List and chat side by side starts at 840dp (M3's expanded window class), not at the 720dp rail
  breakpoint: next to a 360dp list, a narrower chat cannot fit its own header. The unfolded
  Fold8 is about 870dp at the owner's display size.
- Tab slide: 260ms, shared X axis, 8% offset with a cross-fade, emphasized decelerate.

