/** Dailes teātris — one calendar page carries every performance as a schema.org Event. */
import * as cheerio from 'cheerio';
import { get } from '../lib/http.mjs';
import { jsonLdEvents, fromSchemaEvent } from '../lib/jsonld.mjs';
import { clean } from '../lib/normalize.mjs';

/** Guest performances: "Espo pilsētas teātris, Somija" stands where the hall would be. */
const ABROAD = /(Somija|Igaunija|Lietuva|Zviedrija|Norvēģija|Dānija|Islande|Vācija|Polija|Čehija|Slovākija|Slovēnija|Austrija|Šveice|Francija|Beļģija|Nīderlande|Luksemburga|Itālija|Spānija|Portugāle|Grieķija|Horvātija|Serbija|Ungārija|Rumānija|Bulgārija|Ukraina|Gruzija|Armēnija|Turcija|Kipra|Malta|Izraēla|Lielbritānija|Anglija|Skotija|Īrija|ASV|Kanāda|Ķīna|Japāna|Koreja|Dienvidkoreja|Taivāna|Honkonga|Singapūra|Indija|Austrālija|Jaunzēlande|Brazīlija|Argentīna|Čīle|Meksika|Kolumbija)\s*$/i;

/**
 * Where a row of the calendar is played: { venue } outside the theatre, { skip } for performances
 * abroad and for nights when the building is rented out (not a public event), {} at home.
 */
export function rowPlace({ title, hall, note }) {
  if (/^nomas pasākums$/i.test(title)) return { skip: true };
  if (!/citi spēles laukumi/i.test(hall)) return {};
  return ABROAD.test(note) ? { skip: true } : { venue: note || null };
}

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
      hall: clean($(el).find('.column3 > div').first().text()),
      note: clean($(el).find('.label-info').first().text()),
      prices: $(el).find('.column3').text().match(/(\d+(?:[.,]\d+)?)\s*-\s*(\d+(?:[.,]\d+)?)\s*EUR/),
    }));
    const aligned = rows.length === evs.length;
    return evs.flatMap((ev, i) => {
      const raw = fromSchemaEvent(ev, url);
      const row = aligned && rows[i].title === clean(ev.name) ? rows[i] : null;
      if (row?.prices) { raw.priceMin = row.prices[1]; raw.priceMax = row.prices[2]; }
      else if (Number(raw.priceMin) === 0) raw.priceMin = raw.priceMax = null;   // no price given, not a free show
      const place = row ? rowPlace(row) : {};
      if (place.skip) return [];
      if ('venue' in place) { raw.venue = place.venue; raw.address = null; raw.city = place.venue ?? ''; }
      if (row?.href) raw.url = new URL(row.href, url).href;
      raw.city ??= 'Rīga';
      raw.category = 'teātris izrāde';
      // endDate is just the same day without a time; treat it as no end time.
      if (raw.end && !/T\d/.test(String(raw.end))) raw.end = null;
      return [raw];
    });
  },
};
