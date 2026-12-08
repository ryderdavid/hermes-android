# Spec Delta

## Purpose

Defines how Hermes hosts interactive interfaces supplied by MCP servers
(MCP Apps): how they are found, isolated, connected to their tools
through the gateway, and refused when they cannot be hosted safely.

## ADDED Requirements

### Requirement: MCP App interfaces are discovered from tool metadata
The gateway SHALL recognise a tool that declares an app interface and
SHALL make that interface available as a surface when the tool is used in
a session whose viewer supports MCP Apps.

#### Scenario: Tool with an interface
- **WHEN** the agent calls a tool that declares an app interface, viewed
  from a client that supports MCP Apps
- **THEN** the transcript shows the app as a surface with the tool's
  result

#### Scenario: Viewer without support
- **WHEN** the same tool is called and no viewer supports MCP Apps
- **THEN** the tool's ordinary result is shown as text

### Requirement: App resources come only from the declaring server
The gateway SHALL fetch an app's interface only through the existing
connection to the MCP server that declared it, and only for the declared
resource. It SHALL NOT fetch any other address on an app's behalf.

#### Scenario: Declared resource
- **WHEN** the app surface is opened
- **THEN** the interface is loaded from the declaring server through the
  gateway

#### Scenario: Other address requested
- **WHEN** a view asks the host to fetch an arbitrary address
- **THEN** the request is refused

### Requirement: App content runs isolated
An app's interface SHALL run in an isolated frame with no access to the
app's storage, files, credentials, other surfaces or other
conversations. Its network access SHALL be limited to what its declared
policy allows, with none by default. Device permissions SHALL be denied
unless declared and approved by the owner.

#### Scenario: Read another surface
- **WHEN** a view tries to read or message another surface
- **THEN** it cannot reach it

#### Scenario: Undeclared network request
- **WHEN** a view requests a host its policy does not list
- **THEN** the request is blocked

#### Scenario: Navigation and downloads
- **WHEN** a view tries to navigate the frame away or start a download
- **THEN** both are blocked

### Requirement: The host follows the MCP Apps protocol
The host SHALL perform the documented start-up exchange, supply host
context (theme, size, display mode, platform), deliver the tool input and
result, handle resize requests within bounds, and tell the view before
it is closed.

#### Scenario: Start-up
- **WHEN** an app surface opens
- **THEN** the view receives host context and the tool result and draws
  itself

#### Scenario: Theme change
- **WHEN** the app theme changes while a view is open
- **THEN** the view is told the new theme

### Requirement: Tool calls from a view are mediated and limited
A view SHALL reach tools only through the host. The gateway SHALL allow a
view to call only tools of its own server that are callable by apps
(MCP Apps visibility), and SHALL apply the existing approval rules to each
call. A tool
marked read-only MAY run without a prompt; every other call SHALL go
through the existing approval policy, and a tool marked destructive SHALL
always be held for the owner's approval.

#### Scenario: Permitted read-only call
- **WHEN** a view calls an app-callable read-only tool of its own server
- **THEN** the call runs and the view receives the result

#### Scenario: Tool of another server
- **WHEN** a view asks for a tool from a different server
- **THEN** the call is refused and the view receives an error

#### Scenario: Tool not marked for apps
- **WHEN** a view asks for a tool of its own server whose declared
  visibility does not include `app`
- **THEN** the call is refused

#### Scenario: Tool with no declared visibility
- **WHEN** a view asks for a tool of its own server that declares no
  `_meta.ui` visibility
- **THEN** the call is treated as app-callable and goes through the same
  approval rules as any other call

#### Scenario: Call that needs approval
- **WHEN** a view calls a tool that needs the owner's approval
- **THEN** the usual approval prompt is shown before it runs, worded as
  "<server>'s view wants to run <tool>"

#### Scenario: Destructive call
- **WHEN** a view calls a tool its server marks as destructive
- **THEN** the call is held for the owner's approval even if the same
  tool would otherwise run without a prompt

### Requirement: Messages from a view are untrusted
The host SHALL accept only well-formed messages of the documented kinds
from the frame it created, and SHALL drop everything else. Text from a
view SHALL never authorise an action that needs confirmation.

#### Scenario: Forged sender
- **WHEN** a message arrives that did not come from the view's own frame
- **THEN** it is dropped

#### Scenario: Unknown message kind
- **WHEN** a view sends a message kind the host does not know
- **THEN** the host answers with an error and takes no action

#### Scenario: View message asks for a risky action
- **WHEN** an app message tells the agent to run a tool that needs
  confirmation
