# Silksong Greek Language Pack

Greek localization project for **Hollow Knight: Silksong**.

## Goal

Deliver a plug-and-play Windows installer for the Greek localization that:
- Detects the Steam installation automatically, with manual folder selection as a fallback.
- Installs only the required compatible mod loader and localization dependencies.
- Installs the Greek translation and font assets.
- Restores/selects Greek automatically where supported.
- Hides the BepInEx console while retaining disk logs.
- Backs up changed files and supports safe uninstall/restore.

## Current status

Project initialization. No installer release is available yet.

The known working test configuration is:
- Windows 64-bit
- BepInEx 5.4.23.6
- CustomTranslation 0.2.0
- CustomFont 0.1.1
- I18N 1.0.3
- ModMenu 1.0.0
- DataManager 1.2.2
- UnityHelper 1.2.0
- XUnity Resource Redirector 2.1.0

Known font settings: `FontScale = 0.75`; CustomFont expects `font.ttf` beside its plugin DLL. Greek translation data belongs in CustomTranslation's `translation/EL` directory.

These dependencies, exact versions, and redistribution permissions must be verified before packaging. The AutoTranslator plugin is not part of the known working runtime configuration.

## Planned repository structure

```text
docs/
installer/
  inno-setup/
  scripts/
translation/
  EL/
    assets/
config/
tests/
```

## Distribution and safety

- Do not include game executables, game assets, or other copyrighted game files.
- Bundle third-party binaries only where their licenses permit redistribution; otherwise obtain them from official upstream sources during installation.
- Back up every file the installer changes.
- Do not overwrite unrelated user mods or configurations.
- Keep the user's existing working installation untouched during package development.
- The initial release uses a mod-based localization layer, not a modified game executable.
