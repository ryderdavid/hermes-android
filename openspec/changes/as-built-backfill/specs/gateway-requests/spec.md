## ADDED Requirements

### Requirement: Gateway requests wait for a chat that can show them
When the gateway sends a clarify, approval, sudo, secret or agent-credential request for a session that no open chat can present yet, the app SHALL keep the request pending instead of refusing it, and SHALL deliver it when a chat for that session attaches or its route mounts again. A second approval for the same session SHALL wait behind the active one and be delivered once the first is answered. Request kinds outside that set SHALL be refused as unsupported. Sources: hmy-v3n.

#### Scenario: Approval for a watched session
- **WHEN** a terminal-command approval arrives for a session the app is watching but no chat is showing
- **THEN** the app does not answer "no handler", and the approval appears when that chat opens

#### Scenario: Two approvals at once
- **WHEN** two approvals arrive for the same session
- **THEN** the second waits and appears after the first is answered

#### Scenario: Socket drops
- **WHEN** the connection drops while requests are pending
- **THEN** the chat is told the requests are cancelled, and the gateway's resend after reconnect shows them again

### Requirement: Waiting approvals are visible from other screens
When an approval, question or secret waits in a chat that is not the screen in front, the app SHALL show an "Approval waiting · in <chat>" pill under the page header with Review and Dismiss. No pill SHALL show while that chat is in front. Review SHALL open the chat at the waiting card and SHALL answer nothing. With more than one request waiting elsewhere, the pill SHALL read "N approvals waiting" and Review SHALL open a list. Dismiss SHALL hide the pill until a new request arrives. Sources: hmy-rav (first shipped as a snackbar, replaced by the pill under hmy-jd3k).

#### Scenario: Approval in another chat
- **WHEN** the user is on the chat list and an approval arrives in chat "Deploy"
- **THEN** a pill reads "Approval waiting · in Deploy", and Review opens Deploy scrolled to the card

#### Scenario: The chat holding the card is open
- **WHEN** the approval's own chat is on screen
- **THEN** no pill shows over it

### Requirement: Opening from a notification does not stack screens
A notification tap delivered twice within 5 seconds (same id, action and payload) SHALL be handled once. Opening a chat from a notification SHALL push no second route when the same notification route is already on the stack, and share or quick-chat intents SHALL NOT cover a notification-opened chat. Sources: hmy-13e.

#### Scenario: Cold launch from an approval notification
- **WHEN** the user opens the app from an approval notification and the platform delivers the tap twice
- **THEN** one chat screen opens, its approval stays visible, and Back does not reveal a duplicate chat

#### Scenario: Share intent after a notification
- **WHEN** a share intent arrives just after a notification opened a chat
- **THEN** the notification-opened chat stays in front

### Requirement: MCP connection requests get an explicit card
The app SHALL handle the gateway's `connection.request` and `connection.update` requests with a native card in the owning chat and answer only through `connection.respond`, carrying that request's operation id and session, on the socket it came from. Approve SHALL be offered only for pending rows that install or enable an MCP server, plugin or skill and need no credentials; credential, sign-in and unknown rows SHALL be decline-only. Nothing SHALL be answered automatically. Frames SHALL apply in sequence order, and frames for another session SHALL be rejected. Sources: hmy-bvh.

#### Scenario: Installing an MCP server
- **WHEN** the agent asks to install an MCP server that needs no credentials
- **THEN** the chat shows a card with Approve and Decline, and tapping Approve sends one `connection.respond` for that request

#### Scenario: Sign-in or credential row
- **WHEN** a connection request needs a credential or a sign-in
- **THEN** the card offers Decline only and explains why

### Requirement: Connection card sits in the transcript and records its outcome in place
The connection card SHALL sit inline in the transcript right after the tool call that raised it, never in the composer area, and SHALL stay visible when its turn folds. After the gateway acknowledges an answer, the same card SHALL keep its size and position and replace its actions with a read-only Approved or Declined, with no Dismiss. Past the deadline the actions SHALL give way to "Timed out" and nothing is sent; a stale operation SHALL close the card in place without retry. Reopening the chat SHALL show a decided card without controls, and a restored card never answered SHALL stay inert until the gateway sends the request again. Sources: hmy-7ps.

#### Scenario: Approved
- **WHEN** the user taps Approve and the gateway acknowledges
- **THEN** the card keeps its bounds and shows "Approved" where the buttons were

#### Scenario: Reopening the chat
- **WHEN** the user reopens a chat whose connection card was declined
- **THEN** the card shows "Declined" in its place after its tool call, with no buttons

#### Scenario: Deadline passes
- **WHEN** the request's deadline passes unanswered
- **THEN** the buttons give way to "Timed out" and nothing is sent

### Requirement: Slow send acknowledgement is not a failure
The app SHALL wait up to 120 seconds for the gateway to acknowledge a prompt submit. A missing acknowledgement SHALL count as uncertain, not failed: the user's message stays, nothing is resent, and the chat reconciles from server history. Only an explicit gateway refusal SHALL say "Send failed" and put the draft and attachments back. Sources: hmy-41x.

#### Scenario: Busy gateway
- **WHEN** the gateway is busy with a long tool call and acknowledges a new message after 60 seconds
- **THEN** no "Send failed" notice appears and the message is not sent twice

#### Scenario: Gateway refuses
- **WHEN** the gateway rejects the submit
- **THEN** a "Send failed" notice shows, the bubble is removed, and the draft and attachments return to the composer
