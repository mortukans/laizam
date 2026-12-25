/** Dailes teātris — one calendar page carries every performance as a schema.org Event. */
import * as cheerio from 'cheerio';
import { get } from '../lib/http.mjs';
import { jsonLdEvents, fromSchemaEvent } from '../lib/jsonld.mjs';
import { clean } from '../lib/normalize.mjs';

export default {
  id: 'dailesteatris',
  name: 'Dailes teātris',
  homepage: 'https://dailesteatris.lv',

  async scrape() {
    const url = 'https://dailesteatris.lv/lv/kalendars';
    const html = await get(url);
    // The visible list has the full price range ("18 - 43 EUR") and the page of each play; the
    // JSON-LD only has the lowest price. Used only while both lists line up.
    const $ = cheerio.load(html);
    const evs = jsonLdEvents(html);
    const rows = $('.izrades-full .izrade').toArray().map((el) => ({
      title: clean($(el).find('h3.title').first().text()),
      href: $(el).find('h3.title a').first().attr('href'),
      prices: $(el).find('.column3').text().match(/(\d+(?:[.,]\d+)?)\s*-\s*(\d+(?:[.,]\d+)?)\s*EUR/),
    }));
    const aligned = rows.length === evs.length;
    return evs.map((ev, i) => {
      const raw = fromSchemaEvent(ev, url);
      const row = aligned && rows[i].title === clean(ev.name) ? rows[i] : null;
      if (row?.prices) { raw.priceMin = row.prices[1]; raw.priceMax = row.prices[2]; }
      if (row?.href) raw.url = new URL(row.href, url).href;
      raw.city ??= 'Rīga';
      raw.category = 'teātris izrāde';
      // endDate is just the same day without a time; treat it as no end time.
      if (raw.end && !/T\d/.test(String(raw.end))) raw.end = null;
      return raw;
    });
  },
};
