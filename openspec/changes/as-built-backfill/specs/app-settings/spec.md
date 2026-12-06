## ADDED Requirements

### Requirement: Profile default model picker
Settings SHALL offer a Profile default model section with a Provider choice and a Model choice, and an Apply action that sets the profile's default model. Switching provider SHALL reset the model choice. The Model list SHALL scroll so any model can be chosen, and each entry SHALL stay on one line with an ellipsis. Sources: hmy-fgc.

#### Scenario: Long model list
- **WHEN** the provider offers 40 models and the user opens the Model choice
- **THEN** the list scrolls to the last model, it can be selected, and long names end in an ellipsis on one line
