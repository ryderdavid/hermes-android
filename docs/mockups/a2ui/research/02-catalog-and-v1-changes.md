# A2UI v1.0: basic catalog, functions, breaking changes, A2A binding

Researched 2026-11-12. The component and function lists come verbatim from the
published catalog at
`https://a2ui.org/specification/v1_0/catalogs/basic/catalog.json`, which is also
its `catalogId`.

## Basic catalog: 18 components

Every component has a constant `component` name and an optional `weight`, a flex
factor that is valid only on a direct child of a Row or Column.

**Layout**

| Component | Properties |
|---|---|
| `Row` | `children` (required). `justify`: start, center, end, spaceBetween, spaceAround, spaceEvenly, stretch. `align`: start, center, end, stretch. |
| `Column` | Same as `Row`. |
| `List` | `children`. `direction`: vertical or horizontal. `align`. |
| `Card` | `child`: exactly one child. Wrap more than one in a Row or Column. |
| `Tabs` | `tabs[]`, each `{title, child}`. |
| `Modal` | `trigger` and `content`, both child IDs. |
| `Divider` | `axis`. |

**Display and media**

| Component | Properties |
|---|---|
| `Text` | `text` (Markdown allowed). `variant`: caption or body. |
| `Image` | `url`, `description`. `fit`. `variant`: icon, avatar, smallFeature, mediumFeature, largeFeature, header. |
| `Icon` | `name`: one of 59 enum names, or `{svgPath}`. |
| `Video` | `url`, `posterUrl`. |
| `AudioPlayer` | `url`, `description`. |

**Inputs.** All of these accept `@checks`.

| Component | Properties |
|---|---|
| `Button` | `child`, `action`. `variant`: default, primary, borderless. |
| `TextField` | `label`, `value` (required in 1.0), `placeholder`. `variant`: shortText, longText, number, obscured. |
| `CheckBox` | `label`, `value`. |
| `ChoicePicker` | `options[{label, value}]`, `value` (a string list), `label`. `variant`: multipleSelection or mutuallyExclusive. `displayStyle`: checkbox or chips. `filterable`. |
| `Slider` | `value`, `max`, `min`, `label`, `steps`. |
| `DateTimeInput` | `value` (ISO 8601), `enableDate`, `enableTime`, `min`, `max`, `label`. |

**Not in the basic catalog:** charts, tables, progress indicators, steppers,
dropdowns, spacers and code blocks. Domain catalogs supply these. Hermes needs
its own catalog; see the plan.

## Functions (14)

- **Validation** (return `validationResult`): `required`, `regex`, `length`,
  `numeric`, `email`.
- **Formatters:**
  - `formatString`, the only way to join strings:
    `formatString("Hello ${/user/name}")`.
  - `formatNumber`, `formatCurrency`, `formatDate` (TR35 patterns),
    `pluralize`.
- **Logic:** `and`, `or`, `not`.
- **Action:** `openUrl`, which needs user activation.
- **System function:** `@index`, valid only inside a template.

## v0.9 to v1.0 breaking changes

- **Version and MIME type.** The envelope is `"version": "1.0"`. The MIME type is
  now `application/a2ui+json`; it was `application/json+a2ui`.
- **Terms.** "client" is now "renderer" and "server" is now "agent". The schema
  files are `agent_to_renderer.json`, `renderer_to_agent.json` and
  `renderer_capabilities.json`.
- **The `@` prefix is reserved.**
  - Data bindings use `{"@path": "/a/b"}` and function calls use `{"@call": …}`.
  - Template `path` and the `updateDataModel` envelope's `path` stay bare.
  - Write a literal `@` key by doubling it: `@@`.
- **Component envelope.**
  - Some keys gained the prefix: `@accessibility`, `@checks`, `@catalogId` and
    `@metadata`.
  - `id` and `component` stay bare.
- **`theme` and `primaryColor` are removed.** A `createSurface` that carries
  `theme` fails strict validation. **This is good for Material You: the agent
  can't choose colors, and the app's theme always applies.**
- **`createSurface`.**
  - `catalogId` is optional. It becomes the surface default and is locked for
    the surface's lifetime.
  - It can carry `components` and `dataModel` inline.
  - New `metadata.extensions`.
- **Functions.**
  - `callFunction` is replaced by `callRendererFunction`.
  - New messages: `callAgentFunction`, `agentFunctionResponse` and
    `rendererFunctionResponse`.
- **`updateDataModel`.** `value` is required. `null` deletes the key.
- **Validation.** Checks return
  `ValidationResult{valid, code, message, severity}`.
