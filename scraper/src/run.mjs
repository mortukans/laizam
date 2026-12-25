/**
 * Daily run: every source in src/sources/ → normalize → merge duplicates → feed/events.json.
 *
 *   node src/run.mjs                 all sources, writes ../feed/events.json + ../feed/report.json
 *   node src/run.mjs --only opera    one source (by id), prints a sample, still writes the feed
 *
 * A failing or blocked source never fails the run: its previous events are kept for up to
 * KEEP_DAYS so one bad night doesn't empty the app.
 */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { normalize, merge, rigaParts } from './lib/normalize.mjs';
import { Blocked } from './lib/http.mjs';
import { silentReason } from './run-rules.mjs';

const ROOT = path.resolve(import.meta.dirname, '..');
const FEED_DIR = path.resolve(process.env.FEED_DIR ?? path.join(ROOT, '..', 'feed'));
const KEEP_DAYS = 3;
const only = process.argv.includes('--only') ? process.argv[process.argv.indexOf('--only') + 1] : null;

const now = new Date();
const today = rigaParts(now.toISOString()).date;

const srcDir = path.join(ROOT, 'src', 'sources');
const sources = [];
for (const f of fs.readdirSync(srcDir).filter((f) => f.endsWith('.mjs')).sort()) {
  const mod = await import(pathToFileURL(path.join(srcDir, f)).href);
  if (mod.default?.id && (only ? mod.default.id === only : !mod.default.disabled)) sources.push(mod.default);
}
if (!sources.length) { console.error(only ? `no source "${only}"` : 'no sources'); process.exit(1); }

let previous = [];
try { previous = JSON.parse(fs.readFileSync(path.join(FEED_DIR, 'events.json'), 'utf8')).events ?? []; } catch { /* first run */ }

const report = { generated_at: now.toISOString(), sources: [] };
const all = [];

for (const src of sources) {
  const started = Date.now();
  const rejects = [];
  const entry = { id: src.id, name: src.name, ok: false, raw: 0, kept: 0, rejected: 0, ms: 0 };
  try {
    const statePath = path.join(FEED_DIR, 'state', `${src.id}.json`);
    let state = {};
    try { state = JSON.parse(fs.readFileSync(statePath, 'utf8')); } catch { /* first run */ }
    const raws = await src.scrape({ state, today });
    fs.mkdirSync(path.dirname(statePath), { recursive: true });
    fs.writeFileSync(statePath, JSON.stringify(state));
    entry.raw = raws.length;
    // Keep yesterday's events and say so, instead of silently emptying that city.
    const silent = silentReason(src.id, raws, previous);
    if (silent) throw new Error(silent);
    const evs = raws.map((r) => normalize(r, src, now, rejects)).filter(Boolean);
    entry.kept = evs.length;
    entry.ok = true;
    all.push(...evs);
    if (only) console.log(JSON.stringify(evs.slice(0, 3), null, 2));
  } catch (e) {
    entry.error = (e instanceof Blocked ? 'BLOCKED: ' : '') + e.message;
    // Keep this source's last good events (still upcoming) for a few days.
    const carried = previous.filter((p) => p.source?.id === src.id
      && (Date.now() - Date.parse(p.source.verified_at)) < KEEP_DAYS * 864e5
      && (p.sessions.at(-1).until ?? p.sessions.at(-1).date) >= today);
    all.push(...carried);
    entry.carried_over = carried.length;
  }
  entry.rejected = rejects.length;
  entry.reject_samples = rejects.slice(0, 5);
  entry.ms = Date.now() - started;
  report.sources.push(entry);
  if (!entry.ok && process.env.GITHUB_ACTIONS) console.log(`::warning title=Source ${src.id}::${entry.error} (${entry.carried_over} events carried over)`);
  console.log(`${entry.ok ? 'ok ' : 'ERR'} ${src.id.padEnd(16)} raw ${String(entry.raw).padStart(4)}  kept ${String(entry.kept).padStart(4)}  ${entry.error ?? ''}`);
}

const events = merge(all).sort((a, b) => (a.sessions[0].date + (a.sessions[0].start ?? '')).localeCompare(b.sessions[0].date + (b.sessions[0].start ?? '')));
report.total = events.length;
report.by_city = events.reduce((m, e) => ((m[e.city ?? 'other'] = (m[e.city ?? 'other'] ?? 0) + 1), m), {});
report.by_category = events.reduce((m, e) => { for (const c of e.cats) m[c] = (m[c] ?? 0) + 1; return m; }, {});

fs.mkdirSync(FEED_DIR, { recursive: true });
fs.writeFileSync(path.join(FEED_DIR, 'events.json'), JSON.stringify({ version: 1, generated_at: report.generated_at, count: events.length, events }, null, 1));
fs.writeFileSync(path.join(FEED_DIR, 'report.json'), JSON.stringify(report, null, 2));
console.log(`\n${events.length} events → ${path.join(FEED_DIR, 'events.json')}`);
