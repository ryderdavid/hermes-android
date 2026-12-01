# Spec Delta

## ADDED Requirements

### Requirement: Transcript text roles
Message paragraph text in chat bubbles (user and assistant, in a chat and in a thread view) SHALL use the Material 3 body-large role at 16sp with a 22sp nominal line height and +0.25 letter spacing. Bold and italic text (markdown strong and emphasis) SHALL follow the paragraph to body-large. Tool activity row labels SHALL use the body-medium role (14sp, 18sp line height). Headings, inline code, links and blockquotes SHALL keep their current roles. Activity rows SHALL stay 48dp tall.

#### Scenario: Message paragraph size
- **WHEN** an assistant or user message paragraph renders at the default font scale
- **THEN** its text resolves to 16sp with a 22sp nominal line height (height 22/16) and +0.25 letter spacing

#### Scenario: Activity row size
- **WHEN** a tool activity row renders at the default font scale
- **THEN** its label resolves to 14sp with an 18sp line height and the row is 48dp tall

#### Scenario: Thread view bubbles match
- **WHEN** a thread view shows the thread's messages
- **THEN** their paragraph text uses the same 16sp body-large role as the main chat

#### Scenario: Bold and italic follow the paragraph
- **WHEN** a message paragraph contains bold and italic words at the default font scale
- **THEN** the bold and italic words resolve to 16sp with the same 22sp line height and +0.25 letter spacing as the paragraph around them

#### Scenario: Headings and code unchanged
- **WHEN** a message contains a heading and inline code
- **THEN** the heading and the code render with the same styles as before this change
