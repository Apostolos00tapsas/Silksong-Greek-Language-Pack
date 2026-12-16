# Silksong Greek Manager

A standalone Windows desktop application for installing, uninstalling, and reinstalling the Greek language pack for Hollow Knight: Silksong.

## Features

- Detect the default Steam library and secondary Steam libraries.
- Browse to a game folder manually and validate the game executable.
- Display installation state through the deployment ownership manifest.
- Install and uninstall using the existing transactional PowerShell deployment engine.
- Reinstall by restoring the original files and deploying a fresh payload. This is deliberately labelled as a reinstall, not an in-place repair or update.
- Show deployment output in an activity log.
- Render a resolution-independent Pharloom-inspired backdrop with custom gradients, ornamental linework, rounded panels, and individually themed action buttons.
- Ship as a self-contained, single-file Windows x64 executable. Translation, fonts, mod dependencies, and deployment engine are embedded.

## Build

On Windows with .NET 8 SDK, PowerShell 7, and Inno Setup 6 installed:

\`\`\`powershell
./scripts/Build-Release.ps1
\`\`\`

Outputs:
- \`dist/Silksong-Greek-Setup-1.0.0.exe\`
- \`dist/Silksong-Greek-Manager.exe\`

The manager embeds the staged payload and \`scripts/Deploy-Payload.ps1\`. Its operations use the same ownership manifest, backup, rollback, and restore rules as the installer.

## Safety

- The game directory must contain \`Hollow Knight Silksong.exe\`.
- Standard Steam library installs do not require administrator privileges.
- The deployment engine's existing loader checks remain authoritative.
- Uninstall restores files recorded by the manager manifest. Missing backups stop the operation.
- No game executable, UnityPlayer, or other game-owned binaries are bundled.

Version 1.0.0 includes the redesigned desktop manager. Installation and uninstall have been tested on the developer's Windows machine; reinstall and real-game launch validation remain outstanding.
