# Desktop manager

The Windows desktop manager is implemented and has passed CI validation. The user has also confirmed successful installation and uninstallation on their Windows machine.

- [x] Separate WinForms application project.
- [x] Steam library auto-detection and manual game-folder selection.
- [x] Installation-state detection through the deployment ownership manifest.
- [x] Install, uninstall, and explicit reinstall actions routed through the existing transactional deployment engine.
- [x] Embedded payload and deployment engine, intended for a single-file self-contained executable.
- [x] Windows CI compilation and artifact verification.
- [x] Test installation and uninstallation on a real Windows machine.
- [x] Verify clean install and uninstall/restore.
- [ ] Verify reinstall and real-game launch.

- [x] Add an embedded Silksong-inspired wallpaper and matching crimson/slate/gold button styling.
