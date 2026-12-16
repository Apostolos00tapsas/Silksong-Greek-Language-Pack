# Third-party notices and redistribution review

The project uses upstream mod packages rather than copying an existing game installation. The current build tooling resolves pinned Thunderstore package versions and their declared dependencies at build time.

## Known upstream projects

| Component | Upstream | Known license / status |
|---|---|---|
| CustomTranslation 0.2.0 | https://github.com/CarrieForle/CustomTranslationSilksong | MIT; verify package archive notice before bundling. |
| CustomFont 0.1.1 | https://github.com/CarrieForle/CustomFontSilksong | License still to be verified for the pinned release. |
| I18N 1.0.3 | https://github.com/silksong-modding/Silksong.I18N | Upstream repository declares EUPL-1.2. |
| UnityHelper 1.2.0 | https://github.com/silksong-modding/Silksong.UnityHelper | Upstream repository declares EUPL-1.2. |
| BepInEx | https://github.com/BepInEx/BepInEx | LGPL-2.1; use the game-compatible upstream package and preserve notices. |
| DataManager / ModMenu / other transitive packages | Thunderstore package metadata links | License review pending per exact resolved version. |

## Redistribution policy

- Do not bundle any third-party DLL until the exact package version's license and required notices have been checked.
- Prefer downloading packages from their official Thunderstore package URLs at install/build time when redistribution is unclear.
- Record the exact package version, upstream URL, SHA-256, and license in the generated third-party manifest.
- Never distribute the game executable, UnityPlayer, game data, or other game-owned assets.
- Do not include local backups, inspection scripts, or user-specific configuration backups in public releases.
