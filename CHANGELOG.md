# Changelog — SYNTH.BACKUP

## [0.1.0] — 2026-12-09 — BETA
Erster Blueprint-Build auf `synth-kit.js`. Konzepte aus produktivem `~/.local/share/synth-fold/direct-backup` (rclone-Versionierung, Secret-Excludes, Verifikation) als Referenz; neuer generischer, gerätetauglicher Standalone.

### Neu
- Lokaler tar.gz-Backup-Kern + SHA256-Manifest + Retention.
- Sicherer Restore in separates Verzeichnis mit Integritätsprüfung und Vorschau.
- Optionales additives rclone-Remote (`copy`, kein delete).
- Dashboard (Konfig/Dry-Run/Backup/Restore/Job-Log), CLI, Installer.
- MVP-Smoke-Test inkl. Quelle-unberührt- und SQLite-Integritätsnachweis.

### Offen
Reales rclone-Remote, Low-Space/Cancel, Reboot/Autostart, Screenshots, Lizenz/Sichtbarkeit.
