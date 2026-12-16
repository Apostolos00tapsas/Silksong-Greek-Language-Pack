# Project status

## Completed
- [x] Repository initialized and installer foundation PR opened.
- [x] Known-good local plugin versions and font settings documented.
- [x] PowerShell dependency resolver added for pinned Thunderstore packages and declared dependencies.
- [x] Release payload validation/staging script added; Greek JSON/fonts are staged under the actual `BepInEx/plugins/CarrieForle-CustomTranslation` and `BepInEx/plugins/CarrieForle-CustomFont` paths.
- [x] The builder accepts the original `translation.zip` as a single file at `payload/translation.zip`, extracts it automatically, and validates the expected `translation/EL` layout.
- [x] GitHub Actions validation workflow added; it now parses all build/deployment scripts, exercises deployment and staging on PowerShell 7 and Windows PowerShell 5.1, and compiles the Inno Setup source against smoke-test files.
- [x] Owner-provided translation ZIP materialized and revalidated: `entry.json` is valid JSON (37 top-level sections), metadata declares EL, and both bundled TTF files are valid Noto Serif fonts. SHA-256 values match the prior inspection.
- [x] Separate CustomFont `font.ttf` received and verified byte-for-byte identical to `translation/EL/assets/text.ttf`; it can be installed from the same source file.
- [x] Upstream license texts and notices are included for CustomTranslation, CustomFont, I18N, UnityHelper, DataManager, ModMenu, WavLib, MonoDetour, BepInEx 5.4.23.4, Doorstop 4.4.1, HarmonyX, MonoMod, Mono.Cecil, and Noto Serif 2.015.

## In progress
- [x] Original `translation.zip` uploaded to `payload/translation.zip`; GitHub Actions validated, staged, and compiled the actual release payload.
- [x] Redistribution review completed for the staged Windows components: BepInEx 5.4.23.4 is MIT; its bundled UnityDoorstop 4.4.1 is LGPL-2.1; HarmonyX, MonoMod, and Mono.Cecil notices are included. The pack build source shows the Windows BepInEx assets are taken from the official release; Linux/macOS launchers and the pack patch are not redistributed. Noto Serif Regular/Bold metadata identifies version 2.015 under OFL 1.1.
- [ ] The clean-install BepInEx 5.4.23.4 loader still needs a real-game compatibility test. Existing complete loaders, including the known 5.4.23.6 setup, are preserved.
- [x] Real Thunderstore resolution succeeded for 10 pinned/direct/transitive packages. The resolver redirects deprecated generic BepInExPack dependency IDs to the pinned Silksong pack and honors tested root pins (I18N 1.0.3 and UnityHelper 1.2.0).
- [x] Added a Thunderstore package staging script that preserves package `BepInEx` paths, places root DLLs in per-package plugin folders, rejects conflicting files, and stages the clean-install loader separately.
- [x] Added synthetic archive-layout integration tests for all six direct plugin packages and the BepInEx loader, including the hidden Doorstop version marker.
- [x] Real archive staging succeeded for all 10 resolved packages, including root-level plugins, DataManager support files, MonoDetour core/patchers, WavLib, and the conditional Windows loader. The resulting staged layout and SHA-256 package manifest were inspected.
- [x] Implemented transactional file deployment with per-file backups, ownership manifest, path traversal checks, rollback on failure, and ownership-aware uninstall/restore. Missing backup files now stop uninstall rather than silently discarding recovery data.
- [x] Windows CI integration test covers overwriting/restoring existing files, removing newly installed files, exact config restoration, creating configs on clean installs, and rollback after a mid-install file/directory conflict.
- [x] Installer detects the default Steam library path and searches `steamapps/libraryfolders.vdf` for secondary libraries; the selected folder must contain the game executable.
- [x] Deployment creates or updates the CustomFont config with the tested settings (`EffectedByLanguage`, scale `0.75`) and disables the BepInEx console while explicitly retaining disk logging.
- [x] Greek language is preselected through CustomTranslation/DataManager global data (`Language = EL`) for the active Steam3 save profile. Existing global data is backed up and restored on uninstall; when Steam has no active account and multiple save profiles exist, the installer refuses to guess and displays a clear fallback.
- [x] Added a deterministic release orchestrator and a Windows build workflow that runs automatically when `payload/translation.zip` is pushed (or manually on demand), resolves Thunderstore dependencies, stages the translation/plugins/loader, validates the payload, compiles Setup.exe, and publishes it as a workflow artifact.
- [x] Actual Windows release workflow completed successfully: Thunderstore dependency resolution, real translation/font staging, Inno Setup compilation, and artifact upload all passed. Artifact: `Silksong-Greek-Setup-0.1.0` (3,030,018-byte ZIP containing the 3,582,148-byte Setup.exe). SHA-256 of Setup.exe: `b44bd40fdf500d9f4c96c7f3ffe5896b120946b7c7d3efd780ca8a91d69f8ccf`.
- [ ] Perform clean-install, upgrade, launch, Greek language persistence/font, console, rollback, and uninstall tests on a separate Windows/Steam installation.

## Release criteria
The installer is ready only after a clean install, first launch, Greek language persistence, font rendering, hidden console, upgrade, and uninstall/restore have all been tested.
