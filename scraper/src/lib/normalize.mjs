/**
 * Raw source records → the LAIŽAM! feed model (mirrors app/Laizam/Core/Models.swift).
 * Rules from design/docs/HANDOFF.md §3: unknown price is never 0 €, unknown time is never
 * "all day", no coordinates means no guessed pin, cancelled events stay in the feed with status.
 */
import { createHash } from 'node:crypto';
import * as cheerio from 'cheerio';

export const CITIES = {
  riga: ['rīga', 'riga', 'рига'],
  liepaja: ['liepāja', 'liepaja'],
  daugavpils: ['daugavpils'],
  jelgava: ['jelgava'],
  jurmala: ['jūrmala', 'jurmala'],
  ventspils: ['ventspils'],
  valmiera: ['valmiera'],
  cesis: ['cēsis', 'cesis'],
  sigulda: ['sigulda'],
  kuldiga: ['kuldīga', 'kuldiga'],
  rezekne: ['rēzekne', 'rezekne'],
};

/**
 * keyword (lowercase, diacritics folded) → app category id. Keywords match at the START of a word
 * ("taka" must not hit "jautāka"); a trailing space means the whole word. Words written here with
 * diacritics are compared with them: "vīna" (wine) is not "viņa" (she).
 */
const CATEGORY_WORDS = [
  ['comedy', ['stand up', 'standup', 'stendap', 'komedij', 'tragikomedij', 'humor', 'comedy', 'stavizrad']],
  ['cinema', ['kino', 'film', 'cinema', 'screening']],
  ['theatre', ['teatr', 'izrade', 'theatre', 'theater', 'opera ', 'operas ', 'balet', 'ballet', 'muzikl', 'musical ', 'drama', 'luga ', 'lugas ', 'lugu ']],
  ['music', ['koncert', 'concert', 'muzik', 'music ', 'musicevent', 'dzez', 'jazz', 'rock ', 'roks ', 'roka ', 'rokgrup', 'simfon', 'orkestr', 'dj ', 'koris ', 'kora ', 'koru ', 'gospel', 'karaoke']],
  ['festival', ['festival', 'svetki ', 'fest ']],
  ['art', ['izstade', 'personalizstade', 'exhibition', 'maksla ', 'makslas ', 'galerij', 'gallery', 'muzej', 'museum']],
  ['family', ['berniem', 'berni ', 'bernu ', 'gimen', 'family', 'kids', 'children', 'lellu ', 'puppet', 'cirk']],
  ['market', ['tirgus ', 'tirgi', 'tirdzin', 'gadatirg', 'market ', 'fair ']],
  ['sport', ['sport', 'basketbol', 'hokej', 'futbol', 'volejbol', 'badminton', 'galda tenis', 'spartakiad', 'cempionat', 'skrien', 'skrejien', 'marathon', 'maraton']],
  ['nature', ['pargajien', 'daba ', 'dabas ', 'hike', 'nature', 'ekskursij', 'taka ', 'takas ', 'takam ']],
  ['food', ['degustac', 'vīns ', 'vīna ', 'vīnu ', 'wine', 'food ', 'edien', 'brokast', 'vakarinas ', 'branc', 'brunch', 'gastronom']],
  ['workshop', ['meistarklas', 'darbnic', 'workshop', 'masterclass', 'lekcij', 'lecture', 'kurss ', 'kursi ', 'seminar', 'vebinar', 'nodarbib']],
  ['party', ['ballit', 'balle ', 'party', 'disko', 'disco', 'club night', 'naktsklub', 'gada sagaidisana', 'jaungada svinibas']],
  ['biz', ['konference ', 'conference', 'networking', 'tikloson', 'bizness', 'business', 'forums ', 'forum ']],
];

export const fold = (s = '') => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();

/** "Rīgas iela 11, Jelgava" is in Jelgava: town names inside a street name do not count. */
const STREET = /[\p{L}]+\s+(?:iel|gatv|sosej|prospekt|bulvar|laukum)\p{L}*/gu;

export function cityId(...texts) {
  const hay = fold(texts.filter(Boolean).join(' | ')).replace(STREET, ' ');
  for (const [id, names] of Object.entries(CITIES)) if (names.some((n) => hay.includes(fold(n)))) return id;
  return null;
}

/**
 * What the site itself calls the event and its title decide; the description only helps when those
 * say nothing ("Es skrienu" in the text of a concert is a song, not a sport), then the venue.
 */
export function categories(raw) {
  for (const parts of [[raw.category, raw.schemaType, raw.title], [raw.description?.slice(0, 300)], [raw.venue]]) {
    const found = categoriesIn(raw, parts.filter(Boolean).join(' '));
    if (found.length) return found;
  }
  return ['other'];
}

