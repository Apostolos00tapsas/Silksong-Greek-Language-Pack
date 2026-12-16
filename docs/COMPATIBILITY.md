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

## Pinned clean-install dependency candidates

The resolver explicitly pins the following packages based on the developer's known-good install. The current Thunderstore listing confirms `silksong_modding/BepInExPack_Silksong` version `1.0.3`; its archive identifies BepInEx `5.4.23.4`, whereas the developer's working installation reports `5.4.23.6`. Therefore the installer must not overwrite an existing working loader with this older pack. The `MonoDetour/MonoDetour_BepInEx_5` package has a `0.7.5` release, which is the version recorded in the working environment; Thunderstore currently lists `0.7.1901` as newer. `SFGrenade/WavLib` 1.1.1 is present as a release, while 1.1.9 is newer. These pins preserve the known-good local dependency graph; they are not claims that the versions are current:

- `silksong_modding-BepInExPack_Silksong-1.0.3`
- `MonoDetour-MonoDetour_BepInEx_5-0.7.5`
- `MonoDetour-MonoDetour-0.7.5`
- `SFGrenade-WavLib-1.1.1`

These are resolver pins, not yet a declaration that every archive is safe to overwrite into an existing game installation. In particular, the BepInEx pack contains a loader version that must be checked against any existing installation before deployment. The final installer must preserve an existing compatible loader and only install the pack into a clean target after validation.


## Font configuration

- CustomFont expects a file named `font.ttf` beside its plugin DLL.
- The tested `FontScale` is `0.75`.
- `ReplaceFontMode` is `EffectedByLanguage`.
- CustomTranslation's Greek language folder includes `entry.json`, `metadata.json`, and `assets/text.ttf` plus `assets/title.ttf`.

## Not included in the known-good runtime

XUnity.AutoTranslator was present in the development plugins directory but was not loaded in the supplied successful log. It should not be packaged unless a later dependency audit proves it is required.

## Release gate

Before release, verify the current game build, plugin dependencies, upstream download authenticity, and redistribution terms. Test installation, launch, Greek text rendering, console suppression, upgrade, and uninstall on a separate clean Windows/Steam installation.
