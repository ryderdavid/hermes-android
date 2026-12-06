# Spec Delta

## MODIFIED Requirements

### Requirement: Transcript text roles
Message paragraphs (including bold and italic spans) SHALL use body-large in chats and threads at 16sp with a 22sp nominal line height and +0.25 letter spacing. Tool activity labels SHALL use body-medium. Headings, inline code, links and blockquotes SHALL keep their roles. Tool-call rows SHALL use compact density; other activity rows SHALL retain their 48dp minimum.

#### Scenario: Message paragraph size
- **WHEN** an assistant or user message paragraph renders at the default font scale
- **THEN** its text resolves to 16sp with a 22sp nominal line height (height 22/16) and +0.25 letter spacing

#### Scenario: Activity row size
- **WHEN** a tool activity row renders at the default font scale
- **THEN** its label resolves to 14sp with a 20sp line height and the row has a 40dp minimum height

#### Scenario: Thread view bubbles match
- **WHEN** a thread view shows the thread's messages
- **THEN** their paragraph text uses the same 16sp body-large role as the main chat

#### Scenario: Bold and italic follow the paragraph
- **WHEN** a message paragraph contains bold and italic words at the default font scale
- **THEN** the bold and italic words resolve to 16sp with the same 22sp line height and +0.25 letter spacing as the paragraph around them

#### Scenario: Headings and code unchanged
- **WHEN** a message contains a heading and inline code
- **THEN** the heading and the code render with the same styles as before this change
