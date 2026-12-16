# Project status

## Completed
- [x] Repository initialized and installer foundation PR opened.
- [x] Known-good local plugin versions and font settings documented.
- [x] PowerShell dependency resolver added for pinned Thunderstore packages and declared dependencies.
- [x] Release payload validation/staging script added.
- [x] GitHub Actions validation workflow added; Windows CI successfully parsed both PowerShell scripts and passed the current foundation checks.
- [x] Owner-provided translation ZIP materialized and revalidated: `entry.json` is valid JSON (37 top-level sections), metadata declares EL, and both bundled TTF files are valid Noto Serif fonts. SHA-256 values match the prior inspection.
- [x] Separate CustomFont `font.ttf` received and verified byte-for-byte identical to `translation/EL/assets/text.ttf`; it can be installed from the same source file.
- [x] Upstream license files checked for CustomTranslation, CustomFont, I18N, UnityHelper, DataManager, ModMenu, and WavLib; dependency/version notes recorded.

## In progress
- [ ] Commit the exact binary translation/font assets to the repository. The files are now present and validated in the working container, but the connected GitHub write action accepts text/base64 content only and there is no direct local-file handoff into that action in this workflow.
- [ ] Verify the exact BepInExPack Silksong archive license/notice and Noto Serif font source/license package. Thunderstore confirms the active package is `silksong_modding/BepInExPack_Silksong` 1.0.3; its bundled BepInEx is 5.4.23.4, older than the developer's installed 5.4.23.6, so the installer must preserve an existing loader.
- [ ] Test Thunderstore dependency resolution and ensure tested root pins (I18N 1.0.3 and UnityHelper 1.2.0) are not overwritten by older transitive dependency declarations.
- [ ] Rework package staging into the correct game-root / `BepInEx/plugins` layout and verify it against the actual downloaded archives.
- [ ] Implement Steam library detection, game version validation, backups, rollback, and ownership-aware uninstall.
- [ ] Implement BepInEx console suppression while retaining disk logging.
- [ ] Compile and test Setup.exe on a separate clean Windows/Steam installation.

## Release criteria
The installer is ready only after a clean install, first launch, Greek language persistence, font rendering, hidden console, upgrade, and uninstall/restore have all been tested.
