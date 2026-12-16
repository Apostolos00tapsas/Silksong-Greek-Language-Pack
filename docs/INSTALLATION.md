# Installation design

The release target is a single Windows installer (Setup.exe).

## Intended user flow

1. Close Hollow Knight: Silksong.
2. Run Setup.exe.
3. Detect the Steam installation automatically; offer folder selection if detection fails.
4. Validate that the selected folder contains `Hollow Knight Silksong.exe`.
5. Check the game/runtime compatibility and required free disk space.
6. Back up every file or directory that the installer will change.
7. Install the approved BepInEx/Doorstop loader files and the required localization plugins.
8. Install the Greek language data under the CustomTranslation `translation/EL` directory.
9. Install the tested font assets and CustomFont `font.ttf`.
10. Set CustomFont `FontScale = 0.75` and `ReplaceFontMode = EffectedByLanguage`.
11. Set `[Logging.Console] Enabled = false` while keeping `[Logging.Disk] Enabled = true`.
12. Preserve or restore the Greek language selection using the supported CustomTranslation mechanism.
13. Write an installation manifest so uninstall can remove only files owned by this pack.

## Safety requirements

- Never distribute the game executable, UnityPlayer, game data, or other game-owned assets.
- Never overwrite unrelated mods or user configuration without a backup.
- If an existing installation is detected, back up each changed file before replacing it.
- Uninstall must restore previous versions and leave unrelated files untouched.
- If the game version is unsupported, stop with a clear message instead of forcing installation.

## Current limitation

The repository does not yet contain the approved runtime payload or a compiled installer. The packaging process must not be considered complete until dependency versions, licenses, and a clean-machine test are verified.
