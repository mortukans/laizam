/**
 * Biļešu paradīze — Latvia's widest ticket seller (theatres, concert halls, family, regions).
 * The listing is client-rendered, but the sitemap lists every event and each event page carries
 * a schema.org Event. Pages are ~800 KB, so we only fetch events we haven't seen before
 * (event ids only grow) and cap new fetches per night; known events come from state.
 */
import * as cheerio from 'cheerio';
import { get } from '../lib/http.mjs';
import { jsonLdEvents, fromSchemaEvent } from '../lib/jsonld.mjs';

const MAX_NEW = Number(process.env.BP_MAX_NEW ?? 250);

export default {
  id: 'bilesuparadize',
  name: 'Biļešu paradīze',
  homepage: 'https://www.bilesuparadize.lv',
  // 2026-12-09: event pages answer our bot with a 403 Cloudflare challenge. We do not work around
  // bot protection, so this source stays off unless they allow us (or offer a feed).
  disabled: true,

  async scrape({ state, today }) {
    state.events ??= {};   // id -> raw record (or { gone: true } when the page had no event)
    const xml = await get('https://www.bilesuparadize.lv/sitemap.xml');
    const ids = [...new Set([...xml.matchAll(/<loc>https:\/\/www\.bilesuparadize\.lv\/lv\/event\/(\d+)<\/loc>/g)].map((m) => m[1]))];
    const live = new Set(ids);
    for (const id of Object.keys(state.events)) if (!live.has(id)) delete state.events[id];   // left the sitemap

    // Newest first: the most likely to be upcoming and not yet known.
    const fresh = ids.filter((id) => !state.events[id]).sort((a, b) => Number(b) - Number(a)).slice(0, MAX_NEW);
    for (const id of fresh) {
      const url = `https://www.bilesuparadize.lv/lv/event/${id}`;
      try {
        const html = await get(url);
        const ev = jsonLdEvents(html)[0];
        if (!ev) { state.events[id] = { gone: true }; continue; }
        const raw = fromSchemaEvent(ev, url);
        const $ = cheerio.load(html);
        raw.imageUrl ??= $('meta[property="og:image"]').attr('content') ?? null;
        raw.description ??= $('meta[property="og:description"]').attr('content') ?? null;
        raw.url = url;
        raw.ticketUrl = url;
        // Address often starts with the city: "Rīga, Kronvalda bulvāris 2".
        raw.city ??= (raw.address ?? '').split(',')[0];
        const map = ev.location?.hasMap ?? '';
        const ll = String(map).match(/ll=(-?[\d.]+),(-?[\d.]+)/);
        if (ll) { raw.lat = ll[1]; raw.lon = ll[2]; }
        state.events[id] = raw;
      } catch (e) {
        if (e.name === 'Blocked') throw e;   // stop for tonight, keep state
        // A single broken page is skipped and retried next night.
      }
    }
    // Drop known events that are over, so state stays small.
    for (const [id, r] of Object.entries(state.events)) {
      const day = String(r.end ?? r.start ?? '').slice(0, 10);
      if (r.gone || (day && day < today)) delete state.events[id];
    }
    state.lastRun = { sitemap: ids.length, fetched: fresh.length, known: Object.keys(state.events).length };
    return Object.values(state.events);
  },
};
