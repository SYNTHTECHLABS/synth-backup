# Set up cloud backup (Google Drive & others)

SYNTH.BACKUP first backs up **locally** to your device — that works **without** this guide.
This part is **optional**: if you additionally want to back up to the cloud (e.g. Google Drive),
SYNTH.BACKUP uses the proven tool **`rclone`**. You set `rclone` up **once** with your
**own** account, and after that SYNTH.BACKUP does the rest.

> **Do I need my own Google API?** → **No, not necessarily.** `rclone` comes with
> built-in access. Only if you back up *a lot* and it feels too slow do you optionally
> create your own (free) Google API credentials — see [Part B](#part-b-optional-your-own-google-api-for-more-speed).

> **Your credentials stay with you.** `rclone` stores them locally in
> `~/.config/rclone/rclone.conf` on your device. SYNTH.BACKUP does not read this file and
> transmits **nothing** to us. Never share this file or upload it to a repo.

---

## Part A — Google Drive in 5 minutes (standard, recommended)

### 1. Install rclone

In Termux:

```bash
pkg install -y rclone
```

### 2. Create a remote

```bash
rclone config
```

Then, in order:

| rclone asks… | You answer |
|---|---|
| `n/s/q>` (new remote) | **`n`** |
| `name>` | e.g. **`gdrive`** (remember it — you'll need it shortly in the dashboard) |
| `Storage>` | enter **`drive`** (Google Drive) |
| `client_id>` | **leave empty** → Enter |
| `client_secret>` | **leave empty** → Enter |
| `scope>` | **`1`** (full access) |
| `root_folder_id>` | empty → Enter |
| `service_account_file>` | empty → Enter |
| `Edit advanced config?` | **`n`** |
| `Use web browser to automatically authenticate?` | **`y`** |

### 3. Sign in through the browser

rclone now opens your browser (or shows an address like
`http://127.0.0.1:53682/auth?...`).

- If **no** browser opens automatically: **copy** the displayed
  `http://127.0.0.1:53682/...` address and open it manually in your phone's browser.
- **Sign in with your Google account** → tap "**Allow**".
- "**Success!**" appears — back in Termux the remote is ready.

Then also:

| rclone asks… | You answer |
|---|---|
| `Configure this as a Shared Drive (Team Drive)?` | **`n`** (unless you use a Team Drive) |
| `Keep this "gdrive" remote?` | **`y`** |
| final choice | **`q`** (quit) |

### 4. Quick test

```bash
rclone lsd gdrive:
```
Does it list your Google Drive folders? Then the connection works. ✔️

### 5. Enter it in SYNTH.BACKUP

In the dashboard (port **4910**) → enable the cloud target and enter:

- **rclone remote:** `gdrive`  *(the name from step 2)*
- **Remote path:** e.g. `SynthBackups`  *(target folder in your Drive)*

Then run a **dry run** first (shows only what would happen), then **Back up now**.

> SYNTH.BACKUP deliberately uses `rclone copy` (**additive**) — **nothing** is deleted in the cloud.

---

## Part B (optional) — your own Google API for more speed

The built-in rclone access is throttled by Google (shared with many users). For
faster, more stable backups, create your **own, free** credentials:

1. Open the [Google Cloud Console](https://console.cloud.google.com/) → create a new project.
2. **APIs & Services → Library** → search for **Google Drive API** → **Enable**.
3. Set up the **OAuth consent screen** (user type "External"; add yourself as a test user).
4. **Credentials → Create credentials → OAuth client ID** → application type **Desktop**.
5. You receive a **client ID** and a **client secret**.
6. Run `rclone config` again, **edit** the `gdrive` remote, and enter your values for `client_id` /
   `client_secret` (instead of leaving them empty).

> The client ID/secret are **your** credentials — they stay in your local `rclone.conf`.
> Do not share them, do not commit them.

---

## Other clouds (OneDrive, Dropbox, S3, …)

`rclone` supports over 70 providers. The procedure is identical: in step 2, at `Storage>`
choose the matching provider instead of `drive` (`onedrive`, `dropbox`, `s3`, …). You then enter
the remote name in the SYNTH.BACKUP dashboard the same way.

Official overview: <https://rclone.org/docs/>

---

## Troubleshooting

- **No browser opens / "failed to open browser":** open the `http://127.0.0.1:53682/...`
  address from Termux manually in your phone's browser.
- **"token expired" later:** re-authorize with `rclone config reconnect gdrive:`.
- **Very slow / "rate limit":** see [Part B](#part-b-optional-your-own-google-api-for-more-speed).
- **Nothing is uploaded:** test with `rclone lsd gdrive:` first; is the remote name in the dashboard correct?
