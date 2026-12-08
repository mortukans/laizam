# LAIŽAM! — design review, round 1

Real screenshots from the native SwiftUI app (iOS 17+, iPhone simulator, 1206×2622 @3x),
captured automatically by UI tests from the actual build — no mockups. File names use the screen
codes from your `SCREEN_INVENTORY.md`. Base: your SwiftUI hand-off, compiled and running; the
HTML prototype was used as the reference for anything that differed.

All content is the 16 DEMO events from the hand-off. Clock in the status bar is the CI machine's.

## What to review

| Shot | Screen / state | Notes |
|---|---|---|
| B02 | Onboarding · welcome | Poster collage, "Sākt", "Kā tas darbojas?" |
| B03 | Onboarding · language | Applies instantly |
| B04 | Onboarding · places | Multi-select chips + search; location rationale banner (system prompt not wired yet) |
| B05 | Onboarding · interests | 15 tiles, 2 selected → counter on the button ("Turpināt · 2") |
| B08 | Onboarding · when + budget | One combined optional step |
| B10 | Onboarding · ready | Swipe tutorial (Lottie) |
| B11 | Onboarding · account soft gate | Guest primary; Apple sign-in disabled, labelled V1.1 |
| C01 | Atklāt · deck | Ticket card, quick chips, action row, tab bar |
| C01_after_onboarding | Deck after choosing Mūzika + Teātris | Ranking by interest overlap (festival first) |
| C05 / C05b | Interesē tapped | Stub tear-off flying to Mani plāni, toast, badge, "Pirmā biļete" sticker unlock |
| C06 | After Izlaist | Undo button becomes active |
| C10 / C10b | Filters sheet | Kad / Kur / Kategorija / Cena / Citi; sticky "Rādīt pasākumus: N" |
| C15 | Out of cards | Empty state + recovery actions |
| D01 / D01b | Izpētīt | Search, category chips, shelves |
| D02 | Search focus | Recent searches |
| D04 | Search "dzess" | Diacritic + z/s folding finds "Džeza vakars" |
| E01 / E01b / E01c | Event detail top → bottom | Hero, pills, facts, Kur map + Maršruts, Par pasākumu, Biļetes, Organizators, Informācijas avots, Ziņot par kļūdu, sticky Interesē |
| F01 / F01b | Mani plāni · Kalendārs | Month grid (ring = Interesē, dot = Plānoju iet), day agenda, cancelled banner |
| F02 | Mani plāni · Saraksts | Groups, overlap warning on two going events, "Laiks vēl nav norādīts" group |
| F08 | Mani plāni · empty | "Te pagaidām ir brīvs!" |
| K04 / K05 | Mani plāni · Maks | Wallet stacked / fanned |
| G01 | Pievienot pasākumu · intro | Entry from end of Izpētīt |
| H01–H01c | Profils | Counters, stickers 5/6, settings list, account (V1.1) |
| J04 / J05 | Dark mode | Atklāt, Mani plāni list |
| J06 / J07 | EN / RU | Atklāt + Mani plāni (event content stays in its original language, by design) |
| K01 | Šovakar dusk palette | Forced on (normally 17:00–04:00) |

## Implemented beyond the static screens (not visible in a screenshot)

Swipe drag with 96 pt threshold + stamps + haptic tick, velocity commit, undo, tilt/sheen
(CoreMotion), designed haptics (.ahap), iOS 18 zoom transition card → detail, EJU stamp + confetti
on "Plānoju iet", session picker for multi-session events, status menu, share ticket image
(1080×1920), VoiceOver custom actions on the card, Reduce Motion fallbacks, Dynamic Type.
Settings, onboarding answers and plans persist across launches. "Maršruts" opens Apple Maps.

## Simplified / not yet built — please advise if any of these block v1

- **Biļetes / source links** open an explanatory sheet (DEMO events have no real URLs).
- **Calendar export, notifications, location** show the rationale UI only; system prompts not wired (V1.1 per your scope).
- **Map view** in Izpētīt is present (V1.1 in your scope).
- **Lottie** files are your geometric placeholders and keep light colours in dark mode.
- **Sounds** are a system-tick placeholder.
- **Live Activity / widgets** not built (need extension targets; V1.1+).
- **Undo** re-deals the card with a spring rather than flying back from its exit side.
- **App icon** = your `app-icon.svg` rendered at 1024.
- No backend: all data is the DEMO set.

## Things I'd like your eye on

1. Card stub text size at 1206 px wide (C01) — title is Unbounded 700; does it feel too heavy vs the prototype?
2. Tab bar: selected tab uses a mandarin capsule behind the icon — matches prototype, confirm.
3. Detail (E01): poster fills full width with no side margin; prototype hero had rounded corners collapsing to 0 — confirm final.
4. RU (J07): long labels ("Пропустить", "Интересно") fit, but tightly.
