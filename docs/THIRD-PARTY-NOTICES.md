# Third-party notices and redistribution review

This project resolves pinned Thunderstore packages and their declared dependencies. The exact upstream license files were checked in the upstream repositories for the components listed below. Keep the corresponding license text with any redistributed binaries.

## Known upstream projects

| Component | Upstream | License / status |
|---|---|---|
| CustomTranslation 0.2.0 | https://github.com/CarrieForle/CustomTranslationSilksong | MIT (upstream LICENSE checked). |
| CustomFont 0.1.1 | https://github.com/CarrieForle/CustomFontSilksong | MIT (upstream LICENSE checked). |
| I18N 1.0.3 | https://github.com/silksong-modding/Silksong.I18N | EUPL-1.2 (upstream LICENSE checked). |
| UnityHelper 1.2.0 | https://github.com/silksong-modding/Silksong.UnityHelper | EUPL-1.2 (upstream LICENSE checked). |
| DataManager 1.2.2 | https://github.com/silksong-modding/Silksong.DataManager | EUPL-1.2 (upstream LICENSE checked). |
| ModMenu 1.0.0 | https://git.silksong-modding.org/silksong-modding/Silksong.ModMenu | EUPL-1.2 (upstream LICENSE checked). |
| WavLib 1.1.1 (transitive dependency) | https://github.com/SFGrenade/WavLib | EUPL-1.2 (upstream LICENSE checked). |
| BepInEx framework | https://github.com/BepInEx/BepInEx | LGPL-2.1; preserve its license and notices. |
| BepInExPack Silksong | https://github.com/silksong-modding/BepInExPack-Silksong | Exact redistribution notice for the pinned Thunderstore archive still needs verification; do not bundle until checked. |
| Noto Serif font files | https://github.com/google/fonts/tree/main/ofl/notoserif | Font family is identified as Noto Serif. Include the upstream SIL Open Font License 1.1 text with redistributed font files; confirm the exact font build/source before release. |

## Important dependency observations

- CustomFont 0.1.1 declares BepInExPack Silksong 5.4.2304 and I18N 1.0.3 as dependencies.
- ModMenu 1.0.0 declares MonoDetour BepInEx 5 0.7.5, BepInExPack Silksong 1.0.3, and UnityHelper 1.0.1.
- UnityHelper 1.2.0 declares BepInExPack Silksong 5.4.2304 and WavLib 1.1.1.
- DataManager 1.2.2 declares BepInExPack Silksong 5.4.2304 and I18N 1.0.1.
- The developer's known-working setup uses newer pinned I18N 1.0.3 and UnityHelper 1.2.0 alongside ModMenu 1.0.0 and DataManager 1.2.2. The resolver must honor these tested root pins rather than silently overwrite them with older transitive dependency versions.

## Redistribution policy

- Do not bundle any third-party DLL until the exact package version's license and required notices have been checked.
- For EUPL-1.2 components, preserve the license, provide corresponding source code or a stable public source repository while distributing binaries, and clearly identify modifications if any are made.
- Record exact package versions, upstream URLs, SHA-256 hashes, and licenses in the generated third-party manifest.
- Never distribute the game executable, UnityPlayer, game data, or other game-owned assets.
- Do not include local backups, inspection scripts, or user-specific configuration backups in public releases.
