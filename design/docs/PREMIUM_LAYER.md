# Premium layer — build spec

Ten features that sit on top of the base design. Each one is live in `prototype/index.html` unless marked "spec only", and each has acceptance criteria. Numbers are also in `tokens/tokens.json` under `motion`, `haptics` and `color_duskOverride`. Reference implementation: `source/premium.js`.

Ground rules for all ten:

- 120 Hz on ProMotion devices, no dropped frames on iPhone 12 and newer. Animate transforms and opacity; the two layout animations below (hero morph, wallet fan) must run through SwiftUI geometry matching, not manual frame changes.
- Reduce Motion: every feature has a stated fallback. Haptics stay on (they follow the system haptics setting, not Reduce Motion).
- Nothing here may lower text contrast below AA or shrink a touch target below 44 pt.

## 1. Tear-off stub

**What happens.** When a right swipe commits, the ticket separates at the perforation. The image half exits right as before. The stub (title, date, venue, price) drops 14 pt, tilts −5°, then flies to the centre of the Mani plāni tab icon, shrinking to 12 % over 0.64 s. On arrival the tab icon scales to 1.4 and back in 0.34 s and the badge count increments at that moment, not earlier.

**Build.** The stub is the real view, not an image: lift it into an overlay above the tab bar with `matchedGeometryEffect` or a snapshot taken at commit. Curve `(0.5, 0, 0.3, 1)`. Perforation edge of the flying stub is dashed.

**Haptics.** `tear.ahap` at commit, `.rigid` impact (0.6) on landing.

**Accept.** Stub content is identical to the card's; the count changes on landing; a second swipe during the flight is not blocked; with Reduce Motion the card cross-fades and only the badge updates.

`stub_tear.json` is a Lottie reference of the moment for marketing and onboarding; do not use it in the deck.

## 2. Ticket wallet

**What happens.** Mani plāni gets a third view, Maks. Saved events are stacked tickets, each 148 pt tall and overlapping by 88 pt so a 60 pt title strip shows. The soonest event is at the front, fully visible. Tapping the stack fans it out (gap 10 pt, spring response 0.4, damping 0.72); tapping a ticket in the fanned state opens it with the hero transition; "Sakļaut maku" stacks it again.

**Ticket.** Background = the poster's dominant colour, text = ink or cream, whichever reaches 4.5:1. Title strip, dashed divider, thumbnail, date and time, venue, price. Status is a rotated outline stamp: heart for Interesē, "EJU" with a tick for Plānoju iet, "ATCELTS" with ✕ for cancelled. When a ticket changes to Plānoju iet while the wallet is visible, play `stamp_ink.json` once over the stamp.

**Accept.** 30 tickets scroll at full frame rate; filter chips (Visi / Interesē / Plānoju iet) apply; VoiceOver reads "title, date, status" per ticket; the chosen view (Kalendārs, Saraksts, Maks) is remembered.

## 3. Poster-driven colour

**What happens.** Each event carries one accent extracted from its image. It is used in three places only: a blurred aura behind the deck card (55 % opacity, blur 28), a top-to-transparent wash on the detail content (18 % → 0 over 220 pt), and the wallet and share ticket backgrounds.

**Build.** Extract on the server at ingest (store `image.dominant_color` and `image.accent_color`), not on device. Clamp saturation to 85 % and lightness to 35–70 % so the aura never turns grey or neon.

**Accept.** Buttons, pills and text never take the poster colour; the aura cross-fades over 0.3 s when the top card changes; dark mode uses the same accent at 40 % aura opacity.

## 4. Tilt and sheen

**What happens.** The top card responds to device tilt: up to 3° pitch and 3.5° roll, the poster shifts up to 5.6 pt against the frame at 1.04 scale, and a diagonal highlight slides across the image. During a drag the sheen follows the finger instead.

