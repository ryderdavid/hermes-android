# Spec Delta

## Purpose

Defines the trust tiers every Hermes surface belongs to: who wrote the
data, who wrote the code that draws it, which bridge it may have, and
where it may appear on a phone, an unfolded foldable and the desktop.

## ADDED Requirements

### Requirement: Every surface has exactly one trust tier
Each surface SHALL be assigned exactly one trust tier when it is
rendered, decided by its renderer and never by its payload. The tiers are
T0 native (drawn by Hermes native code, the `a2ui` renderer), T1 trusted
page (drawn by a page Hermes bundles, such as `canvas`), T2 model code
(HTML written by the model, including Open Design exports and off-catalog
simulations) and T3 third-party code (an MCP server's own interface).

#### Scenario: Native card
- **WHEN** the agent sends an `a2ui` surface
- **THEN** it is treated as T0

#### Scenario: Payload claims a tier
- **WHEN** a model-written HTML file declares itself trusted in its own
  content
- **THEN** it is still treated as T2

### Requirement: A renderer without a tier is not drawn
A surface whose renderer has no defined trust tier SHALL NOT be drawn.
The app SHALL show the surface's text fallback instead.

#### Scenario: Unknown renderer
- **WHEN** a surface arrives with a renderer that has no tier
- **THEN** the app shows the surface's text fallback and draws nothing
  else

### Requirement: A bridge never points at unmediated untrusted code
A surface whose drawing code was written by Hermes MAY have a bridge
(T0 actions and local bindings; T1 a typed, origin-scoped channel). A
surface whose drawing code was written by the model (T2) SHALL have no
bridge at all. A surface whose drawing code was written by a third party
(T3) SHALL reach the app and gateway only through a host that applies
policy to every message. No renderer SHALL both run model-written or
third-party code and hold an unmediated bridge.

#### Scenario: Model page asks for the host
- **WHEN** script in a T2 HTML artifact tries to message the app
- **THEN** there is no channel to receive it and nothing happens

#### Scenario: Bundled page sends a typed message
- **WHEN** the bundled canvas page sends an allowed, well-formed message
  on its channel
- **THEN** the app handles it

#### Scenario: Third-party view calls a tool
- **WHEN** a T3 view asks to call a tool
- **THEN** the request goes through the host's policy before anything
  runs

### Requirement: Native surfaces are live inline
A T0 surface SHALL render live inline in the transcript, with only
one-axis controls inline. On a window 840dp or wider, Expand SHALL open
it in the workspace pane beside the chat.

#### Scenario: Calculator card on a phone
- **WHEN** a native calculator card with sliders arrives on a 412dp
  window
- **THEN** the card is live in the transcript and its sliders work there

#### Scenario: Expand on an unfolded Fold
- **WHEN** the owner expands a native comparison on a window 884dp wide
- **THEN** the comparison opens in the pane beside the chat

### Requirement: Page surfaces show a poster inline and run live on expand
A T1 or T2 surface SHALL show a static poster inline and SHALL run live
only when expanded: full screen on a window narrower than 840dp, in the
workspace pane beside the chat at 840dp or wider, and in the workspace on
the desktop. Windows from 600dp to 839dp SHALL follow the phone
placement.

#### Scenario: Canvas on an unfolded Fold
- **WHEN** a canvas surface arrives on a window 884dp wide and the owner
  taps Expand
- **THEN** the transcript shows a poster, and the live canvas opens in the
  pane beside the chat

#### Scenario: Medium window
- **WHEN** a canvas surface is expanded on a window 700dp wide
- **THEN** it opens full screen, as on a phone

### Requirement: Third-party views stay off the phone unless opted in
A T3 surface SHALL show the tool's text result on a phone or foldable,
with an offer to open it on the desktop where a desktop host is
available, unless the owner has opted in for that server. On the desktop
it SHALL run in the mediated host.

#### Scenario: Third-party app view on a phone
- **WHEN** a tool with an MCP App interface returns on a phone and the
  owner has not opted in for that server
- **THEN** the transcript shows the tool's text result and no WebView is
  created

### Requirement: Every new renderer states its tier before it ships
A change that adds a renderer SHALL state the renderer's tier in its
design and SHALL follow the bridge and placement rules for that tier. The
gateway wire contract (`docs/ui-surfaces.md`) SHALL list every renderer
with its tier.

#### Scenario: Contract lists tiers
- **WHEN** the wire contract is read
- **THEN** each renderer it defines is listed with exactly one tier
