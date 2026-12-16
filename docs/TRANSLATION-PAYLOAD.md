# Greek translation payload

Source archive inspected: `translation.zip` supplied by the project owner.

## Archive contents

| File | Size (bytes) | SHA-256 |
|---|---:|---|
| `translation/EL/entry.json` | 1,344,941 | `537416939db07e61c0885c67848728dd6b35c9d51770653f27570846e440557c` |
| `translation/EL/metadata.json` | 24 | `2e9ea94e073f4e53ec8cc6e844697e8c46cf7ded52112e0ca828a333800a5131` |
| `translation/EL/assets/text.ttf` | 712,444 | `19e72cd8d595fae5bd74a5206f5d938512e1183d4fed7abb1ec1be1d7efa5f88` |
| `translation/EL/assets/title.ttf` | 747,144 | `96656aa5cec8f1d6fd0e804c1fad397e1a1cfa082e6642124e0bda68cd8363ce` |

## Validation

- ZIP archive opens successfully and contains exactly the four expected files.
- `entry.json` parses as UTF-8 JSON and contains 37 top-level sections and 7,079 string values.
- `metadata.json` declares `Language` as `EL`.
- Both font files are valid TrueType fonts. Their internal family is Noto Serif; `text.ttf` is Regular and `title.ttf` is Bold.
- Empty strings and Latin-script strings are present. They have not been rewritten: empty values may be intentional and Latin-script content includes proper names, titles, and other source text that requires contextual review.

## Remaining input gap

The archive does not contain the separate `font.ttf` file used by CustomFont in the verified local setup. The two files under `assets` are the CustomTranslation text/title font assets and are not assumed to be interchangeable with that CustomFont plugin file.

## Release status

The archive has been validated, but its binary files have not yet been committed to the GitHub repository. The current GitHub connector can create UTF-8 text files and Git blobs, but does not provide a binary-file upload operation for this ZIP/font payload. Do not mark the release payload as integrated until the exact binaries are present in the repository and verified by SHA-256.
