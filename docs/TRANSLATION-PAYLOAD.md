# Translation payload inspection

Source archive: `translation.zip` (developer upload).

## Archive contents verified

| Path | Size (bytes) | SHA-256 |
|---|---:|---|
| `translation/EL/entry.json` | 1,344,941 | `537416939db07e61c0885c67848728dd6b35c9d51770653f27570846e440557c` |
| `translation/EL/metadata.json` | 24 | `2e9ea94e073f4e53ec8cc6e844697e8c46cf7ded52112e0ca828a333800a5131` |
| `translation/EL/assets/text.ttf` | 712,444 | `19e72cd8d595fae5bd74a5206f5d938512e1183d4fed7abb1ec1be1d7efa5f88` |
| `translation/EL/assets/title.ttf` | 747,144 | `96656aa5cec8f1d6fd0e804c1fad397e1a1cfa082e6642124e0bda68cd8363ce` |

- `entry.json` parses as valid JSON with an object root and 37 top-level sections.
- `metadata.json` declares `Language: EL`.
- Both bundled font assets have the TrueType sfnt signature `00010000`.

## Separate CustomFont upload

The separately uploaded `font.ttf` is 712,444 bytes and has SHA-256 `19e72cd8d595fae5bd74a5206f5d938512e1183d4fed7abb1ec1be1d7efa5f88`. It is byte-for-byte identical to `translation/EL/assets/text.ttf` in the ZIP. It is therefore not a distinct font asset; the installer can place the same verified file at the CustomFont plugin's required `font.ttf` path.

## Current limitation

This report records the inspected source files and hashes. The binary payload has not yet been committed to the Git repository; the current GitHub connector can create text blobs but does not provide a direct local-file-to-GitHub binary upload operation in this workflow.