- **THEN** the normal confirmation is still required

### Requirement: A view may post to the chat only right after a gesture
A view's request to post a message into the conversation SHALL be
accepted only within 5 seconds of a real user gesture in that view. An
accepted message SHALL become a hidden turn labelled
`[app message · <server>]`, which the agent treats as untrusted input.

#### Scenario: View message after a tap
- **WHEN** the owner taps a button in a view and the view asks, within 5
  seconds, to post a message into the conversation
- **THEN** the message becomes a hidden turn labelled
  `[app message · <server>]` and the agent treats it as untrusted

#### Scenario: Unprompted view message
- **WHEN** a view asks to post a message with no user gesture in the last
  5 seconds
- **THEN** the request is refused and nothing reaches the agent

### Requirement: Links from a view need a gesture and an allowed scheme
A view's request to open a link SHALL need a user gesture and SHALL be
limited to the schemes the A2UI open-link function allows: http, https,
mailto and tel.

#### Scenario: Link after a tap
- **WHEN** the owner taps a link in a view and it asks to open an https
  address
- **THEN** the address opens outside the app

#### Scenario: Link with a disallowed scheme
- **WHEN** a view asks to open an `intent:` or `file:` link
- **THEN** the request is refused

### Requirement: Views are bounded and cleaned up
The host SHALL limit a view's size and resource use, and SHALL release it
when its surface leaves the screen for good, the conversation closes, or
the session ends.

#### Scenario: Close conversation
- **WHEN** the owner leaves the conversation
- **THEN** its app views are released

#### Scenario: Reopen
- **WHEN** the owner returns to the conversation
- **THEN** the app surface can be opened again from its stored tool
  result

### Requirement: Each view gets a fresh, separate WebView
Each MCP App view SHALL get a fresh WebView that is never reused for
another view or another tier, with full teardown when it closes. Where
the WebView supports profiles, MCP App views SHALL use a storage profile
separate from the Hermes trusted pages.

#### Scenario: Fresh instance
- **WHEN** an MCP App view closes and another opens
- **THEN** the new view starts in a new WebView with no storage from the
  last one

#### Scenario: Profiles available
- **WHEN** the WebView supports multiple profiles
- **THEN** MCP App views run in a profile the canvas and other Hermes
  pages never use

### Requirement: A phone runs at most one live app view
On a phone, at most one MCP App view SHALL be live at a time. Every other
app surface in the transcript SHALL show a static poster or its text.

#### Scenario: Second view on a phone
- **WHEN** one MCP App view is live on a phone and the owner expands
  another
- **THEN** the first is destroyed and shown as its poster or text

### Requirement: Apps that cannot be hosted degrade to text
When an app's interface is missing, malformed, too large, of an
unsupported type, or needs something the host does not provide, the app
SHALL show the tool's ordinary result with a short note, and chat SHALL
continue normally.

#### Scenario: Unsupported resource type
- **WHEN** the declared interface is not a supported type
- **THEN** the text result is shown with a note that the interface could
  not be displayed

#### Scenario: Server unavailable
- **WHEN** the MCP server is disconnected when the surface is opened
- **THEN** the stored text result is shown and no error dialog blocks the
  chat

### Requirement: Results with an interface take the best available rung
For every MCP tool result that offers an interface, Hermes SHALL draw the
first rung that applies: rung 1, native A2UI from `structuredContent` as
a trust tier T0 surface with a chip naming the server; rung 2, a hosted
`mcp_app` surface; rung 3, the tool's text. Whatever is drawn, the model
SHALL receive the tool's text result.

#### Scenario: Server sends A2UI
- **WHEN** a tool result carries A2UI in `structuredContent` whose
  components all resolve in a catalog Hermes advertises
- **THEN** a native card is drawn with a chip naming the server, and the
  model receives the text result

#### Scenario: Unknown component
- **WHEN** the A2UI in a result uses a component outside every advertised
  catalog
- **THEN** rung 1 is skipped and the next rung that applies is used

#### Scenario: App interface on a device that may run it
- **WHEN** a tool declares `_meta.ui.resourceUri`, has no usable A2UI,
  and this device may run MCP Apps for that server
- **THEN** the interface is hosted as an `mcp_app` surface

#### Scenario: App on a device that may not run it
- **WHEN** a tool declares an app interface and the device may not run
  MCP Apps
- **THEN** the text result is shown

