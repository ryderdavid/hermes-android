# Project detail navigation: approved prototype (hmy-1um)

`index.html` is the interactive prototype the owner approved as
`hermes-project-detail-v1` (self-contained, sample data, no network). It is
kept here as the design reference for `ProjectDetailScreen`
(`lib/core/widgets/project_detail_screen.dart`).

## What the app implements from it

- Small project-identity app bar: Back, the project's `ShapeMark` and name,
  and the existing Project actions overflow (rename, archive, delete).
- No top tabs. A short bottom `NavigationBar` with five stable, labelled
  destinations — Chats, Overview, Files, Assets, Activity — declared once in
  the `ProjectDestination` enum. The indicator pill sits on the active icon.
- A roomy title per destination. Chats puts Search and Filter beside its
  title: Search opens a focused field on demand (Close, Clear, Escape and
  system Back all close it); Filter opens a modal with the existing
  All / Recent / Archived options, and a non-default filter shows one line
  with **Show all**. New chat floats above the bar on Chats only and hides
  while the keyboard is open.
- Overview: the server's chat count, repositories (tap opens Files there),
  location. Files: only the hierarchy the gateway reports (project folder →
  repository → work lane) with a breadcrumb. Assets: the honest capability
  notice. Activity: a newest-first timeline of the project's chats.

## What the app deliberately does not copy

The prototype's sample New chat sheet, sample conversation page, sample
toast and "Reset sample" flow. The app keeps its real project-bound New chat
flow, chat route, move sheet and snackbars.

Rendered app goldens: `test/goldens/project_detail/`.
