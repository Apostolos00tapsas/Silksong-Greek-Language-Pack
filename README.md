# Silksong Greek Language Pack

Greek localization for **Hollow Knight: Silksong**, packaged as a Windows installer.

## Project status

**Active development — not a public release yet.** The installer engine, rollback/uninstall flow, Steam detection, runtime dependency resolver, and actual Thunderstore package layout have been implemented and are covered by Windows CI. The exact translation/font binaries still need to be committed to `payload/translation/EL/`, followed by a clean-machine game launch test.

Do not distribute a Setup.exe from the CI smoke-compilation job: that job compiles the Inno Setup source using placeholder files only.

## Intended installer behavior

- Detect the default Steam library and secondary Steam libraries.
- Validate that the selected folder contains `Hollow Knight Silksong.exe`.
- Install the pinned Silksong BepInEx loader only when no complete loader exists. Preserve an existing complete loader (including newer installations); stop safely if a partial loader is detected.
- Resolve and stage the pinned CustomTranslation, CustomFont, I18N, ModMenu, DataManager, UnityHelper, MonoDetour, and WavLib dependencies into their correct BepInEx locations.
- Install the Greek `EL` translation and the tested Noto Serif Regular/Bold font assets.
- Apply the tested CustomFont settings: `ReplaceFontMode = EffectedByLanguage` and `FontScale = 0.75`.
- Preselect Greek by setting CustomTranslation's DataManager global data to `Language = EL` for the active Steam save profile. Existing global data is backed up and restored during uninstall.
- Disable the BepInEx console while keeping disk logging enabled.
- Maintain an ownership manifest and per-file backups; rollback on failed installation and restore only owned files on uninstall.

If Steam has no active account and multiple save profiles exist, the installer does not guess which profile to change; it displays a fallback message.

## Build and validation

On Windows, after the validated translation/font payload is present:

```powershell
./scripts/Build-Release.ps1
```

This resolves pinned Thunderstore dependencies, stages the payload, validates the runtime files, and compiles the Inno Setup installer. Pushing `payload/translation.zip` to the installer branch automatically runs the Windows build and uploads the Setup.exe artifact; the workflow can also be started manually.

CI currently validates:
- PowerShell 7 and Windows PowerShell 5.1 parsing.
- Install, backup, rollback, config creation, language preselection, and uninstall behavior.
- Actual package-layout mapping for plugin, core, patcher, and loader files.
- Translation/font staging paths and font integrity.
- Inno Setup source compilation with a smoke-test payload.
- Real Thunderstore dependency resolution and staging.

## Repository layout

- `payload/translation.zip` — simplest contributor upload; the release builder extracts and validates it automatically. The extracted layout is `payload/translation/EL/` with the Greek JSON and font assets.
- `scripts/` — dependency resolution, staging, deployment, validation, and release orchestration.
- `installer/inno-setup/` — Windows installer source.
- `docs/` — installation, compatibility, project status, and third-party notices.
- `licenses/` — required third-party license texts.

## Safety and redistribution

The project does not bundle the game executable, UnityPlayer, game data, or other game-owned assets. Existing complete BepInEx installations are preserved. Third-party versions, source links, hashes, and license notices are recorded in [the third-party notices](docs/THIRD-PARTY-NOTICES.md).

See [project status](docs/PROJECT-STATUS.md), [compatibility](docs/COMPATIBILITY.md), and [installation design](docs/INSTALLATION.md).