function categoriesIn(raw, text) {
  const words = (s) => ' ' + s.replace(/[^\p{L}\p{N}]+/gu, ' ').trim() + ' ';
  const hay = words(fold(text)) + words(text.normalize('NFC').toLowerCase());
  const out = [];
  // A play about a family is not for children when its own page says 14+.
  const adult = raw.minAge >= 12;
  for (const [id, keys] of CATEGORY_WORDS) if (!(adult && id === 'family') && keys.some((w) => hay.includes(' ' + w)) && !out.includes(id)) out.push(id);
  if (/childrens?event/i.test(raw.schemaType ?? '') && !out.includes('family')) out.push('family');
  return out.slice(0, 3);
}

/** "Rīga time" date parts of an ISO string; strings without a time give precision date_only. */
const pad2 = (n) => String(n).padStart(2, '0');

/** Local date and clock ("00:00" kept), or null when the string is not a date. */
function rigaClock(iso) {
  if (!iso) return null;
  const s = String(iso).trim()
    .replace(/^(\d{4})-(\d{1,2})-(\d{1,2})/, (_, y, m, d) => `${y}-${pad2(m)}-${pad2(d)}`)
    .replace(/([+-])(\d):(\d{2})$/, '$10$2:$3');
  // No timezone at all → the site means Riga wall-clock time.
  const naive = s.match(/^(\d{4}-\d{2}-\d{2})[T ](\d{1,2}):(\d{2})(:\d{2}(\.\d+)?)?$/);
  if (naive) return { date: naive[1], clock: `${pad2(naive[2])}:${naive[3]}`, naive: true };
  const dateOnly = /^\d{4}-\d{2}-\d{2}$/.test(s);
  const d = new Date(dateOnly ? s + 'T12:00:00Z' : s);
  if (Number.isNaN(d.getTime())) return null;
  if (dateOnly) return { date: s, clock: null };
  const parts = Object.fromEntries(new Intl.DateTimeFormat('en-GB', {
    timeZone: 'Europe/Riga', year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit', hour12: false,
  }).formatToParts(d).map((p) => [p.type, p.value]));
  const hour = parts.hour === '24' ? '00' : parts.hour;
  const hasClock = /T\d{2}:\d{2}/.test(s);
  return { date: `${parts.year}-${parts.month}-${parts.day}`, clock: hasClock ? `${hour}:${parts.minute}` : null };
}

export function rigaParts(iso) {
  const p = rigaClock(iso);
  if (!p) return null;
  // Sites without a time often write a bare midnight.
  return { date: p.date, time: p.naive && p.clock === '00:00' ? null : p.clock };
}

const addDays = (date, n) => new Date(Date.parse(date + 'T12:00:00Z') + n * 864e5).toISOString().slice(0, 10);

/**
 * End of an event as { until, end }. A party from 22:00 to 03:00 is one evening, not two days, and
 * an end at 00:00 belongs to the day before.
 */
export function endParts(start, rawEnd) {
  const e = rigaClock(rawEnd);
  if (!e || e.date < start.date) return { until: null, end: null };
  if (e.date === start.date) return { until: null, end: start.time && e.clock && e.clock > start.time ? e.clock : null };
  if (start.time && e.clock && e.date === addDays(start.date, 1) && e.clock <= '08:00' && e.clock < start.time) return { until: null, end: e.clock };
  // A festival that closes at 02:00 ends with the evening before.
  const night = e.clock === '00:00' ? !e.naive : start.time && e.clock && e.clock <= '08:00';
  const last = night ? addDays(e.date, -1) : e.date;
  return { until: last > start.date ? last : null, end: null };
}

const num = (v) => {
  if (v == null || v === '') return null;
  const n = Number(String(v).replace(',', '.').replace(/[^\d.]/g, ''));
  return Number.isFinite(n) ? Math.round(n * 100) / 100 : null;
};

export function price(raw) {
  if (raw.free) return { type: 'free', min: null, max: null };
  const min = num(raw.priceMin);
  const max = num(raw.priceMax);
  if (min === 0 && (max === null || max === 0)) return { type: 'free', min: null, max: null };
  if (min == null) return { type: 'unknown', min: null, max: null };
  if (max != null && max > min) return { type: raw.priceFrom ? 'from' : 'range', min, max };
  return { type: raw.priceFrom ? 'from' : 'fixed', min, max: null };
}

/** Coordinates keep their full precision (a price-style rounding to 2 decimals moves a pin by ~1 km). */
const coord = (v, max) => {
  if (v == null || v === '') return null;
  const n = Number(String(v).replace(',', '.'));
  return Number.isFinite(n) && n !== 0 && Math.abs(n) <= max ? n : null;
};

const STATUS = { EventCancelled: 'cancelled', EventPostponed: 'postponed', EventRescheduled: 'postponed', EventMovedOnline: 'scheduled' };

