// Defects found in the live feed on 2026-12-25, one test each.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { normalize, merge, categories, clean, cityId } from '../src/lib/normalize.mjs';
import { offerPrices } from '../src/lib/jsonld.mjs';
import { jelgavaPrices, realImage } from '../src/sources/jelgava.mjs';
import { localClock } from '../src/sources/zeit.mjs';
import { rowPlace } from '../src/sources/dailesteatris.mjs';
import { pageFacts } from '../src/sources/ticketshop.mjs';
import { cardDates, withoutUmbrella } from '../src/sources/visitjurmala.mjs';

const SRC = { id: 'test', name: 'Test' };
const NOW = new Date('2026-12-25T10:00:00Z');
const make = (o) => normalize({ title: 'X', url: 'https://x.lv/1', ...o }, SRC, NOW);

test('matinée and evening on the same day both stay in the feed, with different ids', () => {
  const a = make({ title: 'PRIEKŠPILSĒTAS EŅĢEĻI', start: '2027-04-16T12:30', venue: 'Dailes teātris' });
  const b = make({ title: 'PRIEKŠPILSĒTAS EŅĢEĻI', start: '2027-04-16T18:30', venue: 'Dailes teātris' });
  const m = merge([a, b, b]);
  assert.deepEqual(m.map((e) => e.sessions[0].start), ['12:30', '18:30']);
  assert.notEqual(m[0].id, m[1].id);
  assert.equal(m[0].id, a.id);
});

test('New Year party 22:00–03:00 is one evening; a festival keeps its days', () => {
  assert.deepEqual(make({ start: '2026-12-31T20:00:00Z', end: '2027-01-01T01:00:00Z' }).sessions[0],
    { date: '2026-12-31', until: null, start: '22:00', end: '03:00', precision: 'exact' });
  assert.equal(make({ start: '2027-06-04T15:00', end: '2027-06-06T23:00' }).sessions[0].until, '2027-06-06');
  // Ends at midnight → belongs to the day before.
  assert.equal(make({ start: '2026-12-31T20:00:00+02:00', end: '2027-01-01T00:00:00+02:00' }).sessions[0].end, '00:00');
  assert.equal(make({ start: '2027-07-02T16:00', end: '2027-07-05T00:00:00+03:00' }).sessions[0].until, '2027-07-04');
  // Date-only ranges are untouched.
  assert.equal(make({ start: '2026-12-31', end: '2027-01-01' }).sessions[0].until, '2027-01-01');
});

test('coordinates keep their precision; 0,0 is no coordinate', () => {
  assert.deepEqual(make({ start: '2027-01-02', lat: '56.9602096', lon: '24.1310331' }).geo, { lat: 56.9602096, lon: 24.1310331 });
  assert.equal(make({ start: '2027-01-02', lat: '0', lon: '0' }).geo, null);
});

test('HTML entities become characters', () => {
  assert.equal(clean('IZRĀDE &quot;ZILĀ&quot; &#8211; r&amp;b<br>rīt'), 'IZRĀDE "ZILĀ" – r&b rīt');
  assert.equal(clean('no 5 < 10'), 'no 5 < 10');
});

test('prices: all offers count, a 0 next to real prices is not "free"', () => {
  assert.deepEqual(offerPrices([{ price: 0, lowPrice: 0, highPrice: 0 }, { lowPrice: 34, highPrice: 34 }, { lowPrice: 25, highPrice: 25 }]), { low: '25', high: '34' });
  assert.deepEqual(offerPrices([]), { low: null, high: null });
  assert.deepEqual(jelgavaPrices('35.00-50.00 eiro'), ['35.00', '50.00']);
  assert.deepEqual(jelgavaPrices('€35.00'), ['35.00']);
  assert.deepEqual(jelgavaPrices('Pieteikšanās 63005558'), []);
});

test('Zeit: the fixed +03:00 stamp is Riga wall time in winter too', () => {
  assert.equal(make({ start: localClock('2026-12-26T12:00+03:00') }).sessions[0].start, '12:00');
});

test('categories match whole words', () => {
  assert.ok(!categories({ title: 'Koncerts', description: 'visskatītākā grupa' }).includes('nature'));
  assert.ok(!categories({ title: 'MUZIKĀLS VAKARS', description: 'grupa spēlē dziesmas' }).includes('sport'));
  assert.deepEqual(categories({ title: 'Vīna vakars' }), ['food']);
  assert.deepEqual(categories({ title: 'Čakste un viņa laiks' }), ['other']);
  assert.ok(categories({ title: 'Jaunā gada sagaidīšana' }).includes('party'));
  assert.ok(categories({ title: 'Kursi “Angļu sarunvaloda”' }).includes('workshop'));
});

test('Jelgava: the stock picture is not a poster', () => {
  assert.equal(realImage('https://www.jelgava.lv/wp-content/uploads/2025/10/events_back.jpg'), null);
  assert.equal(realImage(undefined), null);
  assert.equal(realImage('https://www.jelgava.lv/a/Lampinu-dancis-492x327.jpg'), 'https://www.jelgava.lv/a/Lampinu-dancis-492x327.jpg');
});

