/**
 * Ticketshop.lv — ~150 events; the sitemap lists them and each detail page has a schema.org
 * Event with UTC start, venue, city, coordinates, price range and image.
 */
import * as cheerio from 'cheerio';
import { get } from '../lib/http.mjs';
import { jsonLdEvents, fromSchemaEvent } from '../lib/jsonld.mjs';

/**
 * What the page shows a buyer. Its JSON-LD has no offers for seated events and still lists sold-out
 * cheap tickets for the others: "no 18,00 EUR" on the page, 15 in the data.
 */
export function pageFacts(html) {
  const $ = cheerio.load(html);
  const prices = $('.event-listing--price-nav .listing-event-ticket__price').toArray()
    .map((el) => $(el).text().match(/\d+(?:[.,]\d+)?/)?.[0].replace(',', '.')).filter(Boolean).map(Number);
  $('script, style').remove();
  const age = $('body').text().match(/Vecuma ierobežojums:\s*(\d+)\s*\+/);
  return { low: prices.length ? Math.min(...prices) : null, high: prices.length > 1 ? Math.max(...prices) : null, minAge: age ? Number(age[1]) : null };
}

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
        const page = pageFacts(html);
        for (const ev of jsonLdEvents(html)) {
          const raw = fromSchemaEvent(ev, url);
          raw.url = url;
          raw.minAge = page.minAge;
          if (page.low != null) {
            raw.priceMin = page.low;
            raw.priceMax = Math.max(page.high ?? 0, Number(raw.priceMax ?? 0));
          }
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
