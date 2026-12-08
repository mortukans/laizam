# Lottie art brief (for an illustrator / motion designer)

Goal: replace the 13 geometric placeholder animations with one hand-drawn set by a single author. Keep file names, canvas sizes, durations and loop behaviour, so the developer only swaps files.

## Style

- One recurring character: a ticket with the tick mark as its face or gesture. Curious, quick, a bit cheeky. No mascots with eyes on every screen; the ticket appears where something happens to the user's plans.
- Line: 6 px at 240 px canvas, round caps, slightly uneven hand-drawn contour. Flat fills, no gradients, no textures that fail in Lottie.
- Palette from the tokens only: ink `#1A1333`, mandarin `#FF5A1F`, violet `#5B3DF5`, sun `#FFD23F`, card `#FFFFFF`, line `#EADFCF`. Violet only where the meaning is "Plānoju iet".
- Name every fill and stroke by role (`brand`, `ink`, `go`, `sun`, `card`, `line`, `ink2`) so dark mode can recolour them at runtime.
- Motion: 60 fps, snappy ease-out with one overshoot, no linear moves. Loops must be seamless.
- Technical: shape layers only, no images, no expressions, no effects, no masks with feather, no merge paths. Under 60 KB per file. Test in lottie-ios.

## Files

| File | Canvas | Length | Loop | Scene |
|---|---|---|---|---|
| `logo_tick` | 200×200 | 1.0 s | no | The tick draws itself, the dot lands |
| `like_burst` | 240×240 | 0.75 s | no | Heart pops, short rays |
| `skip_x` | 160×160 | 0.5 s | no | Light ✕, no drama |
| `going_check` | 240×240 | 0.83 s | no | Violet stamp with tick, a few sparks |
| `stamp_ink` | 200×200 | 0.67 s | no | "EJU" stamp presses onto a ticket, ink splash |
| `stub_tear` | 240×220 | 1.0 s | no | Stub tears along the perforation and drops |
| `swipe_hint` | 240×160 | 2.5 s | yes | Ticket leans right (heart), then left (✕) |
| `empty_calendar` | 280×220 | 2 s | yes | Ticket character peeks over an empty calendar |
| `out_of_cards` | 280×220 | 2 s | yes | Fan of tickets, the character fans itself |
| `offline` | 240×200 | 1.5 s | yes | Cloud with a slash, the character holds an unplugged cable |
| `loader_tick` | 160×80 | 1 s | yes | Three ticks bounce in sequence |
| `submit_success` | 280×220 | 1.2 s | no | Ticket flies up into an envelope or stamp |
| `pin_drop` | 120×140 | 0.67 s | no | Map pin drops and settles |

Each animation needs a strong last frame (and a strong middle frame for loops): that still is what Reduce Motion users see.
