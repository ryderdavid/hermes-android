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
view to call only tools of its own server that are marked as callable by
apps, and SHALL apply the existing approval rules to each call.

#### Scenario: Permitted read-only call
- **WHEN** a view calls an app-callable read-only tool of its own server
- **THEN** the call runs and the view receives the result

#### Scenario: Tool of another server
- **WHEN** a view asks for a tool from a different server
- **THEN** the call is refused and the view receives an error

#### Scenario: Tool not marked for apps
- **WHEN** a view asks for a tool of its own server that is not marked as
  callable by apps
- **THEN** the call is refused

#### Scenario: Call that needs approval
- **WHEN** a view calls a tool that needs the owner's approval
- **THEN** the usual approval prompt is shown before it runs

### Requirement: Messages from a view are untrusted
The host SHALL accept only well-formed messages of the documented kinds
from the frame it created, and SHALL drop everything else. A request by a
view to post a message or open a link SHALL need the owner's
confirmation.

#### Scenario: Forged sender
- **WHEN** a message arrives that did not come from the view's own frame
- **THEN** it is dropped

#### Scenario: Unknown message kind
- **WHEN** a view sends a message kind the host does not know
- **THEN** the host answers with an error and takes no action

#### Scenario: View asks to send a chat message
- **WHEN** a view asks the host to post a message into the conversation
- **THEN** the owner is asked to confirm first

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
