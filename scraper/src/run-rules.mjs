/**
 * Why a source that answered without an error still counts as broken tonight, or null.
 * It had events in the previous feed and now lists none: the page layout has most likely changed.
 */
export function silentReason(id, raws, previous) {
  return !raws.length && previous.some((p) => p.source?.id === id) ? 'page loaded but no events found (layout changed?)' : null;
}
