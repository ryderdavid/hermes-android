# chat-model-sheet Specification

## Purpose
The per-chat model and thinking-effort sheet opened from the composer's model pill: a searchable model list with provider filters, and an action bar holding the effort menu, Cancel and Apply.
## Requirements
### Requirement: Thinking effort menu in the action bar
The thinking effort SHALL be a compact outlined pill at the start of the action bar, before Cancel and Apply, reading "Thinking" and the selected level with a drop-down arrow, spoken as "Thinking effort: <level>" with its expanded state. Tapping it SHALL open a "Thinking effort" menu of the supported levels as radio items. The sheet body SHALL hold no effort section.

#### Scenario: Choosing an effort
- **WHEN** the user opens the Thinking menu, taps "High" and then Apply
- **THEN** the menu closes, the pill reads "High" and the chat's effort is set to `high`

#### Scenario: Little room in the action bar
- **WHEN** large text leaves the pill too little width for its label and level
- **THEN** the pill drops the "Thinking" label and keeps the level

### Requirement: Search the model list
A search bar using the theme's search bar style (elevation 0, surface-container-high, stadium) SHALL filter models case-insensitively by model id, display name and provider (slug or name); every whitespace-separated word must match.

#### Scenario: Searching by name
- **WHEN** the user types "opus"
- **THEN** only models whose id, name or provider contains "opus" are listed

### Requirement: Provider filter chips
A horizontal row of filter chips SHALL offer "All" plus each provider present in the inventory, each with the count of models matching the current query. A chip with no matches SHALL stay visible but disabled. Filters combine with the query.

#### Scenario: Filtering to a provider
- **WHEN** the user searches "opus" and taps the OpenRouter chip
- **THEN** only OpenRouter models matching "opus" are listed and the other chips show their own counts for "opus"

### Requirement: Grouped list
Models SHALL be grouped under sticky provider headers in inventory order. A "Recent & default" group SHALL lead the list only when the app tracks recent models and no query or filter is active; otherwise the profile default is marked with a "Default" badge in its provider group. The selected row SHALL use the primary-container role with a check.

#### Scenario: Default badge
- **WHEN** the sheet opens and no recents are tracked
- **THEN** the profile default row shows a "Default" badge and no pinned group appears

### Requirement: Empty state
When no model matches, the sheet SHALL say so and offer a "Clear filters" action that clears the query and provider filter.

#### Scenario: No match
- **WHEN** the query and filter match nothing
- **THEN** an empty state with "Clear filters" appears, and tapping it restores the full list

### Requirement: One scroll with a pinned search header
The title, context chip and profile default SHALL scroll with the model list. The 48 dp search bar and provider chips SHALL pin above the list while a provider header and a full row still fit beneath them, with the provider headers pinned under them; otherwise (short or enlarged-text layouts, keyboard up) the search header SHALL scroll with the list.

#### Scenario: Scrolling a long list
- **WHEN** the user scrolls the model list
- **THEN** the title scrolls away while the search bar, chips and the current provider header stay at the top

### Requirement: Search focus keeps the search bar on top
Focusing search SHALL scroll the title away so the search header sits at the top. A new query or filter SHALL start the results under the search header without bringing the title back.

#### Scenario: Focusing search
- **WHEN** the user taps the search field and types a query that leaves few results
- **THEN** the title scrolls away and the search bar stays at the top of the sheet

### Requirement: Title and profile default
The sheet SHALL be titled "Model for this chat". The profile default SHALL show on one ellipsized line as "Default: <model>"; when its provider is known, tapping the line (a 48 dp target exposing its expanded state) SHALL toggle "· via <provider>".

#### Scenario: Revealing the provider route
- **WHEN** the user taps "Default: gpt-6.2-sol"
- **THEN** the line reads "Default: gpt-6.2-sol · via openai-codex", and a second tap hides the route

### Requirement: Context chip only when reported
When the gateway reports the chat's remaining context, a chip on the title row SHALL show the ring and "N% left" (or "Summarizing now" during compaction), spoken as the composer ring is. When it is not reported the sheet SHALL show nothing for context.

#### Scenario: Context not reported
- **WHEN** the sheet opens for a chat whose remaining context Hermes has not reported
- **THEN** no context chip or row appears

#### Scenario: Context reported
- **WHEN** Hermes reports 38% of the window used
- **THEN** a "62% left" chip appears on the title row

### Requirement: Ambiguous provider
When the chat's model id exists under several providers and no provider is known, Apply SHALL stay disabled until the user taps a row.

#### Scenario: Duplicate model id
- **WHEN** the sheet opens for a model offered by two providers
- **THEN** Apply is disabled until a provider's row is tapped

### Requirement: Safe-area bounds and pinned actions
The painted sheet and its drag handle SHALL stay at least 16 dp below the live top safe-area inset and within any horizontal safe-area insets. The scrim SHALL cover the full window. Cancel and Apply SHALL remain pinned above the active bottom navigation or keyboard obstruction, with 8 dp vertical padding in the action bar. Scrolling the sheet's content SHALL never displace the actions.

#### Scenario: Status bar or cutout inset changes
- **WHEN** the picker is open and the top safe-area inset changes
- **THEN** the rounded surface and handle move below the new inset plus 16 dp, leaving the scrim behind the status bar

#### Scenario: Searching on a short viewport
- **WHEN** the keyboard opens and leaves too little space for fixed search controls and results
- **THEN** the search keeps its focus and query, the controls and results remain scrollable, and Cancel and Apply stay above the keyboard

### Requirement: Non-obstructing feedback after Apply
Successfully applying a per-chat model setting SHALL update the composer pill without a success toast or snackbar. A failed change SHALL still show an error.

#### Scenario: Apply while a draft exists
- **WHEN** the user applies a model or thinking-effort change with unsent text in the composer
- **THEN** a successful change appears in the pill, the draft is preserved, and no success overlay covers the input
