// Defects found in the live feed on 2026-12-25, one test each.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { normalize, merge, categories, clean } from '../src/lib/normalize.mjs';
import { offerPrices } from '../src/lib/jsonld.mjs';
import { jelgavaPrices, realImage } from '../src/sources/jelgava.mjs';
import { localClock } from '../src/sources/zeit.mjs';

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
