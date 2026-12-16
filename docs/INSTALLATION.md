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
13. Preselect Greek by writing `Language = EL` to CustomTranslation DataManager global data for the active Steam3 save profile. Back up any existing global data and restore it on uninstall.
14. Write an installation manifest so uninstall can remove only files owned by this pack.

## Safety requirements

- Never distribute the game executable, UnityPlayer, game data, or other game-owned assets.
- Never overwrite unrelated mods or user configuration without a backup.
- If an existing loader is complete, preserve its files and version. Back up every other changed file before replacing it.
- If a partial loader is detected, stop rather than overlaying a second loader.
- If Steam has an active account but no save folder exists yet, create its Steam3 account folder and seed CustomTranslation global data. If no active Steam account can be identified and multiple profiles exist, do not guess; display a clear fallback message.
- Uninstall must restore previous versions and leave unrelated files untouched.
- If the game version is unsupported, stop with a clear message instead of forcing installation.

## Current limitation

The repository does not yet contain the approved binary runtime payload or a release installer. The packaging process must not be considered complete until real Thunderstore archives, redistribution terms, and clean-machine game launch tests are verified.
