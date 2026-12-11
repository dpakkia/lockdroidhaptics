# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-10

### Added

- One light haptic tap (`UISelectionFeedbackGenerator`) each time LockDroid accepts a new node of the pattern grid.
- Hook on `-[LockDroidSwipeLockView addSelectedNode:]`, installed only after checking the method's type encoding, and only in SpringBoard.
- Works whether LockDroid loads before or after this tweak; stays inactive if LockDroid or the method is missing.
- Standalone rootless package with `arm64` and `arm64e` slices.

[0.1.0]: https://github.com/dpakkia/lockdroidhaptics/releases/tag/v0.1.0