// Second look, 2026-12-25: a random sample of 57 events compared with their own pages.

test('a street named after a town is not the town', () => {
  assert.equal(cityId('Jelgava', 'Jelgavas ledus halle, Rīgas iela 11, Jelgava'), 'jelgava');
  assert.equal(cityId('Ozolnieki', 'Rīgas iela 23, Ozolnieki, Latvia', 'Ozolnieku Tautas nams'), null);
  assert.equal(cityId(null, 'Jelgavas iela 3, Rīga'), 'riga');
  assert.equal(cityId(null, null, 'Rīgas Latviešu biedrības nams'), 'riga');
});

test('a festival that closes at 02:00 ends with the evening before', () => {
  assert.equal(make({ start: '2027-07-02T16:00', end: '2027-07-04T02:00' }).sessions[0].until, '2027-07-03');
});

test('Dailes: performances abroad and rented nights are not events in Riga', () => {
  assert.deepEqual(rowPlace({ title: 'ROTKHO', hall: 'Citi spēles laukumi', note: "PERTH FESTIVAL, His Majesty's Theatre, Pērta, Austrālija" }), { skip: true });
  assert.deepEqual(rowPlace({ title: 'NOMAS PASĀKUMS', hall: 'Lielā zāle', note: '' }), { skip: true });
  assert.deepEqual(rowPlace({ title: 'X', hall: 'Citi spēles laukumi', note: 'Koncertzāle “Cēsis”, Cēsis' }), { venue: 'Koncertzāle “Cēsis”, Cēsis' });
  assert.deepEqual(rowPlace({ title: 'PIRMAVOTS', hall: 'Lielā zāle', note: 'Ostins Hellers - Ģirts Krūmiņš' }), {});
});

test('Ticketshop: the price and age on the page', () => {
  const page = (p, age) => `<div class="event-listing--price-nav">${p.map((x) => `<span class="listing-event-ticket__price">${x}</span>`).join('')}</div><p>Vecuma ierobežojums: ${age}+</p>`;
  assert.deepEqual(pageFacts(page(['12,00 EUR', '18,00 EUR'], 14)), { low: 12, high: 18, minAge: 14 });
  assert.deepEqual(pageFacts(page(['EUR 10.00', 'EUR 14.00'], 0)), { low: 10, high: 14, minAge: 0 });
  assert.deepEqual(pageFacts(page(['18,00 EUR'], 18)), { low: 18, high: null, minAge: 18 });
  assert.deepEqual(pageFacts('<p>x</p>'), { low: null, high: null, minAge: null });
});

test('Visit Jūrmala: end times and exhibitions that are already open', () => {
  const T = '2026-12-25';
  assert.deepEqual(cardDates('Sestdiena, 26.decembris 11:00 - 14:00', '2026-12-26', T), { start: '2026-12-26T11:00', end: '2026-12-26T14:00' });
  assert.deepEqual(cardDates('Ceturtdiena, 31.decembris 22:00 - 03:00', '2026-12-31', T), { start: '2026-12-31T22:00', end: '2027-01-01T03:00' });
  assert.deepEqual(cardDates('6.novembris 17:00 - 18.janvāris (2027)', '2026-11-06', T), { start: '2026-11-06', end: '2027-01-18' });
  assert.deepEqual(cardDates('18.maijs - 30.decembris', '2024-05-18', T), { start: '2024-05-18', end: '2026-12-30' });
  assert.deepEqual(cardDates('Ceturtdiena, 31.decembris', '2026-12-31', T), { start: '2026-12-31', end: null });
  assert.equal(make({ start: '2026-11-06', end: '2027-01-18' }).sessions[0].until, '2027-01-18');
});

test('the title and the site decide the category, not a word in the description', () => {
  assert.deepEqual(categories({ category: 'KONCERTS', title: 'LAURIS REINIKS', description: 'hits “Es skrienu”, vasaras ballīte' }), ['music']);
  assert.deepEqual(categories({ title: 'DIVI ŠŪPOLĒS', description: 'stāsts', venue: 'Jaunatnes teātris' }), ['theatre']);
  const adult = make({ title: 'NOSLĒPUMS', start: '2027-01-24T19:00', description: 'izrāde par ģimeni', minAge: 14 });
  assert.equal(adult.kids, false);
  assert.deepEqual(adult.cats, ['theatre']);
  assert.equal(make({ title: 'Cirka izrāde visai ģimenei', start: '2027-01-24T19:00' }).kids, true);
});

test('Visit Jūrmala: a festival listed as a range and day by day keeps the days', () => {
  const day = { title: 'Gaismas festivāls', venue: 'Jūrmala', start: '2026-12-26T15:00', end: '2026-12-26T21:00' };
  const range = { title: 'Gaismas festivāls', venue: 'Jūrmala', start: '2026-11-28', end: '2027-01-10' };
  const party = { title: 'Balle', venue: 'Jūrmala', start: '2026-12-31T22:00', end: '2027-01-01T03:00' };
  const show = { title: 'Izstāde', venue: 'Muzejs', start: '2026-11-06', end: '2027-01-18' };
  assert.deepEqual(withoutUmbrella([range, day, party, show]), [day, party, show]);
});
