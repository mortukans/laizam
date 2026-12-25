/**
 * Visit Jūrmala — one server-rendered page with ~260 events. The date is in the link id
 * ("show-event-2026-12-09-10727"), the time sits next to the weekday in .event-date.
 */
import * as cheerio from 'cheerio';
import { get } from '../lib/http.mjs';

export default {
  id: 'visitjurmala',
  name: 'Visit Jūrmala',
  homepage: 'https://www.visitjurmala.lv',

  async scrape() {
    const url = 'https://www.visitjurmala.lv/lv/pasakumi/';
    const $ = cheerio.load(await get(url));
    const out = [];
    $('.event-list-descr').each((_, el) => {
      const card = $(el).parent();
      const a = $(el).find('h2 a').first();
      const date = (a.attr('id') ?? '').match(/(\d{4}-\d{2}-\d{2})/)?.[1];
      if (!date) return;
      const time = card.find('.event-date').text().match(/(\d{1,2}):(\d{2})/);
      const field = (label) => {
        const li = $(el).find('ul.contacts > li').filter((_, x) => $(x).find('label').first().text().trim() === label).first();
        const c = li.clone(); c.find('label').remove();
        // Several linked venues are nested <li>s: keep them apart.
        const nested = c.find('li').toArray().map((x) => $(x).text().replace(/\s+/g, ' ').trim()).filter(Boolean);
        if (nested.length) return nested.join(', ');
        return c.text().replace(/\s+/g, ' ').trim() || null;
      };
      const img = card.find('.event-list-image img').attr('data-src') ?? card.find('.event-list-image img').attr('src');
      out.push({
        title: a.text().trim(),
        start: time ? `${date}T${time[1].padStart(2, '0')}:${time[2]}` : date,
        venue: field('Norises vieta'),
        address: field('Adrese'),
        city: 'Jūrmala',
        description: $(el).find('.shor-descr').text().trim() || null,
        imageUrl: img && !/pirmattels/.test(img) ? img : null,
        url: a.attr('href'),
      });
    });
    return out;
  },
};
