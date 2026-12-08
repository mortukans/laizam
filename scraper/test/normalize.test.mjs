import { test } from 'node:test';
import assert from 'node:assert/strict';
import { normalize, merge, rigaParts, price, cityId, categories } from '../src/lib/normalize.mjs';
import { parseRobots, robotsAllows } from '../src/lib/http.mjs';
import { jsonLdEvents, fromSchemaEvent } from '../src/lib/jsonld.mjs';

const SRC = { id: 'test', name: 'Test', homepage: 'https://example.com' };
const NOW = new Date('2026-12-09T10:00:00Z');

test('Riga time: UTC evening becomes next-day local, date-only keeps no time', () => {
  assert.deepEqual(rigaParts('2026-12-12T18:00:00Z'), { date: '2026-12-12', time: '20:00' });
  assert.deepEqual(rigaParts('2026-12-31T23:30:00Z'), { date: '2027-01-01', time: '01:30' });
  assert.deepEqual(rigaParts('2026-12-12'), { date: '2026-12-12', time: null });
});

test('price: unknown is never 0 €, zero means free', () => {
  assert.equal(price({}).type, 'unknown');
  assert.equal(price({ priceMin: '0' }).type, 'free');
  assert.deepEqual(price({ priceMin: '12,50' }), { type: 'fixed', min: 12.5, max: null });
  assert.deepEqual(price({ priceMin: 15, priceMax: 35 }), { type: 'range', min: 15, max: 35 });
});

test('city and categories', () => {
  assert.equal(cityId('Lielā ģilde, Rīga'), 'riga');
  assert.equal(cityId('Cēsu pils, Cēsis'), 'cesis');
  assert.equal(cityId('Somewhere'), null);
  assert.ok(categories({ title: 'Džeza koncerts Vecrīgā' }).includes('music'));
  assert.deepEqual(categories({ title: 'Kaut kas' }), ['other']);
});

test('normalize: past events dropped, unknown time stays date_only', () => {
  const rejects = [];
  assert.equal(normalize({ title: 'Vecs', start: '2026-12-01T18:00:00+02:00', url: 'https://x' }, SRC, NOW, rejects), null);
  assert.match(rejects[0], /past/);
  const e = normalize({ title: 'Izstāde', start: '2026-12-10', end: '2027-01-07', venue: 'Galerija', city: 'Rīga', url: 'https://x' }, SRC, NOW);
  assert.equal(e.sessions[0].precision, 'date_only');
  assert.equal(e.sessions[0].until, '2027-01-07');
  assert.equal(e.price.type, 'unknown');
  assert.equal(e.city, 'riga');
});

test('merge: same title + date + venue from two sources becomes one event', () => {
  const a = normalize({ title: 'Koncerts “Ziema”', start: '2026-12-20T19:00:00+02:00', venue: 'Lielā ģilde', url: 'https://a' }, { id: 'a', name: 'A' }, NOW);
  const b = normalize({ title: 'Koncerts "Ziema"', start: '2026-12-20T19:00:00+02:00', venue: 'Lielā ģilde, Rīga', priceMin: 20, url: 'https://b' }, { id: 'b', name: 'B' }, NOW);
  const m = merge([a, b]);
  assert.equal(m.length, 1);
  assert.equal(m[0].price.min, 20);
  assert.equal(m[0].also[0].id, 'b');
});

test('robots.txt: longest rule wins, Allow wins ties', () => {
  const r = parseRobots('User-agent: *\nDisallow: /admin\nDisallow: /lv/pasakumi/print\nAllow: /lv/\n');
  assert.equal(robotsAllows(r, '/lv/pasakumi'), true);
  assert.equal(robotsAllows(r, '/admin/x'), false);
  assert.equal(robotsAllows(r, '/lv/pasakumi/print/1'), false);
  assert.equal(robotsAllows(parseRobots('User-agent: *\nDisallow: /\n'), '/anything'), false);
});

test('JSON-LD: finds Events inside @graph and arrays', () => {
  const html = `<script type="application/ld+json">{"@graph":[{"@type":"WebSite"},{"@type":"MusicEvent","name":"Koncerts","startDate":"2026-12-20T19:00","location":{"@type":"Place","name":"Lielā ģilde","address":{"addressLocality":"Rīga"}},"offers":{"lowPrice":"10","priceCurrency":"EUR"}}]}</script>`;
  const evs = jsonLdEvents(html);
  assert.equal(evs.length, 1);
  const raw = fromSchemaEvent(evs[0], 'https://example.com/e/1');
  assert.equal(raw.venue, 'Lielā ģilde');
  assert.equal(raw.city, 'Rīga');
  assert.equal(raw.priceMin, '10');
});
