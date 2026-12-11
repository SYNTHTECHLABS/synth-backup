# Security — SYNTH.BACKUP

| Risk | Mitigation |
|---|---|
| Data loss during restore | Restore **always** into a new, separate directory (`.../restore/restore-<ts>/`); if it exists, abort. Source never overwritten. |
| Unwanted deletion at the target | **No** `rclone sync`/`--delete`. Remote uses only `rclone copy` (additive). Local retention deletes exclusively **its own** older archives above the limit. |
| Corrupted archive | SHA256 manifest per backup; `sha256sum -c` before restore, abort on error. |
| Unauthorized action | Token (`X-Synth-Token`) + origin check for all writing endpoints; loopback binding. |
| Arbitrary commands | Only fixed programs (`tar`,`sha256sum`,`rclone`) as argv; no shell string from requests. Archive names strictly validated (`synth-backup-*.tar.gz`). |

## Limitations
- Without root, no full backup of other apps' data (focus on Termux-owned/accessible data).
- The rclone remote uses the account set up by the user (OAuth via the official rclone flow); this project distributes no credentials.
- No TLS (loopback). Token in the browser localStorage (device = trust boundary).

## Before release
Secret scan; no real user/backup data in demos/screenshots; references to external tools in THIRD_PARTY_NOTICES.
