# Changelog — SYNTH.BACKUP

## [0.1.1] — 2026-12-19

### Fixed
- **Finishing the setup wizard now takes effect immediately.** The shared server core read the config only once at start, so after the wizard the app stayed in setup mode (all routes answered "Setup required") until a manual restart. Config is now re-read per request (a port change still needs a restart). New regression test `tests/setup-live.sh`, run in CI.
- README status now states what was actually tested.

## [0.1.0] — 2026-12-09 — BETA
First blueprint build on `synth-kit.js`. Concepts from the production `~/.local/share/synth-fold/direct-backup` (rclone versioning, secret excludes, verification) used as reference; a new generic, device-ready standalone.

### New
- Local tar.gz backup core + SHA256 manifest + retention.
- Safe restore into a separate directory with integrity check and preview.
- Optional additive rclone remote (`copy`, no delete).
- Dashboard (config/dry run/backup/restore/job log), CLI, installer.
- Smoke test including source-untouched and SQLite integrity proof.

### Open
Real rclone remote, low-space/cancel, reboot/autostart, screenshots, license/visibility.
