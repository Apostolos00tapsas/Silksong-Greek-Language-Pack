# Project status

## Completed
- [x] Repository initialized and installer foundation PR opened.
- [x] Known-good local plugin versions and font settings documented.
- [x] PowerShell dependency resolver added for pinned Thunderstore packages and their declared dependencies.
- [x] Release payload validation/staging script added.
- [x] Windows CI validation workflow added.

## In progress
- [ ] Import the actual Greek translation JSON and font assets from the developer's working installation.
- [ ] Verify Thunderstore package metadata resolution against the live API and reconcile version conflicts.
- [ ] Audit each resolved package's license and redistribution terms.
- [ ] Implement Steam library detection, game version validation, backups, rollback, and ownership-aware uninstall.
- [ ] Implement BepInEx console suppression while retaining disk logging.
- [ ] Compile and test Setup.exe on a separate clean Windows/Steam installation.

## Release criteria
The installer is ready only after a clean install, first launch, Greek language persistence, font rendering, hidden console, upgrade, and uninstall/restore have all been tested.
