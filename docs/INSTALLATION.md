# Installation design

The release target is a single Windows installer (Setup.exe).

## Intended user flow

1. Close Hollow Knight: Silksong.
2. Run Setup.exe.
3. Detect the Steam installation automatically; offer folder selection if detection fails.
4. Validate that the selected folder contains `Hollow Knight Silksong.exe`.
5. Check the game/runtime compatibility and required free disk space.
6. Back up every file or directory that the installer will change.
7. If no complete BepInEx installation exists, install the pinned Silksong BepInEx/Doorstop loader; preserve an existing complete loader without overwriting it. Stop safely if a partial or non-standard loader is detected.
8. Install the required localization plugins.
9. Install the Greek language data under the CustomTranslation `translation/EL` directory.
10. Install the tested font assets and CustomFont `font.ttf`.
11. Set CustomFont `FontScale = 0.75` and `ReplaceFontMode = EffectedByLanguage`.
12. Set `[Logging.Console] Enabled = false` while keeping `[Logging.Disk] Enabled = true`.
13. Preserve or restore the Greek language selection using the supported CustomTranslation mechanism.
14. Write an installation manifest so uninstall can remove only files owned by this pack.

## Safety requirements

- Never distribute the game executable, UnityPlayer, game data, or other game-owned assets.
- Never overwrite unrelated mods or user configuration without a backup.
- If an existing loader is complete, preserve its files and version. Back up every other changed file before replacing it.
- If a partial loader is detected, stop rather than overlaying a second loader.
- Uninstall must restore previous versions and leave unrelated files untouched.
- If the game version is unsupported, stop with a clear message instead of forcing installation.

## Current limitation

The repository does not yet contain the approved runtime payload or a compiled installer. The packaging process must not be considered complete until dependency versions, licenses, and a clean-machine test are verified.
