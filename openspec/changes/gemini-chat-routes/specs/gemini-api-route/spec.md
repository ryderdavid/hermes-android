# Spec Delta

## Purpose

The metered Gemini API route (provider `gemini`): off until the owner
turns it on, its key read from 1Password Connect, a monthly budget with
per-call usage, and its use as an orchestrator.

## ADDED Requirements

### Requirement: The Gemini API route is off until the owner turns it on
Provider `gemini` SHALL be unavailable for chats, threads and auxiliary
tasks until the owner has turned it on and linked a key that works. A
Gemini or Google API key in the environment SHALL NOT turn it on. The
route SHALL be labelled Metered wherever it is named.

#### Scenario: Key in the environment, route off
- **WHEN** `GEMINI_API_KEY` is set and the route is off
- **THEN** the picker shows the Gemini API row as unavailable with "Turn on
  the Gemini API in Settings", and no call is made

#### Scenario: Turned on
- **WHEN** the owner turns the route on and the key test succeeds
- **THEN** Gemini API models can be selected

### Requirement: The owner chooses where the Gemini API may be used
With route B on, Gemini API models SHALL run only where the owner allowed
them: chats (allowed by default), delegated tasks (not allowed by default)
and background tasks such as titles, summaries and compression (not
allowed by default). A refused use SHALL say which setting allows it.
Automatic provider selection SHALL never choose the Gemini API.

#### Scenario: Delegation not allowed
- **WHEN** route B is on, delegated tasks are not allowed, and a chat on a
  Gemini API model delegates a task without naming a model
- **THEN** the delegated task runs on the delegation default model, not the
  Gemini API, and no Gemini API call is recorded for it

#### Scenario: Delegation asks for a Gemini API model while not allowed
- **WHEN** a delegated task asks for `gemini-4-neon` on the Gemini API and
  delegated tasks are not allowed
- **THEN** the request is refused with "The Gemini API is not allowed for
  delegated tasks (Settings → Model → Gemini)"

#### Scenario: Background task
- **WHEN** route B is on, background tasks are not allowed, and the title
  model is set to a Gemini API model
- **THEN** the title is made by the next auxiliary candidate and no Gemini
  API call is recorded

#### Scenario: Never chosen automatically
- **WHEN** no provider is configured, route B is on with a working key,
  and another provider has a key
- **THEN** automatic selection picks the other provider, never the Gemini
  API

### Requirement: The key comes from 1Password Connect and is never stored
The configuration SHALL hold only a 1Password reference for the key. The
gateway SHALL read the key through 1Password Connect, SHALL keep it only
in memory, and SHALL NOT write it to `config.yaml`, `.env`, any cache
file, logs, transcripts, error text or diagnostics. The paste-a-key flow
SHALL be refused for `gemini` while a reference is set. The app SHALL
never receive the key.

#### Scenario: Linking the key
- **WHEN** the owner enters `op://Private/Gemini API/credential` and taps
  Test
- **THEN** the gateway reads the key through Connect, makes one free call,
  and answers "Key works" without returning the key

#### Scenario: Nothing on disk
- **WHEN** the route has served calls and the gateway's files and logs are
  searched for the key
- **THEN** it is found in none of them

#### Scenario: Key refused
- **WHEN** Google refuses the key twice in a row
- **THEN** the route becomes unavailable with "The Gemini API key from
  1Password was refused"

### Requirement: Every call is recorded with its tokens and cost
The gateway SHALL record each Gemini API call with its time, session,
model, input, cached, output and thinking tokens, and its estimated cost
from the dated Google rate card, including calls made by threads and
auxiliary tasks.

#### Scenario: A chat turn with two calls
- **WHEN** an orchestrator turn makes two Gemini API calls
- **THEN** two ledger rows exist with their token counts and estimated
  costs

### Requirement: A monthly budget is checked before every call
The owner SHALL set a monthly budget in US dollars, defaulting to 40 and
labelled as coming from the owner's stated credit. Before each call the
gateway SHALL refuse the call when this month's estimated spend has
reached the budget. At 80% the chat SHALL show one notice per month.

#### Scenario: Budget reached with Stop chosen
- **WHEN** this month's estimate reaches the budget and the at-limit
  choice is Stop
- **THEN** the next turn on the route makes no call and ends with a
  message giving the amount used and the budget

#### Scenario: Budget raised
- **WHEN** the owner raises the budget above this month's spend
- **THEN** the next turn on the route runs

### Requirement: At the limit the route stops or falls back as the owner chose
The owner SHALL choose Stop or Fall back for the budget limit. With Fall
back, the turn SHALL move to the owner's chosen fallback model and the
chat SHALL say so once. No other automatic move between routes SHALL
happen.

#### Scenario: Fall back to Antigravity
- **WHEN** the budget is reached, the choice is Fall back, and the fallback
  is Antigravity `gemini-4-neon`
- **THEN** the turn runs on Antigravity and the chat shows "Gemini API
  budget reached; this chat now uses gemini-4-neon"

### Requirement: A Gemini API chat orchestrates by default
A new chat on the Gemini API route SHALL start in coordinator mode, which
the owner can turn off per chat. Threads it starts SHALL use the
delegation route the owner configured, not the Gemini API route by
default; a thread that does run on the Gemini API SHALL be charged to the
budget.

#### Scenario: Handing off work
- **WHEN** the orchestrator delegates an implementation task with no
  route named
- **THEN** the thread runs on the configured delegation route and adds
  nothing to the Gemini API ledger

### Requirement: Gemini API cards use the native surface tools
A Gemini API chat SHALL be offered the native surface tools under the
viewer rules, and SHALL stream a card's parts when the route delivers the
call's arguments in more than one piece; otherwise the card SHALL appear
as one snapshot.

#### Scenario: Card from the Gemini API
- **WHEN** a Gemini API chat with the app attached draws a comparison card
- **THEN** the card appears in the chat, streamed if its arguments arrived
  in pieces

### Requirement: The Gemini API is classified as a cloud model
The inference-locality classification SHALL report provider `gemini` at
its Google endpoint as not local.

#### Scenario: Locality
- **WHEN** a chat's runtime resolves to provider `gemini`
- **THEN** `runtime_is_local` returns false

### Requirement: Route B offers the Gemini 4 models
Route B SHALL offer `gemini-4-hydrogen`, `gemini-4-neon` and
`gemini-4-carbon`, with `gemini-4-neon` as the default until the owner
changes it. When the key is linked, the gateway SHALL check these ids
against the Gemini API's model list. An id the API does not list SHALL be
shown as unavailable with that reason, and no other model SHALL be used
in its place.

#### Scenario: All three listed
- **WHEN** the owner links a key and the API lists all three ids
- **THEN** the picker shows Hydrogen, Neon and Carbon under the Gemini
  API, labelled Metered, with Neon as the default

#### Scenario: An id missing from the API
- **WHEN** the API does not list `gemini-4-carbon`
- **THEN** Carbon is shown under the Gemini API as not available, with
  the reason, and choosing another model is left to the owner