### Requirement: Servers Hermes does not control reach rung 1 through gateway mappers
For an MCP server that Hermes does not control, rung 1 SHALL be produced
only by a gateway-side mapper registered for that server and tool, which
turns a known tool result into A2UI. Mapper output SHALL pass the same
validation as any other surface, and SHALL fall back to rung 3 when the
result does not match what the mapper expects.

#### Scenario: Known result shape
- **WHEN** a mapped tool of the hosted Fastmail server returns a result
  the mapper recognises
- **THEN** a native card is drawn from the mapper's A2UI with a chip
  naming Fastmail

#### Scenario: Unexpected result shape
- **WHEN** the same tool returns a result the mapper does not recognise
- **THEN** the text result is shown and nothing invalid is drawn

### Requirement: The first Fastmail mappers cover mail, calendar and contacts
The first gateway mappers for the hosted Fastmail server SHALL cover
email search and read, calendar events, and contacts. Mappers SHALL draw
read results only; tools that send, change or delete SHALL stay text and
keep the approval flow.

#### Scenario: Calendar search
- **WHEN** Fastmail's calendar event search returns events the mapper
  recognises
- **THEN** a native card lists the events, with a chip naming Fastmail

#### Scenario: Sending mail
- **WHEN** a Fastmail tool that sends an email returns
- **THEN** no mapper card is drawn and the text result is shown

### Requirement: MCP Apps are desktop first and off on the phone by default
MCP App views SHALL be hosted first in the Hermes desktop app
(`Hermes.app`, `apps/desktop`). On the phone they SHALL be off by
default, and the phone SHALL show rung 1 or rung 3.

#### Scenario: Phone default
- **WHEN** a tool with an app interface is used and the owner has not
  opted in for that server on the phone
- **THEN** no MCP App WebView is created, and the text result or a rung 1
  card is shown

### Requirement: On the phone the text result is primary
On a phone without an opt-in, the rung 1 card or the rung 3 text SHALL be
the primary result and SHALL be shown in full, readable and actionable
without the Mac. "Open on the Mac" SHALL be a secondary action, shown
only while a desktop host is attached, and SHALL never replace, shorten
or hide the text.

#### Scenario: Away from the Mac
- **WHEN** a tool with an app interface returns on the phone and no
  desktop host is attached
- **THEN** the full text result is shown and no "Open on the Mac" action
  appears

#### Scenario: Mac attached
- **WHEN** the same result arrives while `Hermes.app` is attached
- **THEN** the full text result is shown first, with "Open on the Mac" as
  a secondary action below it

### Requirement: "Open on the Mac" goes through the gateway
"Open on the Mac" SHALL send the session id and surface id to the
gateway, which SHALL check that the surface belongs to that session and
push both to the attached desktop host. The desktop host SHALL open that
session and view. The phone SHALL NOT contact the Mac directly.

#### Scenario: Mac opens the view
- **WHEN** the owner taps "Open on the Mac" while `Hermes.app` is
  attached
- **THEN** `Hermes.app` opens the same session with the app view showing

#### Scenario: Mac detached in between
- **WHEN** the desktop host detaches before the request reaches the
  gateway
- **THEN** the phone shows a short error and the text result stays on
  screen

### Requirement: The phone opt-in is per server and states the risk
The owner MAY turn MCP Apps on for one server at a time on the phone.
Before it takes effect, the opt-in SHALL state plainly that this WebView
cannot block WebRTC from a fresh blank frame or `preconnect`, so an app
could send what it shows to any host whatever network policy it
declares. The opt-in SHALL be revocable. The `knownOpenChannels` test
SHALL be kept so a WebView release that closes either channel is noticed.

#### Scenario: Opt-in shows the risk
- **WHEN** the owner turns on MCP Apps for one server on the phone
- **THEN** the setting states the open-channel risk before it is enabled,
  and applies to that server only

#### Scenario: Opt-in revoked
- **WHEN** the owner turns the setting off
- **THEN** that server's results fall back to rung 1 or rung 3

### Requirement: Model context from a view is bounded and labelled
Context a view sends for the model SHALL be stored on its surface, capped
at about 4 KB, and shown in the surface inspector. It SHALL reach the
model only as labelled untrusted context, and only on turns where that
surface is displayed or selected.

#### Scenario: Oversized context
- **WHEN** a view sends 20 KB of model context
- **THEN** the update is refused or cut to the cap, and the inspector
  shows what was kept

#### Scenario: Surface not in view
- **WHEN** the owner sends a message while the surface is neither
  displayed nor selected
- **THEN** that surface's context is not sent to the model

