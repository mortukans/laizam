import * as cheerio from 'cheerio';

const EVENT_TYPES = /(^|:)(Event|MusicEvent|TheaterEvent|ScreeningEvent|ExhibitionEvent|Festival|ChildrensEvent|ComedyEvent|DanceEvent|SportsEvent|EducationEvent|SocialEvent|LiteraryEvent|FoodEvent|VisualArtsEvent|BusinessEvent|SaleEvent)$/;

/** All schema.org Event objects embedded as JSON-LD in a page (handles @graph and arrays). */
export function jsonLdEvents(html) {
  const $ = cheerio.load(html);
  const out = [];
  const visit = (node) => {
    if (!node || typeof node !== 'object') return;
    if (Array.isArray(node)) { node.forEach(visit); return; }
    const types = [].concat(node['@type'] ?? []);
    if (types.some((t) => EVENT_TYPES.test(String(t)))) out.push(node);
    if (node['@graph']) visit(node['@graph']);
    if (node.itemListElement) visit([].concat(node.itemListElement).map((i) => i.item ?? i));
  };
  $('script[type="application/ld+json"]').each((_, el) => {
    const txt = $(el).contents().text().trim();
    if (!txt) return;
    try { visit(JSON.parse(txt)); } catch {
      // Some sites ship JSON-LD with stray control characters.
      try { visit(JSON.parse(txt.replace(/[\u0000-\u001F]+/g, ' '))); } catch { /* skip */ }
    }
  });
  return out;
}

const first = (v) => (Array.isArray(v) ? v[0] : v);

/**
 * Cheapest and dearest ticket over ALL offers (a site lists adult, child, family … separately).
 * A 0 next to real prices is an offer that is not on sale yet, not a free ticket.
 */
export function offerPrices(offers) {
  const nums = (vals) => vals.map((v) => (v == null || v === '' ? NaN : Number(String(v).replace(',', '.')))).filter((n) => Number.isFinite(n) && n >= 0);
  const all = nums(offers.flatMap((o) => [o.lowPrice ?? o.price, o.highPrice]));
  const paid = all.filter((n) => n > 0);
  const use = paid.length ? paid : all;
  if (!use.length) return { low: null, high: null };
  return { low: String(Math.min(...use)), high: String(Math.max(...use)) };
}

/** schema.org Event → loose raw record understood by normalize(). */
export function fromSchemaEvent(e, sourceUrl) {
  const loc = first(e.location) ?? {};
  const addr = typeof loc.address === 'string' ? { streetAddress: loc.address } : (loc.address ?? {});
  const offers = [].concat(e.offers ?? []).filter(Boolean);
  const offer = offers[0] ?? {};
  const { low, high } = offerPrices(offers);
  const img = first(e.image);
  return {
    title: e.name,
    description: e.description,
    start: e.startDate,
    end: e.endDate,
    venue: loc.name,
    address: addr.streetAddress,
    city: addr.addressLocality,
    lat: loc.geo?.latitude, lon: loc.geo?.longitude,
    priceMin: low,
    priceMax: high,
    currency: offer.priceCurrency,
    free: e.isAccessibleForFree === true || e.isAccessibleForFree === 'true',
    imageUrl: typeof img === 'string' ? img : img?.url,
    url: e.url ? new URL(e.url, sourceUrl).href : sourceUrl,
    ticketUrl: offer.url,
    organizer: first(e.organizer)?.name,
    status: e.eventStatus,
    schemaType: [].concat(e['@type'] ?? [])[0],
  };
}
