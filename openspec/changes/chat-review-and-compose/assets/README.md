# Approved references

Interactive HTML mocks Ryder approved for this change. They are layout and
behaviour references only: colours, type and controls come from the app's
theme and existing native widgets. Do not ship any HTML.

| File | Source (`~/.hermes/artifacts/mockups/`) | What it approves |
|------|------------------------------------------|------------------|
| `terminal-permission-r-v1.html` | same name, copied verbatim | Inline R approval: title, plain description, language label, **Copy original**, formatted R view with legal continuations, decision slot whose buttons are replaced in place by the outcome |
| `terminal-permission-python-v3.html` | same name, copied verbatim | Same card for Python, including bracket continuations and comment rewrapping in the formatted view |
| `compact-composer-v1.html` | same name, copied verbatim | **Folded (idle) state only**: one row with plus, "Tap to type…", voice and send. Its focused/`.edit` state (outlined inner field, model text button) is **not** approved; the expanded composer is the existing native widget, unchanged |
| `sent-thumbnail-wrap-v1-redacted.html` | `sent-thumbnail-wrap-v1.html`, redacted | Sent-image thumbnails flowing left to right under the caption, 12 px caption gap, 8 px between tiles and rows, wrap when the next tile does not fit |

## Superseded mock details

- The terminal mocks' **80 columns** mode shrinks the font to fit 80 columns.
  Design D3 replaces it with an **Original** view at readable size that
  scrolls sideways inside the code block. The toggle position and the
  "formatted vs original" split are kept.
- The mocks show three choices because that is what the gateway offered in
  the example. The card renders exactly the choices the gateway supplies
  (D2), including the existing two-step **Always allow** confirmation.

## Redaction

The original thumbnail mock embeds three personal screenshots (~900 KB of
base64 JPEG, sha256 prefix `7c12c2eec8f4`). The committed copy replaces them
with neutral SVG placeholders and generic labels; geometry, CSS and script
are unchanged. The original stays only in Ryder's local artifacts folder.
