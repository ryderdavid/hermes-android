## MODIFIED Requirements

### Requirement: Themed launcher icon
The launcher icon SHALL provide a monochrome layer so Android 13+ can tint it with the user's theme when themed icons are enabled. Without themed icons, the adaptive and legacy launcher icons SHALL show the block H in light blue `#B9DDFF` on a deep blue `#243A78` background. Sources for the palette: hmy-l80i.

#### Scenario: Themed icons on
- **WHEN** the user enables themed icons on a Pixel
- **THEN** the fork's icon renders tinted in the system palette like first-party apps

#### Scenario: Themed icons off
- **WHEN** themed icons are off
- **THEN** the launcher shows the light blue H on the deep blue background, and the splash and in-app branding are unchanged
