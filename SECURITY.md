# Security — SYNTH.BACKUP

| Risiko | Maßnahme |
|---|---|
| Datenverlust beim Restore | Restore **immer** in neues, separates Verzeichnis (`.../restore/restore-<ts>/`); existiert es, Abbruch. Quelle nie überschrieben. |
| Ungewolltes Löschen am Ziel | **Kein** `rclone sync`/`--delete`. Remote nur `rclone copy` (additiv). Lokale Retention löscht ausschließlich **eigene** ältere Archive über dem Limit. |
| Beschädigtes Archiv | SHA256-Manifest je Backup; `sha256sum -c` vor Restore, bei Fehler Abbruch. |
| Unbefugte Aktion | Token (`X-Synth-Token`) + Origin-Check für alle schreibenden Endpunkte; Loopback-Bindung. |
| Beliebige Befehle | Nur feste Programme (`tar`,`sha256sum`,`rclone`) als argv; kein Shell-String aus Requests. Archivnamen streng validiert (`synth-backup-*.tar.gz`). |

## Grenzen
- Ohne Root kein Voll-Backup fremder App-Daten (Fokus Termux-eigene/zugängliche Daten).
- rclone-Remote nutzt das vom Nutzer eingerichtete Konto (OAuth via offiziellem rclone-Flow); dieses Projekt verteilt keine Zugangsdaten.
- Kein TLS (Loopback). Token im Browser-localStorage (Gerät = Vertrauensgrenze).

## Vor Release
Secret-Scan; keine echten Nutzer-/Backup-Daten in Demos/Screenshots; Hinweise auf externe Tools in THIRD_PARTY_NOTICES.
