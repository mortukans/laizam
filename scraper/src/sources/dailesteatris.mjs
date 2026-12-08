/** Dailes teātris — one calendar page carries every performance as a schema.org Event. */
import { get } from '../lib/http.mjs';
import { jsonLdEvents, fromSchemaEvent } from '../lib/jsonld.mjs';

export default {
  id: 'dailesteatris',
  name: 'Dailes teātris',
  homepage: 'https://dailesteatris.lv',

  async scrape() {
    const url = 'https://dailesteatris.lv/lv/kalendars';
    const html = await get(url);
    return jsonLdEvents(html).map((ev) => {
      const raw = fromSchemaEvent(ev, url);
      raw.city ??= 'Rīga';
      raw.category = 'teātris izrāde';
      // endDate is just the same day without a time; treat it as no end time.
      if (raw.end && !/T\d/.test(String(raw.end))) raw.end = null;
      return raw;
    });
  },
};
