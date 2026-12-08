# Spec Delta

## Purpose

The app's Settings page for the two Gemini routes: Antigravity on the
subscription and the metered Gemini API.

## ADDED Requirements

### Requirement: A Gemini page under the Model settings
Settings SHALL offer a "Gemini" entry in the Model section that opens a
page with an Antigravity group and a Gemini API group. Each group SHALL
carry its billing label: Subscription and Experimental for Antigravity,
Metered for the Gemini API. Labels SHALL be readable as text, not only as
color.

#### Scenario: Opening the page
- **WHEN** the owner taps Gemini in Settings
- **THEN** the page shows both groups with their labels

### Requirement: The Antigravity group shows whether the route can run
The Antigravity group SHALL show Ready, Not signed in or Not installed,
with the sign-in instruction when it is needed, and SHALL let the owner
choose the default Antigravity model and the idle timeout.

#### Scenario: agy not signed in
- **WHEN** the gateway reports that `agy` is not signed in
- **THEN** the group shows "Not signed in" and "Run `agy` once on the Mac
  to sign in"

### Requirement: The Gemini API group controls the metered route
The Gemini API group SHALL have an on/off switch that is off by default, a
field for the 1Password reference with a Test action, the default model,
the monthly budget, a meter of this month's estimated spend against the
budget with tokens used, and a Stop / Fall back choice with the fallback
model. It SHALL say that calls are paid per call from the owner's Google
developer credit and that spend is Hermes' estimate. It SHALL never show
or accept the key itself.

#### Scenario: Turning on without a key
- **WHEN** the owner turns the switch on with no reference entered
- **THEN** the switch stays off and the reference field asks for a
  1Password reference

#### Scenario: Budget meter
- **WHEN** this month's estimate is $32 of a $40 budget
- **THEN** the meter shows 80% in the warning role with "$32.00 of $40.00
  this month (estimate)" and is spoken with the same numbers

#### Scenario: Test result
- **WHEN** the owner taps Test and the gateway reports the key was refused
- **THEN** an inline error says the key from 1Password was refused

### Requirement: The Gemini API group says where the route may be used
Under the on/off switch the Gemini API group SHALL show "Use the Gemini API
for" with three switches: Chats (on by default), Delegated tasks (off by
default) and Background tasks (off by default), each with a one-line
explanation. They SHALL be disabled while the route is off.

#### Scenario: Turning on delegated tasks
- **WHEN** the owner turns on Delegated tasks
- **THEN** the gateway stores the choice and a delegated task may run on a
  Gemini API model from then on

### Requirement: Settings strings are translated
Every string on the Gemini page SHALL exist in all `app_*.arb`
catalogues.

#### Scenario: German locale
- **WHEN** the app runs in German
- **THEN** the Gemini page shows no English fallback strings
