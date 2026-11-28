# A2UI 1.0: launch, renderers, Flutter packages

Researched 2026-11-12, the day after the announcement. Sources at the end.

## The announcement (Google Developers Blog, 2026-11-11)

"A2UI 1.0: Build delightful, fast, reliable agentic experiences", by Vishal
Motwani (A2UI PM) and the Google A2UI Team.

- **What 1.0 is.** The first stable version of the open generative-UI protocol.
  The agent answers with an interactive screen. Each app draws that screen with
  its own native components.
- **New in 1.0:**
  - **Two-way function calls.** For example, a date picker can check
    availability while the user browses.
  - **Accessibility support.**
  - **Extensions** for extra metadata.
- **Renderers:**

  | Platform | Package | A2UI version |
  |---|---|---|
  | Web | `@a2ui/react`, `@a2ui/angular`, `@a2ui/lit` | 1.0 |
  | Flutter (mobile, web, desktop) | `a2ui_flutter` | 1.0 |
  | iOS | SwiftUI (`swift/swiftui` in the a2ui repo) | 1.0 |
  | Android | Jetpack Compose | 0.9.1 ("1.0 coming soon") |
  | Lynx (ByteDance) | — | 0.9, adapting to 1.0 |

- **Agent SDKs:** TypeScript `@a2ui/agent`, Dart `a2ui_agent`, Python
  `a2ui-agent-sdk`. The Python SDK adds *Macros*, which expand components and
  bind data.
- **"Fast"** means:
  - **A2UI Express:** a compact positional format, so the model writes fewer
    tokens.
  - **"System one" decision models:** they pick components instead of writing
    text.
  - **Streaming:** the UI arrives while the agent is still working.
- **"Reliable"** means:
  - **The server binds data and child components,** so sensitive values never
    pass through the model.
  - **The agent can only place registered components.**
- **Adopters:**
  - **Outside Google:** Atlassian (Jira), Alation, Bloomberg, and ByteDance
    (Lynx, plus its "Jev" decision model).
  - **Inside Google:** Gemini Notebook. Gemini runs 0.9.1 for registered agents.
    Gemini Enterprise is moving to 1.0.
- **MCP Apps:** the web and Flutter renderers also run inside MCP Apps (Claude,
  Gemini). See https://a2ui.org/guides/a2ui-in-mcp-apps/.
- **Playground:** the CopilotKit A2UI Playground,
  https://go.copilotkit.ai/a2ui-playground.

**Release status conflict.** The a2ui repo README still calls v0.9.1 the
production release and v1.0 a release candidate. The blog and a2ui.org call v1.0
stable. **Expect small spec fixes for a few weeks.** Open repo issues include
#3507 (the catalog resets when `catalogId` is left out of an incremental
`updateComponents`) and #3520 (a `createSurface` description is inconsistent).

## Flutter: package picture

`genui` and `genui_a2ui` are both **discontinued**. Do not start on them.

| Package | Version | Role |
|---|---|---|
| `a2ui_core` | 0.7.0 | Message processing and surface state (signals). Supports v0.9, v0.9.1 and v1.0. Pure Dart. |
| `a2ui_flutter` | 0.3.0 | Renders surfaces as Flutter widgets. Supports v0.9 and v1.0. Depends on `a2ui_core ^0.7.0`, `video_player`, `path_parsing`. Needs Flutter >= 3.38, so it works with our 3.44.0 pin. |
| `a2ui_agent` | 0.3.0 | Model side: `A2uiGenerator`, prompt building, Express parser (antlr4), validation. |
| `genui` | 0.10.4 | **Discontinued.** Replaced by `a2ui_flutter`. |
| `genui_a2ui` | 0.7.0 | **Discontinued.** Replaced by `genui_a2a`. |

There is a migration skill in the a2ui repo:
`.agents/skills/a2ui-migration/SKILL.md`.

### Key classes

- **Processing and state:** `MessageProcessor<T>`, `SurfaceModel<T>`,
  `SurfaceGroupModel`, `DataModel`.
- **Rendering and catalogs:** `ComponentImplementation`,
  `CatalogImplementation`, `A2uiSurface` (the widget), `A2uiMarkdown`,
  `basicCatalog()`, `BasicCatalog.v1_0Id`.
- **Talking to the agent:** `RendererToAgentMessageProcessor`,
  `RendererFunctionCalls`.

```dart
final processor = MessageProcessor<ComponentImplementation>(
  catalogs: [basicCatalog(openUrl: launchUrl), hermesCatalog],
  outboundListener: sendToAgent,   // actions/errors -> our transport
  unifiedOutbound: true,
);
processor.processMessages(jsonListFromGateway);
// ...
A2uiSurface(surface: processor.model.getSurface('trip_picker'))
```

To add a custom component, write a `ComponentImplementation` with a schema from
`json_schema_builder` and a `builder`:

```dart
builder: (context, node, props, buildChild) => …
```

These helpers read the component's properties: `props.string`, `props.number`,
`props.writable(key)` and `props.action(key)`. An action needs user activation,
so call it only from a gesture handler.

### What the app owns

- **Transport.** The packages ship no A2A or HTTP client. Advertise capabilities
  with
  `getRendererCapabilities(CapabilitiesOptions(versions: [A2uiProtocolVersion.v1_0]))`.
  Send `getRendererDataModel()` back with each message.
- **Theming.** The protocol removed `theme`/`primaryColor` in 1.0, so the agent
  does not choose colors. The basic components are Material widgets, so under
  `MaterialApp` they take the app's `ThemeData`. Verified in the prototype:
  they follow `hermesTheme`.

## Sources

- https://developers.googleblog.com/a2ui-10-build-delightful-fast-reliable-agentic-experiences/
- https://pub.dev/packages/a2ui_flutter · https://pub.dev/packages/a2ui_core · https://pub.dev/packages/a2ui_agent
- https://pub.dev/packages/genui · https://pub.dev/packages/genui_a2ui · https://github.com/flutter/genui
- https://github.com/a2ui-project/a2ui/blob/main/specification/v1_0/docs/evolution_guide.md
