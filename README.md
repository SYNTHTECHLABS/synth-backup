# SYNTH.BACKUP

**Termux Backup & Restore Center** — sichere ausgewählte Ordner lokal (optional in deinen eigenen Cloud-Speicher) und stelle sie **kontrolliert** wieder her.

> Teil von **SYNTH.UNIVERSE** · Status: **BETA** — MVP-Test (Backup→Ändern→Restore→Hashvergleich, inkl. SQLite) grün.
> Läuft eigenständig **oder** als nachinstallierbares Tool im [SYNTH.CONTROL](https://github.com/SYNTHTECHLABS/synth-control) Control Center (Port **4910**).

## Sicherheitsversprechen
- **Restore immer in ein NEUES, separates Verzeichnis** — deine Quelldateien werden nie überschrieben.
- **Keine Lösch-Synchronisation.** Remote nutzt `rclone copy` (additiv), **kein** `sync --delete`.
- Integritätsprüfung per **SHA256** vor jedem Restore.
- Loopback + Token + Origin-Check; kein beliebiger Shell-Befehl.

## Voraussetzungen
- Android + Termux, Node ≥ 18, `tar`, `gzip`, `sha256sum`.
- Optional: `rclone` für Cloud-Ziel (Google Drive & Co.) — **Schritt-für-Schritt-Anleitung:** [docs/CLOUD-BACKUP.md](docs/CLOUD-BACKUP.md). Du richtest es einmal mit deinem eigenen Konto ein; deine Zugangsdaten bleiben auf dem Gerät.
- Kein Root. Ohne Root kein vollständiges Backup fremder App-Daten — Fokus: Termux-Daten + ausdrücklich zugängliche Dateien.

## Installation

### Variante A — über das Control Center (empfohlen, für Laien)

Im [SYNTH.CONTROL](https://github.com/SYNTHTECHLABS/synth-control) Dashboard unter **Universe** → *SYNTH.BACKUP* → **Installieren** → **Starten** → **Öffnen**. Fertig. CONTROL vergibt automatisch den Port der 49xx-Serie (Standard **4910**).

### Variante B — eigenständig in Termux

```bash
# Voraussetzungen (einmalig):
pkg update && pkg install -y nodejs git tar

# Holen & installieren:
git clone https://github.com/SYNTHTECHLABS/synth-backup.git
cd synth-backup
bash install.sh
synth-backup start

# Dashboard öffnen:
#   http://127.0.0.1:4910/   → Ersteinrichtung (Token wird angezeigt),
#   dann im Dashboard Quellen/Ziel konfigurieren
```

> Solange das Repo **privat** ist, fragt `git clone` nach Login. Sobald es öffentlich ist, klappt der Clone ohne Anmeldung.

## Bedienung
Dashboard: Quellen/Ziel/Ausschlüsse/Aufbewahrung konfigurieren · **Dry-Run** · **Backup jetzt** · Backup-Liste mit **Vorschau** und **Restore** (mit Bestätigung).
CLI: `synth-backup start|stop|restart|status|doctor|logs`.

## API
```
GET  /api/v1/status | /api/v1/backups | /api/v1/preview/<archiv>
POST /api/v1/config | /api/v1/dryrun | /api/v1/backup | /api/v1/restore   (Token)
```

## Getestet
`tests/smoke.sh`: Setup→Token(401)→Dry-Run→Backup(+SHA256)→Quelle ändern→Restore(separat)→Hash==Original, Quelle unberührt, SQLite integrity_check=ok. **grün (2026-12-09)**.
Offen: echtes rclone-Remote (nur Dry-Run/dok.), großer Datenbestand, Abbruch/Low-Space auf Gerät, Autostart.

## Grenzen
Ohne Root kein Voll-Backup aller Apps. Ein laufender Cron ist kein Beweis eines gültigen Backups — Restore-Test zählt.

## Lizenz
[Apache-2.0](LICENSE) — frei nutzbar, veränderbar und weitergebbar, mit ausdrücklichem Patentschutz. Siehe auch [NOTICE](NOTICE).
