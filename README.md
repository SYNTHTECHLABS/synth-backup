<p align="left"><a href="https://synthtechlabs.github.io/"><img src="docs/logo.png" width="84" alt="SYNTH Tech Labs"></a></p>

# SYNTH.BACKUP

**Project page:** [synthtechlabs.github.io/projects/backup](https://synthtechlabs.github.io/projects/backup/) · **All SYNTH.UNIVERSE tools:** [synthtechlabs.github.io](https://synthtechlabs.github.io/) · **Help:** [support](https://synthtechlabs.github.io/support/)

**Termux Backup & Restore Center** — back up selected folders locally (optionally to your own cloud storage) and restore them in a **controlled** way.

> Part of **SYNTH.UNIVERSE** · Status: **ALPHA** — installed, started and set up through the SYNTH.CONTROL launcher on a Galaxy Fold 7 (Termux, Node 24); backup/restore logic is covered by the automated smoke test. Not yet field-tested with large real data sets. Screenshots to follow.
> Runs standalone **or** as an installable tool inside the [SYNTH.CONTROL](https://github.com/SYNTHTECHLABS/synth-control) Control Center (port **4910**).

## Security promise
- **Restore always into a NEW, separate directory** — your source files are never overwritten.
- **No delete synchronization.** Remote uses `rclone copy` (additive), **not** `sync --delete`.
- Integrity check via **SHA256** before every restore.
- Loopback + token + origin check; no arbitrary shell command.

## Requirements
- Android + Termux, Node ≥ 18, `tar`, `gzip`, `sha256sum`.
- Optional: `rclone` for a cloud target (Google Drive & co.) — **step-by-step guide:** [docs/CLOUD-BACKUP.md](docs/CLOUD-BACKUP.md). You set it up once with your own account; your credentials stay on the device.
- No root. Without root, no full backup of other apps' data — focus: Termux data + explicitly accessible files.

## Installation

### Option A — via the Control Center (recommended, for non-experts)

In the [SYNTH.CONTROL](https://github.com/SYNTHTECHLABS/synth-control) dashboard under **Universe** → *SYNTH.BACKUP* → **Install** → **Start** → **Open**. Done. CONTROL automatically assigns a port in the 49xx series (default **4910**).

### Option B — standalone in Termux

```bash
# Requirements (one-time):
pkg update && pkg install -y nodejs git tar

# Fetch & install:
git clone https://github.com/SYNTHTECHLABS/synth-backup.git
cd synth-backup
bash install.sh
synth-backup start

# Open the dashboard:
#   http://127.0.0.1:4910/   → setup (token is shown),
#   then configure sources/target in the dashboard
```

> The repo is **public**, so `git clone` works without signing in.

## Usage
Dashboard: configure sources/target/excludes/retention · **Dry run** · **Back up now** · backup list with **preview** and **restore** (with confirmation).
CLI: `synth-backup start|stop|restart|status|doctor|logs`.

## API
```
GET  /api/v1/status | /api/v1/backups | /api/v1/preview/<archive>
POST /api/v1/config | /api/v1/dryrun | /api/v1/backup | /api/v1/restore   (token)
```

## Tested
`tests/smoke.sh`: setup→token(401)→dry run→backup(+SHA256)→modify source→restore(separate)→hash==original, source untouched, SQLite integrity_check=ok. **green (2026-12-09)**.
Open: real rclone remote (dry run/documented only), large data set, abort/low-space on device, autostart.

## Limitations
Without root, no full backup of all apps. A running cron is not proof of a valid backup — a restore test is what counts.

<!-- credits -->
## Credits

SYNTH.BACKUP builds on the work of these projects. Thank you!

- [Termux](https://termux.dev/) — Termux contributors
- [Node.js](https://nodejs.org/) — OpenJS Foundation
- [rclone](https://rclone.org/) — The rclone authors

All credits: [synthtechlabs.github.io/credits/](https://synthtechlabs.github.io/credits/). Names and logos belong to their owners; this project is independent and not affiliated with them.
<!-- /credits -->

## License
[Apache-2.0](LICENSE) — free to use, modify and redistribute, with an explicit patent grant. See also [NOTICE](NOTICE).
