/**
 * Visit Jūrmala — one server-rendered page with ~260 events. The date is in the link id
 * ("show-event-2026-12-09-10727"), the time sits next to the weekday in .event-date.
 */
import * as cheerio from 'cheerio';
import { get } from '../lib/http.mjs';

const MONTHS = ['janvāris', 'februāris', 'marts', 'aprīlis', 'maijs', 'jūnijs', 'jūlijs', 'augusts', 'septembris', 'oktobris', 'novembris', 'decembris'];
const nextDay = (date) => new Date(Date.parse(date + 'T12:00:00Z') + 864e5).toISOString().slice(0, 10);

/**
 * "Sestdiena, 26.decembris 11:00 - 14:00", "6.novembris 17:00 - 18.janvāris (2027)" → start and end.
 * The first day comes from the link id; the site leaves out the year when it is the current one.
 */
export function cardDates(text, first, today) {
  const t = text.replace(/\s+/g, ' ').trim();
  const [from, to = ''] = t.split(' - ');
  const clock = (s) => { const m = s.match(/(\d{1,2}):(\d{2})/); return m ? `${m[1].padStart(2, '0')}:${m[2]}` : null; };
  const a = clock(from), b = clock(to);
  const day = to.match(/(\d{1,2})\.\s*(\p{L}+)(?:\s*\((\d{4})\))?/u);
  const month = day ? MONTHS.indexOf(day[2].toLowerCase()) + 1 : 0;
  if (month) {
    const last = `${day[3] ?? today.slice(0, 4)}-${String(month).padStart(2, '0')}-${day[1].padStart(2, '0')}`;
    // On an exhibition the clock time is the opening night, not the time to come.
    const long = Date.parse(last) - Date.parse(first) > 3 * 864e5;
    return long || !a ? { start: first, end: last } : { start: `${first}T${a}`, end: b ? `${last}T${b}` : last };
  }
  if (!a) return { start: first, end: null };
  return { start: `${first}T${a}`, end: b ? `${b > a ? first : nextDay(first)}T${b}` : null };
}

/** A festival listed as "28 Nov – 10 Jan" and again day by day with times: the days say more. */
export function withoutUmbrella(items) {
  const key = (e) => `${e.title}|${e.venue}`;
  const isRange = (e) => !!e.end && e.end.slice(0, 10) > e.start.slice(0, 10) && !/T0\d:/.test(e.end);
  const daily = new Set(items.filter((e) => !isRange(e)).map(key));
  return items.filter((e) => !isRange(e) || !daily.has(key(e)));
}

export default {
  id: 'visitjurmala',
  name: 'Visit Jūrmala',
  homepage: 'https://www.visitjurmala.lv',

  async scrape({ today }) {
    const url = 'https://www.visitjurmala.lv/lv/pasakumi/';
    const $ = cheerio.load(await get(url));
    const out = [];
    $('.event-list-descr').each((_, el) => {
      const card = $(el).parent();
      const a = $(el).find('h2 a').first();
      const date = (a.attr('id') ?? '').match(/(\d{4}-\d{2}-\d{2})/)?.[1];
      if (!date) return;
      const { start, end } = cardDates(card.find('.event-date').text(), date, today);
      const title = a.text().trim();
      // Repeating events have no page of their own: link to their place in the list.
      const href = new URL(a.attr('href'), url).href;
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
        title,
        start,
        end,
        free: /^bezmaksas /i.test(title),
        venue: field('Norises vieta'),
        address: field('Adrese'),
        city: 'Jūrmala',
        description: $(el).find('.shor-descr').text().trim() || null,
        imageUrl: img && !/pirmattels/.test(img) ? img : null,
        url: href === url ? `${url}#${a.attr('id')}` : href,
      });
    });
    return withoutUmbrella(out);
  },
};