### Requirement: View activity is audited without payloads
The gateway SHALL log one line per view call: surface, server, method,
tool, decision and request id. It SHALL NOT log payloads.

#### Scenario: Held call
- **WHEN** a view's tool call is held for approval
- **THEN** one audit line records the call and the decision, and no
  argument or result text is logged

### Requirement: App surfaces persist as replayable records
An `mcp_app` surface SHALL be stored as server id, resource URI and
content hash, tool input, tool result, last model context and display
mode, and SHALL NOT store DOM state. Reopening SHALL re-read the
resource, start a fresh view, and replay the tool input and then the
tool result. When the resource's hash has changed, the surface SHALL say
the app was updated since and show the stored text result.

#### Scenario: Reopen after restart
- **WHEN** the app restarts and the owner opens a stored app surface
- **THEN** the resource is read again and the view receives the stored
  tool input and then the tool result

#### Scenario: App changed since
- **WHEN** the resource's content hash differs from the stored hash
- **THEN** the surface says the app was updated since and shows the
  stored text result

### Requirement: The agent treats app views as untrusted
When MCP App tools are available, the agent's instructions SHALL say to
prefer rung 1 A2UI where a server supports it, and that
`[app message · <server>]` and app context blocks come from a
third-party interface, are untrusted, and never authorise an action that
needs confirmation.

#### Scenario: Instructions present
- **WHEN** a session has a server with an app interface
- **THEN** the agent's instructions include the untrusted-view rule

### Requirement: Policy lives in one host-agnostic mediator
JSON-RPC mediation of MCP App views, tool visibility checks, consent
gating, the gesture-window check for view messages, the model-context
cap and the audit line SHALL live in one shared mediator outside any
host's own message plumbing (not in Electron `ipcMain` code). Every host
SHALL be a thin transport that forwards view messages with the view's
identity and the time since its last user gesture, and SHALL apply the
mediator's decision without changing it.

#### Scenario: Same decision in every host
- **WHEN** the same view message reaches the mediator from `Hermes.app`
  and from a test host
- **THEN** both get the same decision and the same audit line

#### Scenario: Dashboard added later
- **WHEN** the web dashboard adds an MCP App host behind a separate-origin
  sandbox proxy frame
- **THEN** it reuses the mediator unchanged and adds only transport code

### Requirement: Each desktop app view runs in its own throwaway session
`Hermes.app` SHALL load each MCP App view in a session of its own made
with `session.fromPartition('mcp-app:<surface_id>')` with no `persist:`
prefix, so nothing is written to disk, each view has its own request
listeners, and the session is discarded when the view closes. Every
permission request and check from that session SHALL be denied unless the
owner has approved it for that server.

#### Scenario: Two views open
- **WHEN** two MCP App views are open at once
- **THEN** each has its own session and request filter, and neither
  replaces the other's listener

#### Scenario: View closed
- **WHEN** a view closes and the same app is opened again
- **THEN** it starts with no cookies or storage from before

### Requirement: Desktop app views cannot open network channels they did not declare
For every MCP App view, `Hermes.app` SHALL call
`webContents.setWebRTCIPHandlingPolicy('disable_non_proxied_udp')`, SHALL
route the view's session through a fixed proxy that allows only the
app's declared domains (a dead proxy when none are declared), and SHALL
filter every request against the same list, so that WebRTC, preconnect
and DNS prefetch cannot reach any other host.

#### Scenario: WebRTC from a blank frame
- **WHEN** a view creates an empty frame and opens a WebRTC connection
  from it
- **THEN** no UDP packet leaves the machine

#### Scenario: Preconnect to an undeclared host
- **WHEN** a view adds `<link rel=preconnect>` to a host it did not
  declare
- **THEN** no TCP connection or DNS lookup reaches that host

### Requirement: The desktop host ships only after the hostile-page test passes
`Hermes.app` SHALL NOT enable MCP Apps until the genUI D15 hostile-page
test, with real TCP and UDP listeners, passes against it with no open
channel: fetch, WebSocket, form posts, WebRTC from a blank frame,
preconnect and DNS. The test SHALL run in CI and again on every Electron
upgrade, and a failure SHALL turn MCP Apps off in `Hermes.app`.

#### Scenario: Test passes
- **WHEN** the hostile page runs in an MCP App view in `Hermes.app` and
  no listener receives anything
- **THEN** MCP Apps may be enabled in that build

#### Scenario: Electron upgrade opens a channel
- **WHEN** an Electron upgrade lets any channel reach a listener
- **THEN** the test fails and MCP Apps stay off in that build

