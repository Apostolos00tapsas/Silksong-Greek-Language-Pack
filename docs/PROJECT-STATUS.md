# Project status

## Completed
- [x] Repository initialized and installer foundation PR opened.
- [x] Known-good local plugin versions and font settings documented.
- [x] PowerShell dependency resolver added for pinned Thunderstore packages and declared dependencies.
- [x] Release payload validation/staging script added; Greek JSON/fonts are staged under the actual `BepInEx/plugins/CarrieForle-CustomTranslation` and `BepInEx/plugins/CarrieForle-CustomFont` paths.
- [x] GitHub Actions validation workflow added; Windows CI successfully parsed both PowerShell scripts and passed the current foundation checks.
- [x] Owner-provided translation ZIP materialized and revalidated: `entry.json` is valid JSON (37 top-level sections), metadata declares EL, and both bundled TTF files are valid Noto Serif fonts. SHA-256 values match the prior inspection.
- [x] Separate CustomFont `font.ttf` received and verified byte-for-byte identical to `translation/EL/assets/text.ttf`; it can be installed from the same source file.
- [x] Upstream license files checked for CustomTranslation, CustomFont, I18N, UnityHelper, DataManager, ModMenu, and WavLib; dependency/version notes recorded.

## In progress
- [ ] Commit the exact binary translation/font assets to the repository. They are present and validated in the working container, but the available GitHub write integration does not accept a local file reference for binary blob creation.
- [ ] Verify the exact BepInExPack Silksong archive license/notice and Noto Serif font source/license package. Thunderstore confirms the active package is `silksong_modding/BepInExPack_Silksong` 1.0.3; its bundled BepInEx is 5.4.23.4, older than the developer's installed 5.4.23.6, so the installer must preserve an existing loader.
- [ ] Test Thunderstore dependency resolution and ensure tested root pins (I18N 1.0.3 and UnityHelper 1.2.0) are not overwritten by older transitive dependency declarations.
- [x] Added a Thunderstore package staging script that preserves each package's `BepInEx` subdirectory structure, places root DLLs in per-package plugin folders, rejects conflicting files, and deliberately skips the older loader package.
- [ ] Execute the staging script against real downloaded archives and confirm each required plugin's exact folder/DLL layout. The current CI validates PowerShell syntax; archive-layout verification remains outstanding.
- [x] Implemented transactional file deployment with per-file backups, ownership manifest, path traversal checks, rollback on failure, and ownership-aware uninstall/restore. Missing backup files now stop uninstall rather than silently discarding recovery data.
- [x] Windows CI integration test covers overwriting/restoring existing files, removing newly installed files, exact config restoration, creating configs on clean installs, and rollback after a mid-install file/directory conflict.
- [x] Installer detects the default Steam library path from the Steam registry and validates the selected folder contains the game executable.
- [ ] Add Steam secondary-library discovery through `libraryfolders.vdf` and validate supported game build.
- [x] Deployment applies the known CustomFont settings (`EffectedByLanguage`, scale `0.75`) when its config exists, and disables the BepInEx console while preserving disk logging when its config exists.
- [ ] Compile Setup.exe after payload and dependency layout are complete; run clean-install, upgrade, launch, Greek language/font, console, rollback, and uninstall tests on a separate Windows/Steam installation.

## Release criteria
The installer is ready only after a clean install, first launch, Greek language persistence, font rendering, hidden console, upgrade, and uninstall/restore have all been tested.
