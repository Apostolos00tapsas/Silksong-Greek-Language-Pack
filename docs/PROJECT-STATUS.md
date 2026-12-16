# Project status

## Completed
- [x] Repository initialized and installer foundation PR opened.
- [x] Known-good local plugin versions and font settings documented.
- [x] PowerShell dependency resolver added for pinned Thunderstore packages and declared dependencies.
- [x] Release payload validation/staging script added.
- [x] GitHub Actions validation workflow added; Windows CI successfully parsed both PowerShell scripts and passed the current foundation checks.
- [x] Owner-provided translation ZIP inspected: JSON parses, metadata declares EL, and both bundled TTF files are valid Noto Serif fonts.
- [x] Separate CustomFont `font.ttf` received and verified byte-for-byte identical to `translation/EL/assets/text.ttf`; it can be installed from the same source file.
- [x] Upstream license files checked for CustomTranslation, CustomFont, I18N, UnityHelper, DataManager, ModMenu, and WavLib; dependency/version notes recorded.

## In progress
- [ ] Commit the exact binary translation/font assets to the repository; the GitHub connector can create base64 Git blobs, but this workflow currently has no direct local-file-to-GitHub binary transfer path.
- [ ] Verify the exact BepInExPack Silksong archive license/notice and Noto Serif font source/license package.
- [ ] Test Thunderstore dependency resolution and ensure tested root pins (I18N 1.0.3 and UnityHelper 1.2.0) are not overwritten by older transitive dependency declarations.
- [ ] Rework package staging into the correct game-root / `BepInEx/plugins` layout and verify it against the actual downloaded archives.
- [ ] Implement Steam library detection, game version validation, backups, rollback, and ownership-aware uninstall.
- [ ] Implement BepInEx console suppression while retaining disk logging.
- [ ] Compile and test Setup.exe on a separate clean Windows/Steam installation.

## Release criteria
The installer is ready only after a clean install, first launch, Greek language persistence, font rendering, hidden console, upgrade, and uninstall/restore have all been tested.
