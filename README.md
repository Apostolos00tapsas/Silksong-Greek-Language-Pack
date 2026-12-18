# Silksong Greek Language Pack

Greek localization for **Hollow Knight: Silksong**, distributed with a Windows installer and desktop manager.

## Version 1.0.1

The v1.0.1 build includes the Greek language payload, pinned runtime dependencies, transactional deployment/restore logic, and the redesigned Pharloom-inspired Windows Manager.

- **Installer:** `Silksong-Greek-Setup-1.0.1.exe`
- **Desktop manager:** `Silksong-Greek-Manager.exe`
- **Platform:** Windows x64
- **Build:** Windows CI validates dependency resolution, payload staging, installer compilation, and manager compilation.

## Validation status

- [x] PR #7 clean-install build tested in-game; the previous multi-minute loading screens are no longer present.
- [x] Main menu and NPC dialogue loading verified after removing all custom Runtime Fixes workarounds.
- [x] Windows installer and manager build completed successfully in CI.
- [x] Dependency resolution and translation/font staging validated.
- [ ] Language switching, glyph rendering, manager upgrade/reinstall, and full uninstall/restore still require broader final checks.

The successful CI build is not a substitute for testing the clean-install loader and launching the game on a separate Windows/Steam installation. See [project status](docs/PROJECT-STATUS.md), [compatibility](docs/COMPATIBILITY.md), and [installation design](docs/INSTALLATION.md).

## Build

On Windows with .NET 8 SDK, PowerShell 7, and Inno Setup 6 installed:

```powershell
./scripts/Build-Release.ps1
```

The build resolves pinned Thunderstore dependencies, stages the Greek translation and fonts, validates the runtime payload, compiles the installer, and publishes the self-contained Windows x64 manager.

## Repository layout

- `payload/translation.zip` — source Greek translation archive.
- `scripts/` — dependency resolution, staging, deployment, validation, and release orchestration.
- `installer/inno-setup/` — Windows installer source.
- `manager/` — standalone Windows desktop manager.
- `docs/` — installation, compatibility, project status, and third-party notices.
- `licenses/` — required third-party license texts.

## Safety and redistribution

The project does not bundle the game executable, UnityPlayer, game data, or other game-owned assets. Existing complete BepInEx installations are preserved. Third-party versions, source links, hashes, and license notices are recorded in [the third-party notices](docs/THIRD-PARTY-NOTICES.md).
