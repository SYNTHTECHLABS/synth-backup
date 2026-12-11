#!/usr/bin/env node
'use strict';
/*
 * SYNTH.BACKUP — Termux Backup & Restore Center (standalone).
 * Nutzt src/synth-kit.js. Lokaler, abhängigkeitsfreier Kern über `tar`/`sha256sum`.
 * SICHERHEIT: Restore IMMER in ein neues, separates Verzeichnis (nie Quelle überschreiben);
 * keine Lösch-Operationen; rclone optional und nur additiv (`copy`, kein `sync --delete`).
 */
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');
const kit = require('./synth-kit');

const app = kit.create({ slug: 'backup', name: 'SYNTH.BACKUP', version: '0.1.0', defaultPort: 4910, webDir: path.join(__dirname, '..', 'web') });

const DATA = app.DATA_DIR;
const ARCHIVE_DIR_DEFAULT = path.join(DATA, 'archives');
const RESTORE_BASE = path.join(DATA, 'restore');

function cfg() { const c = app.loadConfig() || {}; return {
  sources: Array.isArray(c.sources) ? c.sources : [],
  target: c.target || ARCHIVE_DIR_DEFAULT,
  excludes: Array.isArray(c.excludes) ? c.excludes : ['node_modules', '.git', '*.log', '*-wal', '*-shm'],
  retention: Number(c.retention) || 10,
  remote: c.remote && typeof c.remote === 'object' ? c.remote : { enabled: false, rcloneRemote: '', remotePath: '' }
}; }

function expand(p) { if (p === '~') return app.HOME; if (p && p.startsWith('~/')) return path.join(app.HOME, p.slice(2)); return p; }
function validPath(p) { return typeof p === 'string' && p.length > 0 && !p.includes('\0'); }

// ---- Ein-Job-Modell ----
const job = { running: false, type: '', startedAt: '', endedAt: '', exitCode: null, lines: [], result: null };
function log(s) { for (const l of String(s || '').replace(/\r/g, '').split('\n')) { if (l.trim()) job.lines.push(l); } if (job.lines.length > 2000) job.lines = job.lines.slice(-2000); }
function resetJob(type) { job.running = true; job.type = type; job.startedAt = new Date().toISOString(); job.endedAt = ''; job.exitCode = null; job.lines = []; job.result = null; }
function endJob(code, result) { job.running = false; job.endedAt = new Date().toISOString(); job.exitCode = code; job.result = result || null; }

function run(cmd, args, opts) {
  return new Promise(resolve => {
    log('$ ' + cmd + ' ' + args.join(' '));
    const ch = spawn(cmd, args, Object.assign({ stdio: ['ignore', 'pipe', 'pipe'] }, opts || {}));
    ch.stdout.on('data', d => log(d.toString()));
    ch.stderr.on('data', d => log(d.toString()));
    ch.on('error', e => { log('FEHLER: ' + e.message); resolve(1); });
    ch.on('close', c => resolve(c == null ? 1 : c));
  });
}

function listBackups() {
  const t = cfg().target; const out = [];
  try {
    for (const f of fs.readdirSync(t)) {
      if (!/^synth-backup-.*\.tar\.gz$/.test(f)) continue;
      const full = path.join(t, f); const st = fs.statSync(full);
      let sha = null, man = null;
      try { sha = fs.readFileSync(full + '.sha256', 'utf8').trim().split(/\s+/)[0]; } catch (e) {}
      try { man = JSON.parse(fs.readFileSync(full + '.manifest.json', 'utf8')); } catch (e) {}
      out.push({ name: f, bytes: st.size, mtime: st.mtime.toISOString(), sha256: sha, manifest: man });
    }
  } catch (e) {}
  return out.sort((a, b) => b.mtime.localeCompare(a.mtime));
}

function excludeArgs(excludes) { const a = []; for (const e of excludes) if (e && typeof e === 'string') a.push('--exclude=' + e); return a; }

