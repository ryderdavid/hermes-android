# Spec Delta

## Purpose

Route labels and unavailable rows in the per-chat model sheet, for the
Gemini routes and any later route that reports them.

## ADDED Requirements

### Requirement: Route billing labels in the model sheet
A provider group the gateway marks as subscription, metered or
experimental SHALL show the matching label (Subscription, Metered,
Experimental) on its header, and its filter chip SHALL keep the provider's
name. Labels SHALL be text, with color as a second cue only.

#### Scenario: Both Gemini routes listed
- **WHEN** the sheet lists Antigravity and the Gemini API
- **THEN** the Antigravity header reads Subscription and Experimental and
  the Gemini API header reads Metered

### Requirement: Rows that cannot be used yet say why
A model row the gateway reports as unavailable SHALL be shown disabled
with the reason on one line, and SHALL NOT be selectable.

#### Scenario: Gemini API turned off
- **WHEN** the Gemini API route is off
- **THEN** its rows are disabled with "Turn on the Gemini API in Settings"
  and tapping them does nothing

#### Scenario: Antigravity not signed in
- **WHEN** `agy` is not signed in
- **THEN** the Antigravity rows are disabled with the sign-in instruction

### Requirement: The metered group shows its budget
A metered provider group that reports a budget SHALL show one line under
its header with this month's estimated spend and the budget, and SHALL
show "Budget reached" when the route is stopped at its limit.

#### Scenario: Budget line
- **WHEN** the Gemini API has spent an estimated $12 of $40 this month
- **THEN** its group shows "$12.00 of $40.00 this month"
