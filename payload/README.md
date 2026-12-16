# Translation payload input

Upload the original attachment as **translation.zip** in this folder, producing:

```
payload/translation.zip
```

The archive should contain:

- translation/EL/entry.json
- translation/EL/metadata.json
- translation/EL/assets/text.ttf
- translation/EL/assets/title.ttf

The release builder extracts and validates this archive automatically. A separate font.ttf upload is not needed: the approved CustomFont font.ttf is generated from assets/text.ttf.

Do not place game executables, UnityPlayer, game data, or other game-owned files in this folder.