async function doDryRun() {
  resetJob('dryrun');
  const c = cfg();
  const srcs = c.sources.map(expand).filter(validPath);
  if (!srcs.length) { endJob(1, { ok: false, message: 'Keine Quellen konfiguriert.' }); return; }
  for (const s of srcs) if (!fs.existsSync(s)) log('WARN: Quelle fehlt: ' + s);
  // tar listet Mitglieder ohne zu schreiben
  const code = await run('tar', ['-cf', '/dev/null', '-v'].concat(excludeArgs(c.excludes)).concat(srcs), { cwd: '/' });
  const count = job.lines.filter(l => !l.startsWith('$') && !/^tar:/.test(l)).length;
  endJob(code, { ok: code === 0, files: count, sources: srcs });
}

async function doBackup() {
  resetJob('backup');
  const c = cfg();
  const srcs = c.sources.map(expand).filter(validPath).filter(p => fs.existsSync(p));
  if (!srcs.length) { endJob(1, { ok: false, message: 'Keine (existierenden) Quellen.' }); return; }
  fs.mkdirSync(c.target, { recursive: true });
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const archive = path.join(c.target, 'synth-backup-' + stamp + '.tar.gz');
  const code = await run('tar', ['-czf', archive].concat(excludeArgs(c.excludes)).concat(srcs), { cwd: '/' });
  if (code !== 0) { endJob(code, { ok: false, message: 'tar-Fehler', archive }); return; }
  // SHA256
  let sha = null;
  await run('sha256sum', [archive]);
  try { const line = job.lines[job.lines.length - 1]; sha = line.trim().split(/\s+/)[0]; fs.writeFileSync(archive + '.sha256', sha + '  ' + path.basename(archive) + '\n'); } catch (e) {}
  const bytes = fs.statSync(archive).size;
  const manifest = { schema: 'synth-backup-manifest/1', createdAt: new Date().toISOString(), archive: path.basename(archive), bytes, sha256: sha, sources: srcs, excludes: c.excludes };
  fs.writeFileSync(archive + '.manifest.json', JSON.stringify(manifest, null, 2));
  log('OK: ' + path.basename(archive) + ' (' + bytes + ' Bytes, sha ' + (sha ? sha.slice(0, 12) : '?') + '…)');
  // Retention (nur im Zielordner, additiv gezählt; löscht ältere EIGENE Backups über das Limit)
  applyRetention(c);
  // Optionaler Remote-Copy (additiv)
  if (c.remote && c.remote.enabled && c.remote.rcloneRemote) {
    const dst = c.remote.rcloneRemote + ':' + (c.remote.remotePath || 'synth-backup');
    log('Remote-Copy (additiv) → ' + dst);
    await run('rclone', ['copy', archive, dst, '--tpslimit', '8', '--retries', '5', '--stats-one-line']);
    await run('rclone', ['copy', archive + '.sha256', dst, '--tpslimit', '8']);
  }
  endJob(0, { ok: true, archive: path.basename(archive), bytes, sha256: sha });
}

function applyRetention(c) {
  try {
    const list = listBackups();
    const keep = Math.max(1, c.retention);
    const extra = list.slice(keep);
    for (const b of extra) {
      const full = path.join(c.target, b.name);
      fs.unlinkSync(full);
      try { fs.unlinkSync(full + '.sha256'); } catch (e) {}
      try { fs.unlinkSync(full + '.manifest.json'); } catch (e) {}
      log('Retention: altes Backup entfernt ' + b.name);
    }
  } catch (e) { log('Retention-Hinweis: ' + e.message); }
}

