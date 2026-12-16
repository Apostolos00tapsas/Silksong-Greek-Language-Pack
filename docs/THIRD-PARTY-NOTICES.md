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
| MonoDetour 0.7.5 and MonoDetour_BepInEx_5 0.7.5 | https://github.com/MonoDetour/MonoDetour | MIT; see `licenses/MIT-MonoDetour.txt`. The upstream archive also contains this license. |
| HarmonyX 2.7.0 (BepInEx dependency) | https://github.com/BepInEx/HarmonyX | MIT; see `licenses/MIT-HarmonyX.txt`. |
| MonoMod 21.12.13.01 (BepInEx dependency) | https://github.com/MonoMod/MonoMod | MIT; see `licenses/MIT-MonoMod.txt`. |
| Mono.Cecil 0.10.4 (BepInEx dependency) | https://github.com/jbevain/cecil | MIT; see `licenses/MIT-Mono.Cecil.txt`. |
| BepInEx 5.4.23.4 | https://github.com/BepInEx/BepInEx/tree/v5.4.23.4 | MIT; see `licenses/MIT-BepInEx-5.4.23.4.txt`. |
| BepInExPack Silksong 1.0.3 / UnityDoorstop 4.4.1 | https://github.com/silksong-modding/BepInExPack-Silksong and https://github.com/NeighTools/UnityDoorstop | The pack build source downloads the official BepInEx v5.4.23.4 release; its README identifies UnityDoorstop 4.4.1. BepInEx is MIT; Doorstop is LGPL-2.1 (`licenses/LGPL-2.1.txt`). Only the Windows BepInEx assets/config are staged; the Linux/macOS launchers and pack patch are not redistributed. The pack repository has no separate LICENSE file. |
| Noto Serif Regular/Bold 2.015 | https://github.com/notofonts/latin-greek-cyrillic | SIL Open Font License 1.1; see `licenses/OFL-1.1-Noto-Serif.txt`. Font metadata identifies Regular and Bold, version 2.015; the upstream OFL identifies the Noto Project Authors and declares no Reserved Font Name. |

## Important dependency observations

- CustomFont 0.1.1 declares BepInExPack Silksong 5.4.2304 and I18N 1.0.3 as dependencies.
- ModMenu 1.0.0 declares MonoDetour BepInEx 5 0.7.5, BepInExPack Silksong 1.0.3, and UnityHelper 1.0.1.
- UnityHelper 1.2.0 declares BepInExPack Silksong 5.4.2304 and WavLib 1.1.1.
- DataManager 1.2.2 declares BepInExPack Silksong 5.4.2304 and I18N 1.0.1.
- The developer's known-working setup uses newer pinned I18N 1.0.3 and UnityHelper 1.2.0 alongside ModMenu 1.0.0 and DataManager 1.2.2. The resolver honors these tested root pins rather than silently overwriting them with older transitive dependency versions.
- ModMenu's dependency graph also requires MonoDetour BepInEx 5 0.7.5. The resolver must retain its transitive dependencies.

## Redistribution policy

- Preserve all listed license texts and source links with the installer. BepInExPack build source and its README establish the Windows BepInEx 5.4.23.4 and Doorstop 4.4.1 provenance; only the Windows loader files are staged.
- For EUPL-1.2 components, preserve the license, provide corresponding source code or a stable public source repository while distributing binaries, and clearly identify modifications if any are made.
- Record exact package versions, upstream URLs, SHA-256 hashes, and licenses in the generated third-party manifest.
- BepInExPack Silksong 1.0.3 describes the contents of its archive as a `BepInExPack` directory to be copied into the game root. The release builder stages the Windows loader files separately so an existing complete loader is never overwritten.
- The pinned BepInEx 5.4.23.4 README identifies UnityDoorstop 4.4.1, HarmonyX 2.7.0, MonoMod 21.12.13.01, and Mono.Cecil 0.10.4; their license texts are included alongside the BepInEx and Doorstop licenses.
- Never distribute the game executable, UnityPlayer, game data, or other game-owned assets.
- Do not include local backups, inspection scripts, or user-specific configuration backups in public releases.
