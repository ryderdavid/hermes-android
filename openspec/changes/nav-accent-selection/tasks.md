# Tasks

Repository: hermes-material, branch `feat/nav-accent-selection`. Bead: `hmy-kc7f` (close it with
"spec: nav-accent-selection").

## 1. App

- [x] 1.1 Theme: bar and rail draw no indicator; selected icon and label `primary`, label w600
- [x] 1.2 Shell: selected icon springs 0.85 to 1.0 (damping 0.6, stiffness 800) on selection change; none on first build or with reduced motion
  Verify: `test/hermes_shell_test.dart` selection tests
- [x] 1.3 Goldens regenerated for the shell
  Verify: `flutter test test/goldens`

## 2. Release

- [ ] 2.1 Full checks, release 2.1.31-you.108
