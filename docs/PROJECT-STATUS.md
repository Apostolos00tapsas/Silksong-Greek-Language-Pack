# Project status

## Completed
- [x] Repository initialized and installer foundation PR opened.
- [x] Known-good local plugin versions and font settings documented.
- [x] PowerShell dependency resolver added for pinned Thunderstore packages and declared dependencies.
- [x] Release payload validation/staging script added; Greek JSON/fonts are staged under the actual `BepInEx/plugins/CarrieForle-CustomTranslation` and `BepInEx/plugins/CarrieForle-CustomFont` paths.
- [x] GitHub Actions validation workflow added; it now parses all build/deployment scripts, exercises deployment and staging on PowerShell 7 and Windows PowerShell 5.1, and compiles the Inno Setup source against smoke-test files.
- [x] Owner-provided translation ZIP materialized and revalidated: `entry.json` is valid JSON (37 top-level sections), metadata declares EL, and both bundled TTF files are valid Noto Serif fonts. SHA-256 values match the prior inspection.
- [x] Separate CustomFont `font.ttf` received and verified byte-for-byte identical to `translation/EL/assets/text.ttf`; it can be installed from the same source file.
- [x] Upstream license files checked for CustomTranslation, CustomFont, I18N, UnityHelper, DataManager, ModMenu, and WavLib; dependency/version notes recorded.

## In progress
- [ ] Commit the exact binary translation/font assets to the repository. They remain present and validated in the working container; the connected GitHub write integration still has no direct local-file upload handoff.
- [ ] Complete redistribution review for BepInExPack Silksong and verify the exact Noto Serif binary provenance. The pack README identifies BepInEx 5.4.23.4 with game-specific changes; the installer conditionally installs it only when no loader exists and preserves an existing complete loader (including the known 5.4.23.6 setup). The clean-install loader version still needs a real-game compatibility test.
- [ ] Test Thunderstore dependency resolution and ensure tested root pins (I18N 1.0.3 and UnityHelper 1.2.0) are not overwritten by older transitive dependency declarations.
- [x] Added a Thunderstore package staging script that preserves package `BepInEx` paths, places root DLLs in per-package plugin folders, rejects conflicting files, and stages the clean-install loader separately.
- [x] Added synthetic archive-layout integration tests for all six direct plugin packages and the BepInEx loader, including the hidden Doorstop version marker.
- [ ] Execute the staging script against real downloaded Thunderstore archives and confirm every dependency, including transitive packages, lands at the expected path.
- [x] Implemented transactional file deployment with per-file backups, ownership manifest, path traversal checks, rollback on failure, and ownership-aware uninstall/restore. Missing backup files now stop uninstall rather than silently discarding recovery data.
- [x] Windows CI integration test covers overwriting/restoring existing files, removing newly installed files, exact config restoration, creating configs on clean installs, and rollback after a mid-install file/directory conflict.
- [x] Installer detects the default Steam library path and searches `steamapps/libraryfolders.vdf` for secondary libraries; the selected folder must contain the game executable.
- [x] Deployment creates or updates the CustomFont config with the tested settings (`EffectedByLanguage`, scale `0.75`) and disables the BepInEx console while explicitly retaining disk logging.
- [x] Greek language is preselected through CustomTranslation/DataManager global data (`Language = EL`) for the active Steam3 save profile. Existing global data is backed up and restored on uninstall; when Steam has no active account and multiple save profiles exist, the installer refuses to guess and displays a clear fallback.
- [x] Added a deterministic release orchestrator and a manual Windows build workflow that resolves Thunderstore dependencies, stages the translation/plugins/loader, validates the payload, compiles Setup.exe, and publishes it as a workflow artifact.
- [ ] Run the manual release workflow after the exact translation/font binaries are committed; perform clean-install, upgrade, launch, Greek language persistence/font, console, rollback, and uninstall tests on a separate Windows/Steam installation.

## Release criteria
The installer is ready only after a clean install, first launch, Greek language persistence, font rendering, hidden console, upgrade, and uninstall/restore have all been tested.
