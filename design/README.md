# LAIŽAM! — design handoff package

Start with `prototype/index.html` (open in a browser; "PLŪSMAS" opens the flow launcher on a phone, the panel is always visible on desktop). Then read `docs/HANDOFF.md`.

- `docs/HANDOFF.md` — navigation, data rules, screens, motion, Lottie, responsive, accessibility, localisation, scope
- `docs/PREMIUM_LAYER.md` — the ten premium features with numbers and acceptance criteria
- `docs/GAME_FEEL.md` — game-feel animations, particles, sounds and stickers
- `docs/LOTTIE_ART_BRIEF.md` — brief for commissioning the illustrated animation set
- `docs/DECISION_LOG.md` — every UX decision and assumption
- `docs/STATE_MATRIX.md` — empty, loading, error and edge states
- `docs/SCREEN_INVENTORY.md` — coverage against the brief's checklist, including what was not produced
- `tokens/` — `tokens.json`, `LaizamTheme.swift`
- `lottie/` — 13 animations (geometric placeholders with final timing)
- `haptics/` — 4 Core Haptics patterns
- `copy/` — LV / EN / RU strings (RU is a draft)
- `data/demo-events.json`, `assets/` — DEMO content and icons
- `source/` — prototype source for reference (`screens.js` = screens, `app.js` = logic, `styles.css` = tokens and components)

All events, organisers, venues, addresses and links are invented DEMO content. Posters are original illustrations made for this prototype. Fonts: Unbounded and Onest (SIL OFL), loaded from Google Fonts; bundle the TTF files in the app.

Verified: the 10 required flows were run end to end in headless Chrome (33 assertions, no console errors) at 1280 px and at a 390 px touch viewport. Not verified: the `.ahap` files on a device, Lottie files in lottie-ios, the canvas artboards inside the design editor, real devices.
