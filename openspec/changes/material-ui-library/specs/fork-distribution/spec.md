# Spec Delta

## ADDED Requirements

### Requirement: Pinned Flutter toolchain
Release builds SHALL use Flutter 3.50.2 (revision 7ba05ddf9b7af365a5d690bd7c42718d74a17a75) from a private copy of the SDK, and the release script SHALL refuse any other version or revision.

#### Scenario: Wrong SDK
- **WHEN** the private SDK reports a different Flutter version or revision
- **THEN** the release script stops before building
