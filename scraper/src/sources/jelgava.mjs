/** Jelgava city events — server-rendered WordPress list, ~40 per page, /pasakumi/page/N/. */
import * as cheerio from 'cheerio';
import { get } from '../lib/http.mjs';

const PAGES = 5;
const iso = (d) => { const m = d.match(/(\d{2})\.(\d{2})\.(\d{4})/); return m ? `${m[3]}-${m[2]}-${m[1]}` : null; };

export default {
  id: 'jelgava',
  name: 'Jelgavas pilsēta',
  homepage: 'https://www.jelgava.lv',

  async scrape() {
    const out = [];
    for (let page = 1; page <= PAGES; page++) {
      const url = page === 1 ? 'https://www.jelgava.lv/pasakumi/' : `https://www.jelgava.lv/pasakumi/page/${page}/`;
      let html;
      try { html = await get(url); } catch (e) { if (e.name === 'Blocked' || page === 1) throw e; break; }
      const $ = cheerio.load(html);
      const cards = $('.events-wrap');
      if (!cards.length) break;
      cards.each((_, el) => {
        const c = $(el);
        const a = c.find('.events-title a').first();
        const dates = c.find('.events-dates').text().replace(/\s+/g, ' ');
        const all = [...dates.matchAll(/\d{2}\.\d{2}\.\d{4}/g)].map((m) => iso(m[0]));
        if (!all.length || !a.length) return;
        const times = c.find('.events-times').text().match(/(\d{1,2}):(\d{2})(?:\s*-\s*(\d{1,2}):(\d{2}))?/);
        const startTime = times ? `T${times[1].padStart(2, '0')}:${times[2]}` : '';
        const priceText = c.find('.events-price').text().replace(/\s+/g, ' ').trim();
        const euros = [...priceText.matchAll(/(\d+(?:[.,]\d{1,2})?)\s*(?:EUR|€|eiro)/gi)].map((m) => m[1]);
        out.push({
          title: a.text().trim(),
          start: all[0] + startTime,
          end: all[1] ? all[1] : (times?.[3] ? `${all[0]}T${times[3].padStart(2, '0')}:${times[4]}` : null),
          venue: c.find('.events-places').text().replace(/\s+/g, ' ').trim().split(',')[0] || null,
          address: c.find('.events-places').text().replace(/\s+/g, ' ').trim() || null,
          city: 'Jelgava',
          free: /bez maksas|bezmaksas/i.test(priceText),
          priceMin: euros[0], priceMax: euros[1],
          organizer: c.find('.events-organizer').text().trim() || null,
          imageUrl: c.find('.event-image-wrap img').attr('src') ?? null,
          url: a.attr('href'),
        });
      });
    }
    return out;
  },
};
