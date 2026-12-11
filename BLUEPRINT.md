# BLUEPRINT — SYNTH.BACKUP

## In brief
Local backup/restore center for Termux: configured sources → verified `tar.gz` archives in the target folder; restore controlled into a separate directory. Optional additive rclone remote.

## Problem/benefit
Data on the phone gets lost (reset, defect, mishandling). SYNTH.BACKUP makes reproducible, verified backups and a **risk-free** restore (never overwriting), so that backups actually get tested.

## Architecture
```
Browser (+token) → server.js (synth-kit.js)
   Config ~/.config/synth/backup/config.json {sources,target,excludes,retention,remote}
   Backup: tar -czf <target>/synth-backup-<ts>.tar.gz <sources> + sha256 + manifest
   Restore: sha256 -c → tar -xzf -C <data>/restore/restore-<ts>/   (fresh directory)
   Remote (optional): rclone copy  (additive, no delete)
```
Zero-dep (uses the system `tar`/`sha256sum`/optional `rclone`).

## Workflow (MVP)
Choose sources → target → excludes/retention → **dry run** (counts files) → **backup** (archive+SHA+manifest, retention) → **restore** (integrity check, separate directory, preview).

## Security
See SECURITY.md. Core rules: never restore into the source; no delete sync; SHA256 before restore; token/origin; path/name validation.

## Tested
`tests/smoke.sh` covers the MVP acceptance (backup→modify→restore→hash/SQLite, source untouched, token gate). Open: real rclone remote, low-space/cancel, reboot/autostart, large data set.

## License
`pending`. Own code is dependency-free; `rclone`/`tar` are external programs (not bundled).
