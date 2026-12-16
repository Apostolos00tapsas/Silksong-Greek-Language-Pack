# Silksong Greek Language Pack v1.0.0

## Highlights

- Greek language payload with the tested Noto Serif font assets and CustomFont configuration.
- Pinned Silksong mod dependencies staged into their expected BepInEx locations.
- Transactional installation, per-file backups, rollback, ownership manifest, and restore-aware uninstall.
- Steam library auto-detection and manual game-folder selection.
- Standalone Windows x64 desktop manager with a redesigned Pharloom-inspired interface.
- Install, uninstall, and explicit reinstall actions in the desktop manager.

## Validation

- Windows CI: dependency resolution, payload staging, installer compilation, and manager compilation passed.
- Deployment tests: install, backup, rollback, and uninstall/restore scenarios passed.
- Desktop manager: install and uninstall tested on the developer's Windows machine.

## Known validation gap

A clean install using the bundled BepInEx loader, first game launch, Greek text/font verification on a clean installation, and manager reinstall/installer upgrade still require final real-game validation. The successful build does not claim those runtime checks have passed.
