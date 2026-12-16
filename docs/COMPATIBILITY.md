# Compatibility

## Known-good development environment

| Component | Tested value |
|---|---|
| OS | Windows 64-bit |
| Game | Hollow Knight: Silksong, Steam |
| Unity | 6000.0.61.7643309 |
| BepInEx | 5.4.23.6 |
| XUnity Resource Redirector | 2.1.0 |
| I18N | 1.0.3 |
| CustomFont | 0.1.1 |
| ModMenu | 1.0.0 |
| DataManager | 1.2.2 |
| CustomTranslation | 0.2.0 |
| UnityHelper | 1.2.0 |

The development log showed seven plugins loaded successfully and the Greek language entry restored as `EL`.

## Font configuration

- CustomFont expects a file named `font.ttf` beside its plugin DLL.
- The tested `FontScale` is `0.75`.
- `ReplaceFontMode` is `EffectedByLanguage`.
- CustomTranslation's Greek language folder includes `entry.json`, `metadata.json`, and `assets/text.ttf` plus `assets/title.ttf`.

## Not included in the known-good runtime

XUnity.AutoTranslator was present in the development plugins directory but was not loaded in the supplied successful log. It should not be packaged unless a later dependency audit proves it is required.

## Release gate

Before release, verify the current game build, plugin dependencies, upstream download authenticity, and redistribution terms. Test installation, launch, Greek text rendering, console suppression, upgrade, and uninstall on a separate clean Windows/Steam installation.
