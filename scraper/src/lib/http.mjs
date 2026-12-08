/**
 * Polite fetching: one identifiable User-Agent, robots.txt respected, a delay between requests
 * to the same host, a couple of retries on network errors. Bot challenges are never worked
 * around — a challenge page or 403/429 stops that source for the day.
 */
export const USER_AGENT = 'Mozilla/5.0 (compatible; LaizamEventsBot/0.1; +https://github.com/mortukans/laizam)';
const DELAY_MS = Number(process.env.SCRAPE_DELAY_MS ?? 1500);

const lastHit = new Map();      // host -> timestamp
const robotsCache = new Map();  // origin -> { disallow: string[], allow: string[] }

export class Blocked extends Error { name = 'Blocked'; }

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/** Minimal robots.txt reader: the `User-agent: *` group (and ours, if named). */
export function parseRobots(text) {
  const groups = [];
  let cur = null;
  let lastWasAgent = false;
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.replace(/#.*/, '').trim();
    const m = line.match(/^([A-Za-z-]+)\s*:\s*(.*)$/);
    if (!m) continue;
    const key = m[1].toLowerCase();
    const val = m[2].trim();
    if (key === 'user-agent') {
      if (!lastWasAgent) { cur = { agents: [], allow: [], disallow: [] }; groups.push(cur); }
      cur.agents.push(val.toLowerCase());
      lastWasAgent = true;
      continue;
    }
    lastWasAgent = false;
    if (!cur) continue;
    if (key === 'disallow' && val) cur.disallow.push(val);
    if (key === 'allow' && val) cur.allow.push(val);
  }
  const ours = groups.find((g) => g.agents.some((a) => a.includes('laizam')));
  const star = groups.filter((g) => g.agents.includes('*'));
  const pick = ours ? [ours] : star;
  return { allow: pick.flatMap((g) => g.allow), disallow: pick.flatMap((g) => g.disallow) };
}

const toRe = (rule) => new RegExp('^' + rule.replace(/[.+?^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '.*').replace(/\\\$$/, '$'));

/** Longest matching rule wins; Allow wins ties (Google semantics). */
export function robotsAllows(rules, path) {
  let best = { len: -1, allow: true };
  for (const r of rules.disallow) if (toRe(r).test(path) && r.length > best.len) best = { len: r.length, allow: false };
  for (const r of rules.allow) if (toRe(r).test(path) && r.length >= best.len) best = { len: r.length, allow: true };
  return best.allow;
}

async function robotsFor(origin) {
  if (robotsCache.has(origin)) return robotsCache.get(origin);
  let rules = { allow: [], disallow: [] };
  try {
    const res = await fetch(origin + '/robots.txt', { headers: { 'User-Agent': USER_AGENT }, signal: AbortSignal.timeout(15000) });
    if (res.ok) rules = parseRobots(await res.text());
    else if (res.status === 401 || res.status === 403) rules = { allow: [], disallow: ['/'] };
  } catch { /* unreachable robots.txt → treat as allowed, the page fetch decides */ }
  robotsCache.set(origin, rules);
  return rules;
}

const looksLikeChallenge = (body) => /cf-chl|challenge-platform|Just a moment\.\.\.|cf_chl_opt|Attention Required! \| Cloudflare/i.test(body);

/** GET a page or JSON. Throws Blocked when robots.txt disallows it or the site refuses bots. */
export async function get(url, { json = false, headers = {} } = {}) {
  const u = new URL(url);
  const rules = await robotsFor(u.origin);
  if (!robotsAllows(rules, u.pathname + u.search)) throw new Blocked(`robots.txt disallows ${u.pathname}`);

  const wait = (lastHit.get(u.host) ?? 0) + DELAY_MS - Date.now();
  if (wait > 0) await sleep(wait);

  for (let attempt = 1; ; attempt++) {
    lastHit.set(u.host, Date.now());
    let res;
    try {
      res = await fetch(url, {
        headers: { 'User-Agent': USER_AGENT, 'Accept-Language': 'lv,en;q=0.8', Accept: json ? 'application/json' : 'text/html,*/*', ...headers },
        redirect: 'follow',
        signal: AbortSignal.timeout(30000),
      });
    } catch (e) {
      if (attempt >= 3) throw e;
      await sleep(3000 * attempt);
      continue;
    }
    if (res.status === 403 || res.status === 429 || res.status === 503) {
      const body = await res.text().catch(() => '');
      throw new Blocked(`${res.status}${looksLikeChallenge(body) ? ' (bot challenge)' : ''} for ${url}`);
    }
    if (res.status >= 500 && attempt < 3) { await sleep(3000 * attempt); continue; }
    if (!res.ok) throw new Error(`${res.status} for ${url}`);
    const body = await res.text();
    if (!json && looksLikeChallenge(body)) throw new Blocked(`bot challenge on ${url}`);
    return json ? JSON.parse(body) : body;
  }
}
