# Project Instructions for AI Agents

This file provides instructions and context for AI coding agents working on this project.

<!-- BEGIN BEADS INTEGRATION v:1 profile:minimal hash:1105d646 -->
## Beads Issue Tracker

This project uses **bd (beads)** for issue tracking. Run `bd prime` to see full workflow context and commands.

### Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work
bd close <id>         # Complete work
```

### Rules

- Use `bd` for ALL task tracking — do NOT use TodoWrite, TaskCreate, or markdown TODO lists
- Run `bd prime` for detailed command reference and session close protocol
- Use `bd remember` for persistent knowledge — do NOT use MEMORY.md files

**Architecture in one line:** issues live in a local Dolt DB; sync uses `refs/dolt/data` on your git remote; `.beads/issues.jsonl` is a passive export. See https://github.com/gastownhall/beads/blob/main/docs/core-concepts/sync-concepts.md for details and anti-patterns.

## Agent Context Profiles

The managed Beads block is task-tracking guidance, not permission to override repository, user, or orchestrator instructions.

- **Conservative (default)**: Use `bd` for task tracking. Do not run git commits, git pushes, or Dolt remote sync unless explicitly asked. At handoff, report changed files, validation, and suggested next commands.
- **Minimal**: Keep tool instruction files as pointers to `bd prime`; use the same conservative git policy unless active instructions say otherwise.
- **Team-maintainer**: Only when the repository explicitly opts in, agents may close beads, run quality gates, commit, and push as part of session close. A current "do not commit" or "do not push" instruction still wins.

## Session Completion

This protocol applies when ending a Beads implementation workflow. It is subordinate to explicit user, repository, and orchestrator instructions.

1. **File issues for remaining work** - Create beads for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **Handle git/sync by active profile**:
   ```bash
   # Conservative/minimal/default: report status and proposed commands; wait for approval.
   git status

   # Team-maintainer opt-in only, unless current instructions forbid it:
   git pull --rebase
   git push
   git status
   ```
5. **Hand off** - Summarize changes, validation, issue status, and any blocked sync/commit/push step

**Critical rules:**
- Explicit user or orchestrator instructions override this Beads block.
- Do not commit or push without clear authority from the active profile or the current user request.
- If a required sync or push is blocked, stop and report the exact command and error.
<!-- END BEADS INTEGRATION -->


## Git authority (owner's standing instruction, 2026-11-28)

This repository opts in to the **Team-maintainer** profile. It overrides the
"Conservative (default)" wording in the Beads block.

Inside the owner's fork (`origin`, `ryderdavid/...`), once the repository's
checks pass, agents may do the following without asking:

- commit, and push branches;
- merge into `main` when the work calls for it. Use merge commits. Do not
  squash and do not rebase away history, so any change can be rolled back;
- tag and publish a release on the fork, following the release steps in
  this repository.

Tag every build that goes onto a device or into production, so there is
always a last working release to roll back to.

Still ask first: force-pushing or otherwise rewriting pushed history, and
deleting branches, tags or releases.

Never: push, open pull requests or publish anything to an upstream
repository. Pulling upstream changes in is fine.

If checks fail, do not commit to a shared branch, merge or release. Report
the failure.

## Build & Test

For Android implementation requests, run the applicable checks, commit the
verified changes, and push to the owner's fork. Then build an APK from the
exact pushed commit as the next integration-testing step; do not wait for a
separate build request. Dispatch at most one build per implementation turn,
after the entire requested change is complete, all applicable checks pass,
and the final build commit is pushed. Do not build for partial work or each
intermediate commit. Use a background side worker in an isolated checkout so
the main chat can continue taking requests. Have the worker verify the
output and report its path and source commit. Use a signed, upgrade-safe
ARM64 release APK when the user requests
a Fold8 build for in-place testing. Apply the fork's version, signing, and
device-build tagging rules. Do not infer delivery, installation, or release
publication from a build request alone. This gate is for app implementation,
not docs-only changes or standalone chat mockups.

Flutter **3.50.2**, with Material from the `material_ui` package (OpenSpec
`material-ui-library`). Upstream CI still pins 3.44.0, so upstream changes are
merged in and then fixed up on 3.50.2; see `docs/FORK.md`. The release script
copies its private SDK from `~/development/flutter-3.50.2`. Run from the repo root:

```bash
flutter pub get
flutter analyze                         # must report "No issues found!"
flutter test                            # full suite, ~1 min
flutter test test/goldens               # golden images only
flutter test --update-goldens test/goldens   # regenerate after an intended visual change
flutter gen-l10n                        # after editing lib/l10n/app_*.arb
flutter build apk --debug               # installs as com.ryderdavid.hermes_you.dev
tools/check_no_hardcoded_colors.sh      # no Color(0x…)/Colors.* outside the theme module
scripts/sync-upstream.sh                # rebase onto rusty4444/hermes-android, then analyze + test
```

- Run `dart format` on the files you touched only. Upstream is not formatted
  with the current formatter, and a tree-wide format makes rebases conflict.
- User-visible strings go in all `lib/l10n/app_*.arb` catalogues (en, de, es,
  fr, ja, ko, pt, pt_BR, ru, zh, zh_Hans), then `flutter gen-l10n`; the
  generated `app_localizations*.dart` files are committed.

## Architecture Overview

Flutter client for a Hermes Agent gateway (chat over WebSocket, dashboard REST
on :9119). This repository is a **fork** of `rusty4444/hermes-android` that
re-skins it as a Material You app; see `docs/FORK.md` and
`openspec/changes/material-you-redesign/`.

- `lib/main.dart` — app root (`HermesApp`), `DynamicColorBuilder` +
  `appearanceSelection` drive the theme; `HomeScreen` and the shell.
- `lib/core/theme/hermes_theme.dart` — the only place colors are decided:
  `hermesColorScheme` (wallpaper, seed or fallback; pure black),
  `HermesTokens` (tokens derived from the scheme) and `hermesTheme`
  (component themes).
- `lib/core/services/` — connections, gateway turn coordination, preferences
  (`appearance_preferences.dart`, `text_size_preference.dart`, …), backup,
  update checks (fork releases).
- `lib/core/screens/` — full screens (chat, settings, cron, sessions, …);
  `lib/core/widgets/` — shared widgets (`hermes_components.dart`,
  `settings_group.dart`, `chat_composer.dart`, shell).
- `android/` — Kotlin `MainActivity` (share/launch/keep-alive channels),
  manifest, launcher icon and splash resources.
- `test/` — unit and widget tests; `test/goldens/` holds the golden matrix
  with its own `flutter_test_config.dart` (real fonts, small tolerance).

## Conventions & Patterns

- Before any UI work, read `openspec/specs/material-expressive-design/spec.md`
  (until archived: `openspec/changes/material-expressive-default/specs/`):
  new UI defaults to the Material 3 Expressive spec, and any deviation is
  recorded with its reason.
- Colors come from `Theme.of(context).colorScheme` or `HermesTokens.of(context)`;
  never hardcode `Color(0x…)` or `Colors.*` outside `lib/core/theme/`.
- Set component styling once in `hermesTheme`; delete per-call-site styling
  rather than rewriting it, to keep upstream rebases cheap.
- OpenSpec owns requirements; Beads owns coordination. Any change to what a
  person sees or does in the app goes through an OpenSpec change (a small one
  for a small change), and its beads tick the matching tasks. Close a bead with
  `--reason "... spec: <change or requirement>"`, or `spec: none - <why>` for
  builds, research or docs. A hook (`bd-spec-check`) refuses closes without it.
  Label checks that need a phone `needs-device-check`.
