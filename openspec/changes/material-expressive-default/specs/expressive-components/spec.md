# Spec Delta

## MODIFIED Requirements

### Requirement: Spring motion
Every element that enters, leaves or changes shape SHALL animate with the Expressive spring tokens
(`HermesSprings`) rather than fixed-duration easing. This covers primary controls (Send/Stop,
connected-button selection, theme changes), floating buttons, pills, trays, cards that open or fold,
and indicators. Position, size, scale and shape use spatial springs. Opacity and colour use effects
springs. An interrupted animation continues from its current value and velocity.

#### Scenario: Send becomes Stop
- **WHEN** a turn starts
- **THEN** the send button's corners spring from fully round to 14dp as its icon changes to Stop

#### Scenario: The end button appears and hides
- **WHEN** the owner scrolls up far enough for "Latest" or "New activity" to show, then back to the end
- **THEN** the button scales from 0.2 to full size about its centre on the fast spatial spring and fades in on the fast effects spring, mirroring Compose's `Modifier.animateFloatingActionButton`
- **AND** on the way out it scales back and fades on the same springs, takes no taps or semantics while hiding, and lays out nothing once fully faded
- **AND** if the owner reverses direction mid-animation, both springs turn around from their current value and velocity
- **AND** under reduced motion it appears and disappears at once
