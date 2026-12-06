## ADDED Requirements

### Requirement: Project screen has five bottom destinations
The project screen SHALL use a project-scoped Material 3 navigation bar with five labelled destinations, in this order: Chats, Overview, Files, Assets, Activity. There SHALL be no top tabs, and Chats SHALL be selected when the screen opens. Each destination SHALL keep its own scroll position, search, filter and folder while the user switches between them, and SHALL show its own view title. The app bar SHALL show Back (Close for a fullscreen dialog, nothing at the root), the project's mark and name on one line, and a Project actions menu with Rename, Archive and Delete. Sources: hmy-1um.

#### Scenario: Opening a project
- **WHEN** the user opens a project
- **THEN** the bottom bar shows Chats, Overview, Files, Assets and Activity with labels, Chats is selected, and no top tabs appear

#### Scenario: Switching destinations keeps state
- **WHEN** the user scrolls Chats, switches to Files, opens a folder, and switches back
- **THEN** Chats is at the same scroll position and Files still shows the opened folder when revisited

#### Scenario: Deleting a project
- **WHEN** the user chooses Delete from Project actions
- **THEN** the app asks for confirmation, keeps the project's chats as Unassigned, and offers Retry if the delete fails

### Requirement: Project chats in the workspace style
The project's Chats destination SHALL list chats in the same style as the main Chats destination: each row shows the chat's mark (morphing while the chat runs), its title, a one-line preview, a tonal status chip with the relative time, and a move control. Rows SHALL be grouped by date bucket. A filter SHALL offer All, Recent and Archived, where All hides archived chats. An extended New chat button SHALL show on Chats only and hide while the keyboard is open. Sources: hmy-nwx.

#### Scenario: Chats list
- **WHEN** a project with running and finished chats from several days is open on Chats
- **THEN** rows appear in date groups, the running chat's mark morphs and shows a Running chip, finished chats show Done, and each row shows its relative time

#### Scenario: Recent filter
- **WHEN** the user picks Recent in the filter
- **THEN** the list narrows to the recent window and a note offers Show all

### Requirement: Project chat search and filter on demand
Search and filter SHALL appear only in the Chats header and only when the project has chats. Opening search SHALL jump to the top and focus a search bar; closing it SHALL clear the query. System Back SHALL close a visible search before leaving the project. A search kept open on another destination, or hidden because the last chat went away, SHALL NOT hold Back. The app-bar Back SHALL always leave the project. Sources: hmy-1um, hmy-o8v.

#### Scenario: Back with a visible search
- **WHEN** the search is open on Chats and the user presses system Back
- **THEN** the search closes and clears, and the project stays open

#### Scenario: Back with a hidden search
- **WHEN** the search was left open on Chats and the user is now on Files, or a refresh removed the last chat
- **THEN** system Back leaves the project in one press

### Requirement: Project empty states say what is empty
The Chats destination SHALL distinguish an empty project ("No chats yet", no search or filter), a query with no match ("No matches", naming the query), and a filter with no chats ("No chats in this filter", with a Filter chats button). A project whose only chats are archived SHALL show the filter state on All without offering a Show all control. A Files folder with no reported subfolders SHALL say that Files lists the folder paths the gateway reports, not the host filesystem. Sources: hmy-47u, hmy-rgi, hmy-0lb.

#### Scenario: Filter matches nothing
- **WHEN** a filter leaves no chats and no query is typed
- **THEN** the screen says no chats are in this filter and offers Filter chats, without mentioning an empty search

#### Scenario: Only archived chats
- **WHEN** every chat in the project is archived and the filter is All
- **THEN** the empty state points to another filter, no Show all appears, and Archived is reachable from Filter chats

#### Scenario: Files leaf
- **WHEN** the user opens a Files folder with no reported subfolders
- **THEN** the folder path and breadcrumb show with "No reported subfolders" and a line saying Files shows reported folder paths, not the host filesystem

### Requirement: Moving a chat to another project
Each project chat row SHALL offer a move control that opens a sheet listing Unassigned and every other non-archived project. The list SHALL scroll so every destination can be chosen on a short screen, and the project's list SHALL refresh after a move. Sources: hmy-1um, hmy-ion.

#### Scenario: Long destination list
- **WHEN** the move sheet lists more projects than fit on a short screen
- **THEN** the list scrolls and the last project can be selected

### Requirement: New project can use an existing server folder
The New project dialog SHALL default to creating a new folder and send no path in that case. When the gateway's dashboard file listing is available, it SHALL also offer "Use an existing folder", which opens a server folder picker and binds the chosen folder as the project's primary folder. Picking a folder SHALL fill an empty name with the folder's name and keep a name already typed; clearing the choice SHALL return to the new-folder default. Sources: hmy-djg.

#### Scenario: Adopting a folder
- **WHEN** the user opens New project, taps Use an existing folder, and picks `~/Code/site` with no name typed
- **THEN** the name fills with "site" and Create makes a project bound to that folder

#### Scenario: No folder source
- **WHEN** the gateway offers no file listing
- **THEN** the dialog shows no existing-folder option and creates a new folder as before
