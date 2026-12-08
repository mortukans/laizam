# Game-feel layer

Added on top of the premium layer after the request for more animation and a game-like feel. Live in `prototype/index.html`; reference implementation in `source/juice.js`. This reverses the earlier "no confetti" rule: particles are used, but only at the five moments listed.

| Moment | What happens |
|---|---|
| Drag crosses ±96 pt | The stamp slams in from 1.9× scale (0.2 s) with a tick sound and haptic |
| Card leaves | Next card springs up with overshoot (0.5 s); the card behind rises from 0.84 scale |
| Undo | The card flies back in from the side it left (0.45 s) |
| Stub lands on the tab | 12 ticket-punch particles, tab icon and badge pop, "land" sound |
| Plānoju iet | "EJU" stamp hits the screen from 2.8× scale, 0.22 s screen shake, 26 particles, low thump |
| Tab change | Content rises 14 pt and fades in (0.3 s), rows stagger by 50 ms, tab icon pops |
| Chip, tile, toggle, day cell | Pop to 1.08× and settle (0.26 s) with a tick |
| Profile counters | Count up from 0 in 0.5 s |
| Deck finished | 30 particles rain from the top, win sound, once per visit |
| Sticker earned | Dark card with the sticker pops in the centre for 2.1 s, particles, four-note win sound |

**Stickers.** Six collectibles: Pirmā biļete (first save), Eju! (first Plānoju iet), Pētnieks (3 categories), Ceļotājs (2 cities), Naktsputns (a tonight event), Pilns maks (5 saved). No streaks, no timers, nothing can be lost. Shown in Profils with a count.

**Sounds.** Eight short synthesised cues in the prototype (tick, pop, whoosh, tear, land, stamp, undo, win). They are placeholders for real audio files. In the app they must follow the silent switch and the Profils → Pieejamība → Skaņas toggle.

**Reduce Motion.** No particles, no slams, no shake, no stagger; state changes cross-fade. Sounds and haptics follow their own settings.