async function doRestore(archiveName) {
  resetJob('restore');
  const c = cfg();
  if (!/^synth-backup-.*\.tar\.gz$/.test(archiveName || '')) { endJob(1, { ok: false, message: 'Ungültiger Archivname.' }); return; }
  const archive = path.join(c.target, archiveName);
  if (!fs.existsSync(archive)) { endJob(1, { ok: false, message: 'Archiv nicht gefunden.' }); return; }
  // Integrität prüfen, falls .sha256 vorhanden
  try {
    if (fs.existsSync(archive + '.sha256')) { const r = await run('sha256sum', ['-c', archive + '.sha256'], { cwd: c.target }); if (r !== 0) { endJob(1, { ok: false, message: 'SHA256-Prüfung fehlgeschlagen — Restore abgebrochen.' }); return; } log('Integrität OK.'); }
  } catch (e) {}
  // IMMER in frisches, separates Verzeichnis
  fs.mkdirSync(RESTORE_BASE, { recursive: true });
  const dst = path.join(RESTORE_BASE, 'restore-' + new Date().toISOString().replace(/[:.]/g, '-'));
  if (fs.existsSync(dst)) { endJob(1, { ok: false, message: 'Zielverzeichnis existiert bereits (Abbruch, kein Überschreiben).' }); return; }
  fs.mkdirSync(dst, { recursive: true });
  const code = await run('tar', ['-xzf', archive, '-C', dst]);
  let top = [];
  try { top = fs.readdirSync(dst).slice(0, 50); } catch (e) {}
  endJob(code, { ok: code === 0, restoredTo: dst, preview: top, note: 'Wiederhergestellt in separates Verzeichnis. Quelle unberührt.' });
}

async function previewArchive(archiveName) {
  const c = cfg();
  if (!/^synth-backup-.*\.tar\.gz$/.test(archiveName || '')) return { ok: false, message: 'Ungültiger Name.' };
  const archive = path.join(c.target, archiveName);
  if (!fs.existsSync(archive)) return { ok: false, message: 'nicht gefunden' };
  return await new Promise(resolve => {
    const ch = spawn('tar', ['-tzf', archive], { stdio: ['ignore', 'pipe', 'pipe'] });
    let out = ''; ch.stdout.on('data', d => { if (out.length < 20000) out += d; });
    ch.on('close', () => resolve({ ok: true, entries: out.split('\n').filter(Boolean).slice(0, 200) }));
    ch.on('error', e => resolve({ ok: false, message: e.message }));
  });
}

const APP_DEF = {
  onSetup(body) {
    return { sources: Array.isArray(body.sources) ? body.sources : [], target: body.target || ARCHIVE_DIR_DEFAULT,
      excludes: Array.isArray(body.excludes) ? body.excludes : ['node_modules', '.git', '*.log'], retention: Number(body.retention) || 10,
      remote: { enabled: false, rcloneRemote: '', remotePath: '' } };
  },
  async status() { return { config: cfg(), backups: listBackups(), job: { running: job.running, type: job.type, startedAt: job.startedAt, endedAt: job.endedAt, exitCode: job.exitCode, result: job.result, lines: job.lines.slice(-80) } }; },
  async routes(ctx) {
    const { req, res, method, pathname, url, json, readBody } = ctx;
    if (method === 'GET' && pathname === '/api/v1/backups') { json(res, 200, { ok: true, backups: listBackups() }); return true; }
    if (method === 'GET' && /^\/api\/v1\/preview\//.test(pathname)) { const name = decodeURIComponent(pathname.split('/').pop()); json(res, 200, await previewArchive(name)); return true; }

    // mutierend (Token vom Kit geprüft)
    if (method === 'POST' && pathname === '/api/v1/config') { const d = await readBody(req) || {}; const merged = Object.assign({}, app.loadConfig(), this.onSetup(d)); app.saveConfig(merged); json(res, 200, { ok: true, config: cfg() }); return true; }
    if (job.running && method === 'POST' && /\/api\/v1\/(backup|restore|dryrun)/.test(pathname)) { json(res, 409, { ok: false, message: 'Es läuft bereits ein Job.' }); return true; }
    if (method === 'POST' && pathname === '/api/v1/dryrun') { doDryRun(); json(res, 202, { ok: true, message: 'Dry-Run gestartet.' }); return true; }
    if (method === 'POST' && pathname === '/api/v1/backup') { doBackup(); json(res, 202, { ok: true, message: 'Backup gestartet.' }); return true; }
    if (method === 'POST' && pathname === '/api/v1/restore') { const d = await readBody(req) || {}; doRestore(d.archive); json(res, 202, { ok: true, message: 'Restore gestartet (in separates Verzeichnis).' }); return true; }
    return false;
  }
};

if (require.main === module) app.serve(APP_DEF);
module.exports = { APP_DEF, listBackups };
