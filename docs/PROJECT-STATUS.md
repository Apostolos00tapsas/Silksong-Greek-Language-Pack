# Project status

## Version 1.0.0 implementation

- [x] Greek translation and font payload integrated.
- [x] Pinned Thunderstore dependencies resolved and staged.
- [x] Transactional deployment with per-file backups, ownership manifest, path traversal checks, rollback, and ownership-aware uninstall/restore.
- [x] Steam library detection and manual game-folder selection.
- [x] Greek language preselection for the active Steam save profile, with a safe fallback when the profile cannot be identified.
- [x] Windows installer and desktop manager build completed successfully in CI.
- [x] Desktop manager redesigned with a resolution-independent Pharloom-inspired backdrop, ornate panels, refined typography, and themed action buttons.
- [x] Manager install and uninstall tested on the developer's Windows machine.
- [x] Third-party license notices included.

## Remaining real-game validation

- [ ] Test a clean install using the bundled BepInEx 5.4.23.4 loader against the current public game build.
- [ ] Verify first launch, Greek language persistence, and font rendering on a clean Windows/Steam installation.
- [ ] Verify manager reinstall and installer upgrade paths.
- [ ] Confirm uninstall restores all pre-existing files and settings after a full game session.

## Release policy

The v1.0.0 source and Windows applications build successfully, and the manager's install/uninstall path has been exercised on the developer's machine. Do not describe clean-install compatibility or full in-game validation as complete until the remaining checks above pass.
