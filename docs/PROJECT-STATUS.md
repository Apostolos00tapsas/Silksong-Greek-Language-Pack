# Project status

## Version 1.0.1 implementation

- [x] Greek translation and font payload integrated.
- [x] Pinned Thunderstore dependencies resolved and staged.
- [x] Transactional deployment with per-file backups, ownership manifest, path traversal checks, rollback, and ownership-aware uninstall/restore.
- [x] Steam library detection and manual game-folder selection.
- [x] Greek language preselection for the active Steam save profile, with a safe fallback when the profile cannot be identified.
- [x] Windows installer and desktop manager build completed successfully in CI.
- [x] Desktop manager redesigned with a resolution-independent Pharloom-inspired backdrop, ornate panels, refined typography, and themed action buttons.
- [x] Manager install and uninstall tested on the developer's Windows machine.
- [x] Third-party license notices included.

## Real-game validation

- [x] Clean install of the PR #7 baseline tested against the current game build.
- [x] Main menu and NPC dialogue loading tested; the previously observed multi-minute loading screens are no longer present.
- [ ] Verify language switching, Greek language persistence, and glyph rendering across a longer play session.
- [ ] Verify manager reinstall and installer upgrade paths.
- [ ] Confirm uninstall restores all pre-existing files and settings after a full game session.

## Release policy

The v1.0.1 baseline removes the custom Runtime Fixes plugin and has passed a clean-install in-game check for main-menu and NPC-dialogue loading. Do not describe the remaining language-switching, upgrade, or uninstall checks as complete until they are tested.
