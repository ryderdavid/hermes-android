# Design

## Context

`ChatTitleBlock` draws the chat header's two lines. Line two was a folder icon and the project
name, or "Unassigned". `ChatScreen` passed `"<project> · binding"` as the project while a local draft
on the desktop gateway waited for the gateway to acknowledge its scope. Since thread-composer-tray
the title block has no tap action and line two carries no thread counters.

## Goals / Non-Goals

Goals: a calm pill for the chat's scope; a binding state that reads as something happening, without
moving the layout; reduced motion and TalkBack covered; the 64 dp app bar kept.

Non-goals: changing when a chat counts as binding, making the pill tappable, or moving other
notices (for example the background-recovery notice) into the header.

## Decisions

### P1. One pill, four kinds

`ChatScopePill` takes a kind and a label:

| Kind | Label | Fill | Ink |
|---|---|---|---|
| quick chat | `quick_chat` ("Quick chat") | `surfaceContainerHighest` | `onSurfaceVariant` |
| unassigned (no project, not a quick chat) | `unassigned` | `surfaceContainerHighest` | `onSurfaceVariant` |
| project | project name | `secondaryContainer` | `onSecondaryContainer` |
| binding | project name | `secondaryContainer`, breathing | `onSecondaryContainer` |

A chat is a quick chat when the gateway's acknowledged scope says `quick_chat`, else when the chat
was opened as a quick chat or its draft scope intent is `quick_chat`. The owner's request names
quick chats; a projectless chat that is not a quick chat keeps the word "Unassigned", in the same
neutral pill, so the header never calls a chat something it is not.

The pill carries the label alone, no folder glyph: the pill shape now marks the scope, and the
narrower pill keeps line two's fitting (the project still shows beside a Finished counter at 320 dp).

### P2. Size

Label medium (type scale), 8 dp side padding (the M3 chip's leading padding), fully rounded
(`HermesRadius.xxl`), 1 dp above and below the label. With 16 dp label line height the pill is 18 dp,
so line two and the 64 dp app bar keep their height.

### P3. Breathing

While binding, the fill (not the label) fades to 55 % opacity and draws in to 94 % scale, then back,
on a loop with a 1.4 s half period and `Curves.easeInOutSine`. The label stays at full opacity, so its
contrast never drops below the floor. When binding ends mid-breath, the fill returns to rest on the
default effects spring (`HermesSprings.effectsDefault`) from its current value and velocity. Under
reduced motion (`MediaQuery.disableAnimations`) the fill is at rest and nothing ticks.

### P4. Semantics

The title block keeps one semantics node. Its project part reads "Quick chat", "Unassigned",
"Project <name>" or, while binding, "Binding to <name>" (`chat_title_binding`).

## Material Expressive conformance

- Deviation: compact tag. M3 has no chip shorter than 32 dp; a 32 dp chip would grow the app bar.
  The pill is 18 dp tall with M3 chip side padding and type, and has no touch target (the title
  block has no tap action). Marked in `chat_scope_pill.dart`.
- Deviation: breathing loop on a fixed period. M3 springs settle and cannot loop; like the
  indeterminate progress loops the spec defines with fixed durations, the pulse uses a fixed 1.4 s
  half period with a sine ease. The return to rest uses the effects spring. Marked in code.
- Colours are roles only. The pill text measures at least 4.5:1 against its fill, against the app
  bar (`surface`, and `surfaceContainer` when scrolled under), and against the fill at the bottom of a
  breath over either, in light, dark and pure black with the blue seed and Hermes gold
  (`test/chat_header_scope_pill_test.dart`).

## Risks / Trade-offs

- thread-composer-tray also modifies "Line two names the project" and "Title block accessibility".
  This change's text builds on that change's version; archive thread-composer-tray first.
