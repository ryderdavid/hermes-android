# Final review note

## Archive order (design D11)

Archive must wait for the in-flight changes, in this order:

1. `inline-html-artifact-preview`
2. `fullscreen-artifact-canvas`
3. `coordinator-threads` (its strip requirement lands, then this change
   REMOVES it)
4. this change, `chat-header-redesign`

`generative-ui-and-interactive-artifacts` can archive at any point: the
`native-surface-catalog` delta here is ADDED-only.

Until steps 1–3 archive, `openspec validate chat-header-redesign` passes
but reports (INFO) that archive would refuse the `agent-threads`,
`chat-artifacts` and `coordinator-mode` deltas, because their main specs
do not exist yet. Do not fold these deltas into the earlier changes.

## Spec sync (section 8)

- The deltas were re-checked against the shipped code (sections 1–6).
  One scenario needed an update: `chat-artifacts` "Preview controls are
  labeled for accessibility" now names `media_card_share`, since section 6
  retired `media_card_open_externally`.
- `openspec/specs/chat-model-sheet/spec.md`: the Purpose line no longer
  says the sheet opens from the chat app bar; the composer pill is the
  only entry point (D6).
- `chat-artifacts`: the image viewer's close button now carries
  `media_card_close_preview` too, as the "Preview controls are labeled"
  requirement says (design D7 had kept the Material close tooltip).
- `openspec/specs/chat-composer/spec.md`: the compact-row requirement now
  reserves one draft row (56 dp) while attachments are present. The
  shorter header moved landscape-with-keyboard into the regular card,
  which squeezed the drafts tray to about 11 dp; the composer goes compact
  instead (`chat_composer_keyboard_test.dart`, `chat_composer_test.dart`).
- `openspec validate chat-header-redesign` and `openspec validate --specs`
  both pass.

## Verification

- `flutter analyze`: no issues.
- `flutter test`: 3169 tests pass (one earlier run hit a date-bucket test
  that is time-of-day sensitive at midnight; it passes on rerun).
- Goldens regenerated and reviewed against mock v6; a plain
  `flutter test test/goldens` passes.
- Not yet verified on a device: the long-press inside the WebView region
  (design Risks) and the signed build.
