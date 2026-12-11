# Cloud-Backup einrichten (Google Drive & andere)

SYNTH.BACKUP sichert zuerst **lokal** auf dein Gerät — das funktioniert **ohne** diese Anleitung.
Dieser Teil ist **optional**: Wenn du zusätzlich in die Cloud (z. B. Google Drive) sichern willst,
nutzt SYNTH.BACKUP das bewährte Tool **`rclone`**. Du richtest `rclone` **einmal** mit deinem
**eigenen** Konto ein, danach erledigt SYNTH.BACKUP den Rest.

> **Brauche ich eine eigene Google-API?** → **Nein, nicht zwingend.** `rclone` bringt einen
> eingebauten Zugang mit. Nur wenn du *sehr viel* sicherst und es dir zu langsam ist, legst du dir
> optional eine eigene (kostenlose) Google-API-Kennung an — siehe [Teil B](#teil-b-optional-eigene-google-api-für-mehr-tempo).

> **Deine Zugangsdaten bleiben bei dir.** `rclone` speichert sie lokal in
> `~/.config/rclone/rclone.conf` auf deinem Gerät. SYNTH.BACKUP liest diese Datei nicht und
> überträgt **nichts** an uns. Niemals diese Datei weitergeben oder in ein Repo hochladen.

---

## Teil A — Google Drive in 5 Minuten (Standard, empfohlen)

### 1. rclone installieren

In Termux:

```bash
pkg install -y rclone
```

### 2. Remote anlegen

```bash
rclone config
```

Dann der Reihe nach:

| rclone fragt… | Du antwortest |
|---|---|
| `n/s/q>` (neues Remote) | **`n`** |
| `name>` | z. B. **`gdrive`** (merken — das brauchst du gleich im Dashboard) |
| `Storage>` | **`drive`** eingeben (Google Drive) |
| `client_id>` | **leer lassen** → Enter |
| `client_secret>` | **leer lassen** → Enter |
| `scope>` | **`1`** (voller Zugriff) |
| `root_folder_id>` | leer → Enter |
| `service_account_file>` | leer → Enter |
| `Edit advanced config?` | **`n`** |
| `Use web browser to automatically authenticate?` | **`y`** |

### 3. Im Browser anmelden

rclone öffnet jetzt deinen Browser (oder zeigt eine Adresse wie
`http://127.0.0.1:53682/auth?...`).

- Öffnet sich **kein** Browser automatisch: die angezeigte `http://127.0.0.1:53682/...`-Adresse
  **kopieren** und von Hand im Handy-Browser öffnen.
- Mit deinem **Google-Konto anmelden** → „**Zulassen**" tippen.
- Es erscheint „**Success!**" — zurück in Termux ist das Remote fertig.

Dann noch:

| rclone fragt… | Du antwortest |
|---|---|
| `Configure this as a Shared Drive (Team Drive)?` | **`n`** (außer du nutzt ein Team-Drive) |
| `Keep this "gdrive" remote?` | **`y`** |
| letzte Auswahl | **`q`** (beenden) |

### 4. Kurz testen

```bash
rclone lsd gdrive:
```
Zeigt es deine Google-Drive-Ordner an? Dann klappt die Verbindung. ✔️

### 5. In SYNTH.BACKUP eintragen

Im Dashboard (Port **4910**) → Cloud-Ziel aktivieren und eintragen:

- **rclone-Remote:** `gdrive`  *(der Name aus Schritt 2)*
- **Remote-Pfad:** z. B. `SynthBackups`  *(Zielordner in deinem Drive)*

Dann erst **Dry-Run** (zeigt nur, was passieren würde), danach **Backup jetzt**.

> SYNTH.BACKUP nutzt bewusst `rclone copy` (**additiv**) — es wird in der Cloud **nichts gelöscht**.

---

## Teil B (optional) — eigene Google-API für mehr Tempo

Der eingebaute rclone-Zugang wird von Google gedrosselt (geteilt mit vielen Nutzern). Für
schnellere, stabilere Backups legst du dir eine **eigene, kostenlose** Kennung an:

1. [Google Cloud Console](https://console.cloud.google.com/) öffnen → neues Projekt anlegen.
2. **APIs & Dienste → Bibliothek** → **Google Drive API** suchen → **Aktivieren**.
3. **OAuth-Zustimmungsbildschirm** einrichten (Nutzertyp „Extern"; dich selbst als Test-Nutzer eintragen).
4. **Anmeldedaten → Anmeldedaten erstellen → OAuth-Client-ID** → Anwendungstyp **Desktop**.
5. Du erhältst **Client-ID** und **Client-Secret**.
6. `rclone config` erneut starten, das `gdrive`-Remote **bearbeiten** und bei `client_id` /
   `client_secret` deine Werte eintragen (statt leer zu lassen).

> Client-ID/Secret sind **deine** Zugangsdaten — sie bleiben in deiner lokalen `rclone.conf`.
> Nicht weitergeben, nicht committen.

---

## Andere Clouds (OneDrive, Dropbox, S3, …)

`rclone` unterstützt über 70 Anbieter. Der Ablauf ist identisch: in Schritt 2 bei `Storage>`
statt `drive` den passenden Anbieter wählen (`onedrive`, `dropbox`, `s3`, …). Den Remote-Namen
trägst du dann genauso im SYNTH.BACKUP-Dashboard ein.

Offizielle Übersicht: <https://rclone.org/docs/>

---

## Problemlösungen

- **Kein Browser öffnet sich / „failed to open browser":** Die `http://127.0.0.1:53682/...`-Adresse
  aus Termux manuell im Handy-Browser öffnen.
- **„token expired" später:** `rclone config reconnect gdrive:` neu autorisieren.
- **Sehr langsam / „rate limit":** siehe [Teil B](#teil-b-optional-eigene-google-api-für-mehr-tempo).
- **Nichts wird hochgeladen:** erst `rclone lsd gdrive:` testen; stimmt der Remote-Name im Dashboard?
