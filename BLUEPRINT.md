# BLUEPRINT — SYNTH.BACKUP

## Kurz
Lokales Backup-/Restore-Center für Termux: konfigurierte Quellen → verifizierte `tar.gz`-Archive im Zielordner; Restore kontrolliert in ein separates Verzeichnis. Optionales additives rclone-Remote.

## Problem/Nutzen
Daten auf dem Handy gehen verloren (Reset, Defekt, Fehlbedienung). SYNTH.BACKUP macht reproduzierbare, geprüfte Sicherungen und einen **gefahrlosen** Restore (nie Überschreiben), damit man Backups wirklich testet.

## Architektur
```
Browser (+Token) → server.js (synth-kit.js)
   Config ~/.config/synth/backup/config.json {sources,target,excludes,retention,remote}
   Backup: tar -czf <target>/synth-backup-<ts>.tar.gz <sources> + sha256 + manifest
   Restore: sha256 -c → tar -xzf -C <data>/restore/restore-<ts>/   (frisches Verzeichnis)
   Remote (optional): rclone copy  (additiv, kein delete)
```
Zero-dep (nutzt System-`tar`/`sha256sum`/optional `rclone`).

## Workflow (MVP)
Quellen wählen → Ziel → Ausschlüsse/Aufbewahrung → **Dry-Run** (zählt Dateien) → **Backup** (Archiv+SHA+Manifest, Retention) → **Restore** (Integritätscheck, separates Verzeichnis, Vorschau).

## Sicherheit
Siehe SECURITY.md. Kernregeln: Restore nie in die Quelle; keine Delete-Sync; SHA256 vor Restore; Token/Origin; Pfad-/Namensvalidierung.

## Getestet
`tests/smoke.sh` deckt die MVP-Abnahme (Backup→Ändern→Restore→Hash/SQLite, Quelle unberührt, Token-Gate). Offen: reales rclone-Remote, Low-Space/Cancel, Reboot/Autostart, großer Bestand.

## Lizenz
`pending`. Eigener Code abhängigkeitsfrei; `rclone`/`tar` sind externe Programme (nicht mitgeliefert).
