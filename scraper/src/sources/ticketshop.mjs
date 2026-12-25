/**
 * Ticketshop.lv — ~150 events; the sitemap lists them and each detail page has a schema.org
 * Event with UTC start, venue, city, coordinates, price range and image.
 */
import { get } from '../lib/http.mjs';
import { jsonLdEvents, fromSchemaEvent } from '../lib/jsonld.mjs';

export default {
  id: 'ticketshop',
  name: 'Ticketshop',
  homepage: 'https://www.ticketshop.lv',

  async scrape() {
    const xml = await get('https://www.ticketshop.lv/sitemap_lv.xml');
    const urls = [...new Set([...xml.matchAll(/<loc>(https:\/\/(?:www\.)?ticketshop\.lv\/lv\/events\/\d+)<\/loc>/g)].map((m) => m[1]))];
    const out = [];
    let failed = 0;
    for (const url of urls) {
      try {
        const html = await get(url);
        for (const ev of jsonLdEvents(html)) {
          const raw = fromSchemaEvent(ev, url);
          raw.url = url;
          if (raw.ticketUrl) raw.ticketUrl = new URL(raw.ticketUrl, url).href;
          out.push(raw);
        }
      } catch (e) {
        if (e.name === 'Blocked') throw e;
        failed++;
      }
    }
    // One broken page is skipped; many mean the site has trouble → keep yesterday's events.
    if (failed > urls.length / 4) throw new Error(`${failed} of ${urls.length} event pages failed`);
    return out;
  },
};