/** Plain text: tags become spaces, HTML entities (&quot; &#8211; …) become characters. */
export const clean = (s) => {
  let t = String(s ?? '').replace(/<\/?[a-z][^>]*>/gi, ' ');
  if (/&#?\w+;/.test(t)) t = cheerio.load(t.replace(/</g, '&lt;'), null, false).text();
  return t.replace(/\s+/g, ' ').trim();
};

/** Stable id from title + first date + venue, so the same event on two sites merges. */
export function eventKey(title, date, venue) {
  const t = fold(title).replace(/[^a-z0-9а-я]+/g, ' ').trim();
  const v = fold(venue ?? '').replace(/[^a-z0-9а-я]+/g, ' ').trim().split(' ').slice(0, 2).join(' ');
  return createHash('sha1').update(`${t}|${date}|${v}`).digest('hex').slice(0, 16);
}

/**
 * @param raw   loose record from a source (see fromSchemaEvent)
 * @param src   { id, name, homepage }
 * @param now   Date, for "verified at"
 * @returns feed event or null (with the reason in `rejects`)
 */
export function normalize(raw, src, now = new Date(), rejects = []) {
  const title = clean(raw.title);
  const start = rigaParts(raw.start);
  if (!title) { rejects.push('no title'); return null; }
  if (!start) { rejects.push(`no start date: ${title}`); return null; }
  const today = rigaParts(now.toISOString()).date;
  const { until, end } = endParts(start, raw.end);
  const lastDay = until ?? start.date;
  if (lastDay < today) { rejects.push(`past: ${title}`); return null; }

  const city = cityId(raw.city, raw.address, raw.venue) ?? cityId(raw.title);
  const session = {
    date: start.date,
    until,
    start: start.time,
    end,
    precision: start.time ? 'exact' : 'date_only',
  };
  const venue = clean(raw.venue) || null;
  const lat = coord(raw.lat, 90), lon = coord(raw.lon, 180);
  const description = clean(raw.description);
  const cats = categories({ ...raw, title, description, venue });
  // "For children" is often only in the text.
  if (!cats.includes('family') && categoriesIn(raw, description.slice(0, 300)).includes('family')) cats.push('family');

  return {
    id: eventKey(title, start.date, venue),
    title,
    short: description ? description.slice(0, 140) : null,
    description: description || null,
    cats,
    city,                          // null = outside the known city list; the app shows it under "Visa Latvija"
    venue,
    address: clean(raw.address) || null,
    geo: lat != null && lon != null ? { lat, lon } : null,
    sessions: [session],
    price: price(raw),
    status: STATUS[String(raw.status ?? '').split('/').pop()] ?? 'scheduled',
    kids: cats.includes('family'),
    organizer: clean(raw.organizer) || null,
    url: raw.url,
    ticketUrl: raw.ticketUrl ?? null,
    image: raw.imageUrl
      // Hotlinked from the source, never copied. usage_rights_verified stays false until a
      // rights decision is made for scraped posters (HANDOFF §3).
      ? { url: new URL(raw.imageUrl, raw.url).href, credit: src.name, usage_rights_verified: false }
      : null,
    source: { id: src.id, name: src.name, url: raw.url, verified_at: now.toISOString() },
    lang: raw.lang ?? 'lv',
  };
}

/** Two records of one key are the same performance unless both name a different start time. */
const samePerformance = (a, b) => {
  const x = a.sessions[0], y = b.sessions[0];
  return x.precision !== 'exact' || y.precision !== 'exact' || x.start === y.start;
};

/**
 * Same event from several sources → one record with the best-filled fields. A matinée and an
 * evening performance on one day stay two records; the later one gets its own id.
 */
export function merge(events) {
  const byKey = new Map();
  for (const e of events) {
    const group = byKey.get(e.id) ?? [];
    byKey.set(e.id, group);
    const prev = group.find((p) => samePerformance(p, e));
    if (!prev) {
      const id = group.length ? createHash('sha1').update(`${e.id}|${e.sessions[0].start}`).digest('hex').slice(0, 16) : e.id;
      group.push({ ...e, id, also: [] });
      continue;
    }
    for (const k of ['description', 'short', 'address', 'geo', 'image', 'ticketUrl', 'organizer', 'city', 'venue']) prev[k] ??= e[k];
    if (prev.price.type === 'unknown' && e.price.type !== 'unknown') prev.price = e.price;
    if (prev.sessions[0].precision !== 'exact' && e.sessions[0].precision === 'exact') prev.sessions = e.sessions;
    if (e.source.url !== prev.source.url && !prev.also.some((a) => a.url === e.source.url)) prev.also.push({ id: e.source.id, name: e.source.name, url: e.source.url });
  }
  return [...byKey.values()].flat();
}
