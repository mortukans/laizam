// A page that loads but has no events must not empty a city.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { silentReason } from '../src/run-rules.mjs';

test('a source that had events and now returns none is reported, a new or quiet one is not', () => {
  const previous = [{ source: { id: 'zeit' } }];
  assert.match(silentReason('zeit', [], previous), /no events found/);
  assert.equal(silentReason('zeit', [{}], previous), null);
  assert.equal(silentReason('jelgava', [], previous), null);
});
