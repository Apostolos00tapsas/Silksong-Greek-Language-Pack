# Project status

## Completed
- [x] Repository initialized and installer foundation PR opened.
- [x] Known-good local plugin versions and font settings documented.
- [x] PowerShell dependency resolver added for pinned Thunderstore packages and declared dependencies.
- [x] Release payload validation/staging script added.
- [x] GitHub Actions validation workflow added.
- [x] Owner-provided translation ZIP inspected: JSON parses, metadata declares EL, both TTF files are valid Noto Serif fonts.

## In progress
- [ ] Commit the exact binary translation/font assets to the repository; the current GitHub connector does not expose a binary upload operation.
- [ ] Obtain the separate CustomFont `font.ttf` used by the verified local setup.
- [ ] Verify Thunderstore package metadata resolution and reconcile transitive dependency versions.
- [ ] Audit exact package licenses and redistribution terms.
- [ ] Implement Steam library detection, game version validation, backups, rollback, and ownership-aware uninstall.
- [ ] Implement BepInEx console suppression while retaining disk logging.
- [ ] Compile and test Setup.exe on a separate clean Windows/Steam installation.

## Release criteria
The installer is ready only after a clean install, first launch, Greek language persistence, font rendering, hidden console, upgrade, and uninstall/restore have all been tested.