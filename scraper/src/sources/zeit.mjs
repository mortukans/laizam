/** Zeit (Cēsis) — listing page with schema.org Events (Modern Events Calendar). */
import { get } from '../lib/http.mjs';
import { jsonLdEvents, fromSchemaEvent } from '../lib/jsonld.mjs';

export const localClock = (s) => (typeof s === 'string' ? s.replace(/(T\d{1,2}:\d{2}(?::\d{2})?)(?:Z|[+-]\d{1,2}:?\d{2})$/, '$1') : s);

export default {
  id: 'zeit',
  name: 'Zeit Cēsis',
  homepage: 'https://zeit.lv',

  async scrape() {
    const url = 'https://zeit.lv/pasakumi/';
    return jsonLdEvents(await get(url)).map((ev) => {
      const raw = fromSchemaEvent(ev, url);
      // The site stamps a fixed +03:00 all year although its clock times are Riga wall time
      // ("sākums 12:00" is published as 12:00+03:00 in December). Read them as local time.
      raw.start = localClock(raw.start);
      raw.end = localClock(raw.end);
      raw.city ??= 'Cēsis';
      raw.venue ??= 'Zeit';
      return raw;
    });
  },
};
