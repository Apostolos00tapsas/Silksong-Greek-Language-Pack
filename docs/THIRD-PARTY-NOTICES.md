# Third-party notices and redistribution review

This project resolves pinned Thunderstore packages and their declared dependencies. License texts are retained under `licenses/`. The exact upstream license files were checked in the upstream repositories for the components listed below.

## Known upstream projects

| Component | Upstream | License / status |
|---|---|---|
| CustomTranslation 0.2.0 | https://github.com/CarrieForle/CustomTranslationSilksong | MIT; see `licenses/MIT-CarrieForle.txt`. |
| CustomFont 0.1.1 | https://github.com/CarrieForle/CustomFontSilksong | MIT; see `licenses/MIT-CarrieForle.txt`. |
| I18N 1.0.3 | https://github.com/silksong-modding/Silksong.I18N | EUPL-1.2; see `licenses/EUPL-1.2.txt`. |
| UnityHelper 1.2.0 | https://github.com/silksong-modding/Silksong.UnityHelper | EUPL-1.2; see `licenses/EUPL-1.2.txt`. |
| DataManager 1.2.2 | https://github.com/silksong-modding/Silksong.DataManager | EUPL-1.2; see `licenses/EUPL-1.2.txt`. |
| ModMenu 1.0.0 | https://git.silksong-modding.org/silksong-modding/Silksong.ModMenu | EUPL-1.2; see `licenses/EUPL-1.2.txt`. |
| WavLib 1.1.1 (transitive dependency) | https://github.com/SFGrenade/WavLib | EUPL-1.2; see `licenses/EUPL-1.2.txt`. |
| BepInEx framework | https://github.com/BepInEx/BepInEx | LGPL-2.1; see `licenses/LGPL-2.1.txt`. |
| BepInExPack Silksong 1.0.3 | https://github.com/silksong-modding/BepInExPack-Silksong | Its README identifies BepInEx 5.4.23.4 with Silksong-specific changes. The BepInEx framework is LGPL-2.1; Doorstop 4 is also LGPL-2.1. Include `licenses/LGPL-2.1.txt` and provide corresponding source links to the pack repository, BepInEx v5.4.23.4, and UnityDoorstop. The pack repository has no clearly surfaced package-level license file, so obtain/confirm the pack maintainer's redistribution terms before public release. |
| Noto Serif font files | https://github.com/notofonts/latin-greek-cyrillic | SIL Open Font License 1.1; see `licenses/OFL-1.1-Noto-Serif.txt`. The upstream OFL text identifies the Noto Project Authors. Verify the precise binary build/source and any reserved font names before release. |

## Important dependency observations

- CustomFont 0.1.1 declares BepInExPack Silksong 5.4.2304 and I18N 1.0.3 as dependencies.
- ModMenu 1.0.0 declares MonoDetour BepInEx 5 0.7.5, BepInExPack Silksong 1.0.3, and UnityHelper 1.0.1.
- UnityHelper 1.2.0 declares BepInExPack Silksong 5.4.2304 and WavLib 1.1.1.
- DataManager 1.2.2 declares BepInExPack Silksong 5.4.2304 and I18N 1.0.1.
- The developer's known-working setup uses newer pinned I18N 1.0.3 and UnityHelper 1.2.0 alongside ModMenu 1.0.0 and DataManager 1.2.2. The resolver honors these tested root pins rather than silently overwriting them with older transitive dependency versions.
- ModMenu's dependency graph also requires MonoDetour BepInEx 5 0.7.5. The resolver must retain its transitive dependencies.

## Redistribution policy

- Do not bundle any third-party DLL until the exact package version's license and required notices have been checked. The BepInExPack archive and exact Doorstop binary provenance still require verification.
- For EUPL-1.2 components, preserve the license, provide corresponding source code or a stable public source repository while distributing binaries, and clearly identify modifications if any are made.
- Record exact package versions, upstream URLs, SHA-256 hashes, and licenses in the generated third-party manifest.
- BepInExPack Silksong 1.0.3 describes the contents of its archive as a `BepInExPack` directory to be copied into the game root. The release builder stages that directory separately so an existing complete loader is never overwritten.
- Never distribute the game executable, UnityPlayer, game data, or other game-owned assets.
- Do not include local backups, inspection scripts, or user-specific configuration backups in public releases.
