/** Zeit (Cēsis) — listing page with schema.org Events (Modern Events Calendar). */
import { get } from '../lib/http.mjs';
import { jsonLdEvents, fromSchemaEvent } from '../lib/jsonld.mjs';

export default {
  id: 'zeit',
  name: 'Zeit Cēsis',
  homepage: 'https://zeit.lv',

  async scrape() {
    const url = 'https://zeit.lv/pasakumi/';
    return jsonLdEvents(await get(url)).map((ev) => {
      const raw = fromSchemaEvent(ev, url);
      raw.city ??= 'Cēsis';
      raw.venue ??= 'Zeit';
      return raw;
    });
  },
};
