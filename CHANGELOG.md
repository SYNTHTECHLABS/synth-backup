# Changelog — SYNTH.BACKUP

## [0.1.0] — 2026-12-09 — BETA
First blueprint build on `synth-kit.js`. Concepts from the production `~/.local/share/synth-fold/direct-backup` (rclone versioning, secret excludes, verification) used as reference; a new generic, device-ready standalone.

### New
- Local tar.gz backup core + SHA256 manifest + retention.
- Safe restore into a separate directory with integrity check and preview.
- Optional additive rclone remote (`copy`, no delete).
- Dashboard (config/dry run/backup/restore/job log), CLI, installer.
- MVP smoke test including source-untouched and SQLite integrity proof.

### Open
Real rclone remote, low-space/cancel, reboot/autostart, screenshots, license/visibility.