- **Catalog rules.**
  - Catalogs now have `allowedParents` and `allowedChildren`.
  - `Surface` is a reserved name.
  - New error codes: `UNALLOWED_PARENT`, `UNALLOWED_CHILD`,
    `INVALID_FUNCTION_CALL` and `INVALID_RESERVED_KEY`.
- **Catalog files.**
  - `protocolVersion: "1.0"` is required.
  - `instructions` (Markdown for the LLM prompt) replaces `rules.txt`.
  - `$ref` resolves only locally, never over the network.
- **Several catalogs on one surface.** Resolution order is the component's
  `@catalogId`, then the surface default, then an error.

## A2A extension

- **URI:** `https://a2ui.org/a2a-extension/a2ui/v1.0`. Activate it with the
  `X-A2A-Extensions` header.
- **Agent card:** `params: {supportedCatalogIds: [...], acceptsInlineCatalogs}`.
- **Renderer to agent:** each message carries
  `metadata.a2uiRendererCapabilities = {"1.0": {supportedCatalogIds}}`. The
  scope is per message. If the entry is missing, the agent sends no A2UI on that
  turn.
- **Data model sync:** `metadata.a2uiRendererDataModel`.
- **Payload:** a DataPart with `kind: "data"` and
  `metadata.mimeType: application/a2ui+json`. `data` is an array of messages.
- **Processing:** non-transactional. Apply messages in order and skip bad ones.
  Don't repaint until the whole list is applied.
- **`action` messages:** `name`, `surfaceId`, `sourceComponentId`, `timestamp`,
  `context`. Optional: `userMessage`, `metadata`.

## Spec versus implementation: found while building the prototype

- **`checks` is not `@checks` in practice.** The evolution guide says v1.0
  renamed `checks` to `@checks`. But all of these use bare `checks`:
  - `a2ui_core` 0.7.0;
  - its bundled v1.0 `common_types`;
  - the basic catalog's own LLM instructions.

  The validator **rejects** `@checks` with `INVALID_RESERVED_KEY`. Hermes should
  emit `checks` for now and watch the a2ui repo for which side gets fixed.
- **An unknown component type gives an empty card, not an error.**
  - `processMessages` accepts a component type that no catalog has.
    `A2uiSurface` renders nothing in its place, and the diagnostic reaches error
    listeners only after the build.
  - **The risk:** a model that invents a `MapView` produces a blank card.
  - **The fix in Hermes:** check component types against the offered catalogs
    before mounting, and show the text fallback (mock 11).
- **Heading sizes.** `Text` maps `#`/`##`/`###` to headlineLarge, headlineMedium
  and headlineSmall. That is too loud in a chat column. Hermes overrides `Text`
  with the same schema and steps the headings down (mocks 01–07).
- **Card padding.** The basic `Card` uses 8dp padding. Hermes overrides it to
  16dp, in line with the "style it once in the theme" rule.

## Getting an LLM to write A2UI (inference formats)

- **The SDK builds the system prompt** from the catalog: component schemas,
  function schemas and `instructions`.
- **Express (default).** The model writes inside `<a2ui>…</a2ui>` in a
  positional DSL, for example `root = Card(Text($/flight/gate, "caption"))`. The
  compiler expands it to wire JSON and assigns IDs.
- **Direct JSON.** `<a2ui-json>…</a2ui-json>`, with fence stripping and healing
  of unterminated strings.
- **A2UI's own eval** (54 samples, gemini-3.8-flash):
  - median input tokens: 10,980 to 6,000;
  - median output tokens: 807 to 297;
  - pass@1 stays at 98.1%.
- **Streaming parse** heals open strings on progressive keys such as `text`.
  Every message is checked against `RendererState`. Invalid output can go back
  to the model so it corrects itself.

**Why the sentinel tags matter for Hermes.**
- **The model can put UI inside ordinary chat text.** Hermes already streams
  text deltas to the phone, and a `<a2ui>` block can sit in the middle of them.
- **Old clients, Telegram and the TUI keep working.** They get a text fallback
  in place of the block.

## Sources

- https://a2ui.org/specification/v1.0-evolution-guide/
- https://a2ui.org/specification/v1.0-a2ui-extension-specification/
- https://a2ui.org/specification/v1_0/catalogs/basic/catalog.json
- https://a2ui.org/specification/v1.0-basic-catalog-implementation-guide/
- https://a2ui.org/concepts/catalogs/
- https://a2ui.org/concepts/inference-formats/
- https://a2ui.org/
