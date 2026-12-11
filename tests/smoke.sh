#!/data/data/com.termux/files/usr/bin/bash
# SYNTH.BACKUP — Smoke/MVP test: backup → modify source → restore (separate) → hash comparison.
# Proves: restore does NOT overwrite the source; restored file == original state.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVER="$HERE/src/server.js"
TMP="$(mktemp -d "${TMPDIR:-$HOME/.cache}/bk-smoke.XXXXXX")"
export SYNTH_BACKUP_CONFIG_DIR="$TMP/config"
export SYNTH_BACKUP_DATA_DIR="$TMP/data"
PORT=$(node -e "const n=require('net');const s=n.createServer();s.listen(0,'127.0.0.1',()=>{const p=s.address().port;s.close(()=>console.log(p))})"); FAIL=0
pass(){ echo "  ✓ $*"; }; fail(){ echo "  ✗ $*"; FAIL=1; }
wait_port(){ for i in $(seq 1 30); do curl -s -m1 "http://127.0.0.1:$1/api/v1/health" >/dev/null 2>&1 && return 0; node -e "setTimeout(function(){},300)" 2>/dev/null; done; return 1; }
poll_done(){ for i in $(seq 1 60); do R=$(curl -s "http://127.0.0.1:$PORT/api/v1/status"); echo "$R" | grep -q '"running":false' && { echo "$R"; return 0; }; node -e "setTimeout(function(){},400)" 2>/dev/null; done; echo "$R"; return 1; }
jget(){ node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{try{let v=JSON.parse(s);for(const k of process.argv[1].split('.'))v=v&&v[k];console.log(v==null?'':v)}catch(e){console.log('')}})" "$1"; }

# Test source: one file + (if available) a SQLite DB
SRC="$TMP/src"; mkdir -p "$SRC"
echo "ORIGINAL-INHALT-123" > "$SRC/testfile.txt"
ORIG_SHA=$(sha256sum "$SRC/testfile.txt" | awk '{print $1}')
if command -v sqlite3 >/dev/null 2>&1; then sqlite3 "$SRC/test.db" "create table t(x); insert into t values(1),(2);" 2>/dev/null && HAVE_DB=1 || HAVE_DB=0; else HAVE_DB=0; fi

echo "== SYNTH.BACKUP Smoke =="; echo "tmp: $TMP (sqlite:$HAVE_DB)"
SYNTH_BACKUP_PORT=$PORT setsid nohup node "$SERVER" >"$TMP/s1.log" 2>&1 < /dev/null & SRV=$!
wait_port "$PORT" || { fail "Start"; cat "$TMP/s1.log"; kill $SRV 2>/dev/null; exit 1; }
# Setup
R=$(curl -s -X POST "http://127.0.0.1:$PORT/api/v1/setup" -H 'Content-Type: application/json' -d "{\"port\":$PORT,\"sources\":[\"$SRC\"],\"target\":\"$TMP/archives\",\"excludes\":[],\"retention\":5}")
TOKEN=$(echo "$R" | jget token)
[ -n "$TOKEN" ] && pass "Setup token" || fail "no token"
kill $SRV 2>/dev/null; node -e "setTimeout(function(){},500)" 2>/dev/null
SYNTH_BACKUP_PORT=$PORT setsid nohup node "$SERVER" >"$TMP/s2.log" 2>&1 < /dev/null & SRV=$!
wait_port "$PORT" || { fail "Restart"; cat "$TMP/s2.log"; kill $SRV 2>/dev/null; exit 1; }

# Dry run
curl -s -X POST "http://127.0.0.1:$PORT/api/v1/dryrun" -H "X-Synth-Token: $TOKEN" >/dev/null
D=$(poll_done); echo "$D" | grep -q '"type":"dryrun"' && pass "Dry run ran" || fail "Dry run"

# Backup
curl -s -X POST "http://127.0.0.1:$PORT/api/v1/backup" -H "X-Synth-Token: $TOKEN" >/dev/null
B=$(poll_done)
ARCH=$(echo "$B" | jget job.result.archive)
[ -n "$ARCH" ] && [ -f "$TMP/archives/$ARCH" ] && pass "Backup created: $ARCH" || fail "no archive"
[ -f "$TMP/archives/$ARCH.sha256" ] && pass "SHA256 manifest present" || fail "no SHA256"

# Without a token, backup must fail
C=$(curl -s -o /dev/null -w '%{http_code}' -X POST "http://127.0.0.1:$PORT/api/v1/backup")
[ "$C" = "401" ] && pass "Backup without token → 401" || fail "Token gate ($C)"

# MODIFY THE SOURCE (after the backup)
echo "CHANGED-AFTER-BACKUP" > "$SRC/testfile.txt"

# Restore (into a separate directory)
curl -s -X POST "http://127.0.0.1:$PORT/api/v1/restore" -H "X-Synth-Token: $TOKEN" -H 'Content-Type: application/json' -d "{\"archive\":\"$ARCH\"}" >/dev/null
RJ=$(poll_done)
DST=$(echo "$RJ" | jget job.result.restoredTo)
[ -n "$DST" ] && [ -d "$DST" ] && pass "Restore target directory: ${DST##*/}" || fail "no restore target"

# 1) Restore target is NOT the source
[ "$DST" != "$SRC" ] && pass "Restore target ≠ source" || fail "Restore would have overwritten the source!"
# 2) Restored file == ORIGINAL STATE (hash)
RFILE=$(find "$DST" -name testfile.txt 2>/dev/null | head -1)
if [ -n "$RFILE" ]; then
  RSHA=$(sha256sum "$RFILE" | awk '{print $1}')
  [ "$RSHA" = "$ORIG_SHA" ] && pass "Restored file == original state (hash)" || fail "hash differs"
else fail "restored file not found"; fi
# 3) Source still carries the NEW change (untouched by the restore)
grep -q "CHANGED-AFTER-BACKUP" "$SRC/testfile.txt" && pass "Source untouched (restore separate)" || fail "Source was modified!"
# 4) SQLite integrity, if tested
if [ "$HAVE_DB" = 1 ]; then RDB=$(find "$DST" -name test.db | head -1); [ -n "$RDB" ] && [ "$(sqlite3 "$RDB" 'PRAGMA integrity_check;' 2>/dev/null)" = "ok" ] && pass "SQLite integrity OK" || fail "SQLite integrity"; fi

kill $SRV 2>/dev/null; rm -rf "$TMP"
echo "========================"
[ "$FAIL" = 0 ] && { echo "ALL TESTS PASSED"; exit 0; } || { echo "FAILED"; exit 1; }
