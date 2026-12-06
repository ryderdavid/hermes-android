## MODIFIED Requirements

### Requirement: Branch from a specific reply
Branch in new chat SHALL create and open a new chat that includes the selected reply and only the history through that reply. It SHALL leave the source intact and SHALL not fall back to branching later history when an exact boundary is unavailable. Branching SHALL resume the existing parent session and SHALL NOT create a new parent session when the gateway does not know the parent. A retry after an uncertain outcome (timeout, closed connection, pending answer) SHALL reuse the same request key so it cannot create a second branch; only a confirmed branch or an explicit refusal settles the key. Sources for the no-create guard and retry key: hmy-cwm, hmy-410.

#### Scenario: Branch from the middle of history
- **WHEN** the user branches at an older reply and the gateway accepts that boundary
- **THEN** the new conversation opens with that boundary and excludes all later turns

#### Scenario: Exact boundary unavailable
- **WHEN** an older gateway or unmapped reply cannot support exact branching
- **THEN** the client gives an understandable unavailable or error state, without creating a wrong branch

#### Scenario: Parent unknown to the gateway
- **WHEN** the gateway does not know the chat's parent session
- **THEN** branching is reported unavailable, nothing is sent, and no new parent session is created

#### Scenario: Timeout, then retry
- **WHEN** a branch request times out or the connection drops before an answer, and the user taps Branch again
- **THEN** the retry carries the same request key and opens the one branch the gateway made, not a second one
