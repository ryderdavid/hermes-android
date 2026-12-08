# Proposal

## Why

Line two of the chat header shows a folder icon and "Unassigned", or the project name. While a new
chat is being bound to its project it reads "<project> · binding", static text the owner called
amateur (owner request 2026-12-08, bead hmy-ofex). A quick chat says "Unassigned", which is not what
it is.

## What Changes

- Line two leads with a small scope pill (an M3 tag with the assist-chip look, compact and calm)
  instead of the folder icon and plain text.
- A quick chat shows a "Quick chat" pill. Another chat without a project shows an "Unassigned" pill
  in the same neutral style.
- A chat bound to a project shows the project name as a tonal pill.
- While the chat is being bound, the pill shows the project and its container breathes (a gentle
  fade and draw-in of the fill). Under reduced motion it holds still. Screen readers hear
  "Binding to <project>". The " · binding" text goes away.
- The pill adds no tap target: the title block has no tap action (thread-composer-tray).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `chat-header`: "Line two names the project" and "Title block accessibility".

## Impact

- App only: `lib/core/widgets/chat_scope_pill.dart` (new), `chat_title_block.dart`,
  `lib/core/utils/chat_header.dart` (semantics label), the header row in `chat_screen.dart`.
- One new string, `chat_title_binding`, in every catalogue. "Quick chat" reuses `quick_chat`.
- Goldens: new `test/goldens/header/chat_scope_pill_*`; header goldens that show line two change.
