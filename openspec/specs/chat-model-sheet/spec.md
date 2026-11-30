# chat-model-sheet Specification

## Purpose
The per-chat model and thinking-effort sheet opened from the composer's model pill: an effort control, a searchable model list with provider filters, and Apply.
## Requirements
### Requirement: Thinking effort as a connected button group
The sheet SHALL show a "Thinking effort" section title above an M3 Expressive connected button group listing the effort levels the app supports (no floating label on a filled field). The selected segment SHALL fill, round fully and show a check; the group SHALL scroll horizontally when the levels do not fit and reveal the selected level.

#### Scenario: Choosing an effort
- **WHEN** the user taps "High" and then Apply
- **THEN** "High" shows as the selected segment and the chat's effort is set to `high`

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

### Requirement: Effort control yields to search
While the search field has focus or holds a query, the effort section SHALL collapse so the list gets the room.

#### Scenario: Focusing search
- **WHEN** the user taps the search field
- **THEN** the effort section collapses, and it returns once the query is cleared and focus leaves

### Requirement: Ambiguous provider
When the chat's model id exists under several providers and no provider is known, Apply SHALL stay disabled until the user taps a row.

#### Scenario: Duplicate model id
- **WHEN** the sheet opens for a model offered by two providers
- **THEN** Apply is disabled until a provider's row is tapped

### Requirement: Safe-area bounds and pinned actions
The painted sheet and its drag handle SHALL stay at least 16 dp below the live top safe-area inset and within any horizontal safe-area insets. The scrim SHALL cover the full window. Cancel and Apply SHALL remain pinned above the active bottom navigation or keyboard obstruction. On regular viewports, the model list SHALL scroll independently of the controls; on short viewports the controls SHALL scroll with the list without displacing the actions.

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