**Build.** `CMMotionManager.deviceMotion` at 60 Hz, low-pass filtered, only while Atklāt is on screen and the app is active. No permission prompt is needed for device motion. The prototype shows this with the mouse on desktop and with drag on touch; gyroscope is spec only.

**Accept.** Stops when the tab changes or Low Power Mode is on; off with Reduce Motion; no effect on the second card.

## 5. Shared-element hero

**What happens.** Opening an event from the deck or from any list thumbnail grows that image into the detail hero (0.46 s, curve `(0.2, 0.85, 0.25, 1)`, corner radius 24 → 0) while the rest of the detail fades in over 0.24 s. Closing reverses it back to the same card or row.

**Build.** iOS 18+: `.matchedTransitionSource` with `.navigationTransition(.zoom)`. Earlier: `matchedGeometryEffect` in a custom container. The poster keeps aspect-fit throughout, so it never stretches.

**Accept.** Interruptible with the back-swipe gesture; the source card is hidden during the transition; returns to the exact scroll offset. The prototype implements open only; the reverse is spec only.

## 6. Designed haptics

| Moment | Pattern |
|---|---|
| Card crosses ±96 pt while dragging | `threshold_tick.ahap` (selection tick), each crossing |
| Right swipe commits | `tear.ahap`: sharp tick, 0.12 s rip, soft thud |
| Stub lands on the tab | `.rigid`, 0.6 |
| Interesē from a button | `stamp_interested.ahap` |
| Plānoju iet | `going_double.ahap`: two taps, second stronger |
| Left swipe commits | `.soft`, 0.5 |
| Wallet fans or stacks | `.light` |
| Undo | `.light` |
| Validation error | `UINotificationFeedbackGenerator(.error)` |

Prepare generators on touch-down. The prototype calls `navigator.vibrate`, which works on Android browsers only; iOS Safari ignores it.

## 7. Šovakar mode

**What happens.** From 17:00 to 04:00 (Europe/Riga) the light theme warms up: `color_duskOverride` in the tokens replaces canvas, card, borders and tints. Events starting tonight get a 3 pt brand ring and a soft glow on the deck card. Dark mode is unaffected.

**Build.** Switch on a timer and on foreground, cross-fade 0.6 s. Add a setting in Profils → Pieejamība to turn it off.

**Accept.** All dusk pairs stay AA (secondary text on dusk canvas is 6.8:1); the "Šovakar" pill is still present, so the glow is never the only signal.

## 8. Live Activity, Dynamic Island, widgets

Static design is on the canvas (K07) and in the prototype under Profils.

- **Live Activity** starts 3 hours before a Plānoju iet event with an exact time and ends 30 minutes after the start. Lock Screen: thumbnail, title, venue, start time, countdown, progress bar. Never started for events with unknown time.
- **Dynamic Island.** Compact: tick mark + countdown. Expanded: thumbnail, title, time, countdown, Maršruts and Biļetes buttons.
- **Widgets.** Small: next ticket on the poster colour. Medium: next two tickets. Both deep-link to the event. Empty state: "Te pagaidām ir brīvs!" with a link to Atklāt.

**Build.** ActivityKit with `Text(timerInterval:)` for the countdown, WidgetKit timeline refreshed when plans change. Cancelled or postponed events end the activity immediately with an updated final state.

## 9. Shareable ticket

**What happens.** Dalīties shows a 9:16 ticket: the poster, dashed perforation, title, date and time, venue, the wordmark, and the user's stamp (heart or EJU). "Dalīties kā biļeti" renders it at 1080×1920 and opens the system share sheet with the image and the event link; "Kopēt saiti" stays as the plain option.

**Build.** `ImageRenderer` on the same SwiftUI view. No QR code, no personal data, no other plans on the image.

## 10. Illustrated Lottie set

The 13 Lottie files in this package are geometric and code-generated. They have the right size, timing and placement, and they should be replaced by a commissioned set. `LOTTIE_ART_BRIEF.md` is the brief for the illustrator; file names and canvas sizes stay the same so the swap needs no code change.
