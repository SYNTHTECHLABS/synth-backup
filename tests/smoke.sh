#!/data/data/com.termux/files/usr/bin/bash
# SYNTH.BACKUP — Smoke/MVP-Test: Backup → Quelle ändern → Restore (separat) → Hash-Vergleich.
# Beweist: Restore überschreibt die Quelle NICHT; wiederhergestellte Datei == Originalstand.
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

# Testquelle: eine Datei + (falls vorhanden) eine SQLite-DB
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
[ -n "$TOKEN" ] && pass "Setup-Token" || fail "kein Token"
kill $SRV 2>/dev/null; node -e "setTimeout(function(){},500)" 2>/dev/null
SYNTH_BACKUP_PORT=$PORT setsid nohup node "$SERVER" >"$TMP/s2.log" 2>&1 < /dev/null & SRV=$!
wait_port "$PORT" || { fail "Neustart"; cat "$TMP/s2.log"; kill $SRV 2>/dev/null; exit 1; }

# Dry-Run
curl -s -X POST "http://127.0.0.1:$PORT/api/v1/dryrun" -H "X-Synth-Token: $TOKEN" >/dev/null
D=$(poll_done); echo "$D" | grep -q '"type":"dryrun"' && pass "Dry-Run lief" || fail "Dry-Run"

# Backup
curl -s -X POST "http://127.0.0.1:$PORT/api/v1/backup" -H "X-Synth-Token: $TOKEN" >/dev/null
B=$(poll_done)
ARCH=$(echo "$B" | jget job.result.archive)
[ -n "$ARCH" ] && [ -f "$TMP/archives/$ARCH" ] && pass "Backup erstellt: $ARCH" || fail "kein Archiv"
[ -f "$TMP/archives/$ARCH.sha256" ] && pass "SHA256-Manifest vorhanden" || fail "keine SHA256"

# Ohne Token muss Backup scheitern
C=$(curl -s -o /dev/null -w '%{http_code}' -X POST "http://127.0.0.1:$PORT/api/v1/backup")
[ "$C" = "401" ] && pass "Backup ohne Token → 401" || fail "Token-Gate ($C)"

# QUELLE ÄNDERN (nach dem Backup)
echo "GEAENDERT-NACH-BACKUP" > "$SRC/testfile.txt"

# Restore (in separates Verzeichnis)
curl -s -X POST "http://127.0.0.1:$PORT/api/v1/restore" -H "X-Synth-Token: $TOKEN" -H 'Content-Type: application/json' -d "{\"archive\":\"$ARCH\"}" >/dev/null
RJ=$(poll_done)
DST=$(echo "$RJ" | jget job.result.restoredTo)
[ -n "$DST" ] && [ -d "$DST" ] && pass "Restore-Zielverzeichnis: ${DST##*/}" || fail "kein Restore-Ziel"

# 1) Restore-Ziel ist NICHT die Quelle
[ "$DST" != "$SRC" ] && pass "Restore-Ziel ≠ Quelle" || fail "Restore hätte Quelle überschrieben!"
# 2) Wiederhergestellte Datei == ORIGINALSTAND (Hash)
RFILE=$(find "$DST" -name testfile.txt 2>/dev/null | head -1)
if [ -n "$RFILE" ]; then
  RSHA=$(sha256sum "$RFILE" | awk '{print $1}')
  [ "$RSHA" = "$ORIG_SHA" ] && pass "Restaurierte Datei == Originalstand (Hash)" || fail "Hash weicht ab"
else fail "restaurierte Datei nicht gefunden"; fi
# 3) Quelle trägt noch die NEUE Änderung (unberührt vom Restore)
grep -q "GEAENDERT-NACH-BACKUP" "$SRC/testfile.txt" && pass "Quelle unberührt (Restore separat)" || fail "Quelle wurde verändert!"
# 4) SQLite-Integrität, falls getestet
if [ "$HAVE_DB" = 1 ]; then RDB=$(find "$DST" -name test.db | head -1); [ -n "$RDB" ] && [ "$(sqlite3 "$RDB" 'PRAGMA integrity_check;' 2>/dev/null)" = "ok" ] && pass "SQLite-Integrität OK" || fail "SQLite-Integrität"; fi

kill $SRV 2>/dev/null; rm -rf "$TMP"
echo "========================"
[ "$FAIL" = 0 ] && { echo "ALLE TESTS BESTANDEN"; exit 0; } || { echo "FEHLGESCHLAGEN"; exit 1; }
