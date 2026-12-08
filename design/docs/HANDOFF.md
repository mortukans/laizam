# LAIŽAM! — developer handoff (v1.0)

iOS-first. Direction A "Electric Weekend". All sizes in pt. Everything here is implemented in `prototype/index.html`; when this document and the prototype disagree, the prototype wins and the difference is a bug in this document.

**Read `PREMIUM_LAYER.md` next.** It specifies the ten premium features added on top of this base (tear-off stub, ticket wallet, poster colour, tilt, shared-element hero, haptics, Šovakar mode, Live Activity and widgets, shareable ticket, illustrated Lottie set). Where it changes something described here, it wins: swipe right no longer plays `like_burst` (the stub tear replaces it; `like_burst` is used for Interesē from buttons), Mani plāni has a third view (Maks), and the share sheet shows a ticket image.

## 1. What is in the package

| Folder | Contents |
|---|---|
| `prototype/index.html` | Self-contained clickable prototype (10 flows, 3 languages, light/dark, 375/393/430 widths, Dynamic Type XL, Reduce Motion). Needs internet only for Google Fonts and lottie-web. |
| `tokens/tokens.json` | Colour (light + dark), type, spacing, radius, size, elevation, motion, Lottie registry. Directions B and C are included as alternates. |
| `tokens/LaizamTheme.swift` | The same tokens as SwiftUI constants. |
| `lottie/*.json` | 13 Lottie animations (shape layers only, 60 fps). |
| `haptics/*.ahap` | 4 Core Haptics patterns. |
| `copy/` | `copy-deck.json`, `copy-deck.csv`, and `lv/en/ru.lproj/Localizable.strings` (351 keys). |
| `data/demo-events.json` | 16 synthetic DEMO events in the presentation model from the brief. |
| `assets/` | 16 DEMO posters (SVG), 50 icons (SVG, 24 pt grid), tick mark and app icon. |
| `source/` | Prototype source split by concern (`screens.js` is the screen reference). |
| `docs/` | This file, `DECISION_LOG.md`, `STATE_MATRIX.md`, `SCREEN_INVENTORY.md`. |

## 2. Navigation

- Root: `TabView` with 4 tabs, labels always visible: Atklāt, Izpētīt, Mani plāni, Profils. Mani plāni shows a count badge (number of saved events).
- Each tab owns a `NavigationStack`. Event detail is pushed full screen on the current tab's stack (not a sheet), so Back returns to the exact card or scroll position.
- Sheets (`.presentationDetents([.large])` unless noted): filters, session picker (medium), status menu (medium), report, share (system share sheet in production), calendar export preview, sort, location rationale, notification rationale, delete confirmation, "how it works".
- Deck position, filters and Explore query survive tab switches (kept in app state, not view state).
- External links (tickets, source, directions) open in `SFSafariViewController` / Maps; closing returns to the same detail screen. External actions always carry the `ext` icon.
- Deep link `laizam://event/{id}` (and universal link) opens detail on the Atklāt stack, also from cold start. Deleted event: show "not available" state with a button back to Atklāt, never an empty page.
- First run: Splash (about 1.2 s, 0.3 s with Reduce Motion) → onboarding (7 steps, see section 4) → Atklāt. Returning users skip to Atklāt. Onboarding choices are persisted after every step.

## 3. Data fields the UI reads

Model exactly as in the brief (section 17). Additional UI state:

| Field | Values | Used for |
|---|---|---|
| `interest_status` | none / interested / going | Card removal from deck, heart state, calendar dot type, detail bottom bar |
| `selected_session_id` | null / id | Required before `going` when `sessions.count > 1` |
| `read_status` | unseen / viewed / skipped | Skipped events do not return in the same session |
| `event_status` | scheduled / postponed / cancelled / finished | Badges and banners; cancelled and finished never enter the deck |
| `time_precision` | exact / date_only / all_day / tba | `date_only` and `tba` render "Laiks nav norādīts" and are grouped separately in agendas; only `all_day` renders "Visu dienu" |
| `price.type` | free / fixed / from / range / unknown | `unknown` renders "Cena nav norādīta" and is never treated as 0 € |
| `image.usage_rights_verified` | bool | false means the event is not in the public feed |
| `geo` | lat/lon or null | null means list only, never a guessed pin |
| `last_verified_at` | timestamp or null | null renders "Pārbaudes datums nav zināms" |

Rules implemented in the prototype (`source/app.js`):

- Deck = events matching filters, minus skipped, minus saved, minus cancelled; sorted by interest overlap, then date.
- Price cap filters (10/20/50 €) compare `min_eur`; unknown-price events pass only if "Iekļaut arī pasākumus ar nenorādītu cenu" is on. "Tikai bezmaksas" is strict.
- Date ranges: week starts Monday; weekend = Saturday and Sunday of the current week; all computed from "now" in `Europe/Riga` (the prototype uses device time).
- Conflict warning only between two `going` events on the same day with exact start times: both end times known and overlapping → "Šie pasākumi pārklājas"; otherwise starts within 3 h → "Iespējama laika pārklāšanās". Never blocks.
- Search folds diacritics and z/s ("dzess" finds "Džezs", "liepaja" finds "Liepāja"). Production: server-side with the same folding.
- Undo of a swipe restores the card to the top of the deck and reverts the status it set.

## 4. Screens

Screen-by-screen markup is in `source/screens.js` (function per screen). Summary:

**Onboarding** — welcome (poster collage, "Sākt", "Kā tas darbojas?"), language, places (multi-select chips, search, optional location with rationale sheet before the system prompt, radius 5–100 km after grant, manual fallback after denial), interests (15 tiles, 0 allowed, "Rādīt visu"), when + budget (one combined optional step), ready (swipe tutorial Lottie), account soft gate (guest is primary; Apple sign-in shown disabled as V1.1).

**Atklāt** — header: wordmark, "place · when" (opens filters), filter button (filled when extra filters are active). Quick chips: Šodien, Rīt, Brīvdienās, Bezmaksas, Mūzika, Ar bērniem. Deck: current ticket + next ticket behind (scale 0.94, y +16). Action row: Undo (48), Izlaist (pill 58), Interesē (pill 58, primary), Details (48). At Dynamic Type XL the two pills stack full width and the round buttons move below.

**Ticket card (layout B)** — image area on top, never cropped: the poster is fitted (aspect-fit) on a fill of its own dominant colour (production: blurred copy of the image). Perforation line with two notches. Stub: title (2 lines max), date + time, venue · city, price pill + category pill. Badges on the image, top-left: Šovakar / Pārcelts / Vietas ierobežotas / age. Drag overlays: "INTERESĒ" stamp with heart (left, −10°) and "IZLAIST" stamp with ✕ (right, +10°); opacity = |dx| / 90.

**Filters sheet** — Kad (9 presets + 14-day strip for a single date), Kur, Kategorija, Cena (+ unknown-price checkbox), Citi (Ar bērniem, Ārā). Sticky footer "Rādīt pasākumus: N" with the real count; at 0 the label becomes "Nav atbilstošu pasākumu" and applying leads to the recovery state.

**Izpētīt** — search field, category chips, shelves (Šovakar, Bezmaksas, Ar bērniem, Nedēļas nogales idejas), "Neredzi savu pasākumu? Pievieno!". Search focus: suggested + recent searches. Results: filter chips (Kad, Kur, Kategorija, Cena), Saraksts/Karte segment, sort sheet (Tev piemērotākie, Drīzākie, Lētākie; Tuvākie disabled without location). Map: clustered pins with counts; tap pin → compact cards below; tap card → detail; banner for events without coordinates. Category page: sub-category chips, "Svaipo šīs kategorijas pasākumus", list.

**Event detail** — hero poster (tap → full-screen poster), back / share / heart over the hero, category and status pills, title (unlimited lines), banners (cancelled, postponed with the old date), facts (date + time, venue + address, price), session list (multi-session only), Kur (map + Maršruts), Par pasākumu (3 lines + Lasīt vairāk; "Oriģinālvalodā · LV" pill when the UI language differs), Biļetes (price, disclaimer, external button), Organizators, Informācijas avots (domain + verification date, always visible), Ziņot par kļūdu.

Bottom bar state machine:

| State | Bar |
|---|---|
| none | `Interesē` (primary, mandarin) |
| interested | heart button (opens status menu) + `Plānoju iet` (violet) |
| going | "Tu plāno iet" + date/time + `Mainīt` (opens status menu) |
| cancelled | "Pasākums atcelts" + `Noņemt no plāniem` if saved |

`Plānoju iet` on a multi-session event opens the session picker first. Status menu: Plānoju iet / Mainīt seansu / Atpakaļ uz Interesē / Pievienot kalendāram / Dalīties / Noņemt no plāniem (destructive colour, undo toast).

**Mani plāni** — Kalendārs / Saraksts segment; filter chips Visi / Interesē / Plānoju iet. Month grid: day cell 46 pt, today outlined, selected filled; hollow ring = Interesē, filled dot = Plānoju iet. Day agenda: timed events first, then group "Laiks vēl nav norādīts". List groups: Šodien, Rīt, Šonedēļ, Vēlāk. Cancelled saved events raise a red banner at the top that opens the event. Calendar export shows a preview; with unknown time it offers "Pievienot kā atgādinājumu ar datumu" or "Pagaidīt", never all-day.

**Pievienot pasākumu** — intro, 6 steps (basics, date/time, venue, price/tickets, image + rights, organiser), preview (Kartīte / Detaļas + edit chips), confirmation, Mani iesniegumi with statuses. Validation is inline on "Turpināt"; focus and scroll move to the first invalid field. Image and rights checkbox are mandatory; "Saglabāt melnrakstu" on every step.

**Profils** — guest header, two real counters, Manas intereses, Manas vietas, Paziņojumi (4 independent toggles; first toggle shows the rationale sheet, then the system prompt), Pievienot pasākumu, Mani iesniegumi, Valoda (applies instantly), Pieejamība, Privātums un dati (reset personalisation, delete data with confirmation), Palīdzība (FAQ + feedback). V2 concept entries are labelled "V2".

## 5. Motion

| Interaction | Spec |
|---|---|
| Card drag | 1:1 with finger on x, 0.25× on y, rotation 0.05° per pt |
| Commit | \|dx\| > 96 pt, or velocity > 600 pt/s (velocity rule is spec only; the prototype uses distance) → exit 0.28 s ease-in to ±520 pt, ±18° |
| Cancel | spring back, response 0.3, damping 0.7 |
| Interesē confirmed | `like_burst` at card centre + toast "Pievienots Mani plāni" + light impact haptic |
| Izlaist | no celebration; soft haptic only |
| Plānoju iet confirmed | `going_check` centred, success haptic |
| Toast | slides from the top, 4.2 s, "Atsaukt" where reversible |
| Push / sheet | system transitions |
| Reduce Motion | drag stays 1:1; exits become 0.15 s cross-fades; Lottie renders its last frame (loops render the middle frame); welcome collage is static |

No confetti. No animation longer than 1.2 s blocks input.

## 6. Lottie files

| File | Size | Duration | Playback | Where |
|---|---|---|---|---|
| `logo_tick` | 200×200 | 1.0 s | once | Splash |
| `like_burst` | 240×240 | 0.75 s | once | Swipe right / Interesē |
| `skip_x` | 160×160 | 0.5 s | once | Optional skip feedback (not used by default) |
| `going_check` | 240×240 | 0.83 s | once | Plānoju iet |
| `swipe_hint` | 240×160 | 2.5 s | loop | Onboarding "Gatavs" |
| `empty_calendar` | 280×220 | 2 s | loop | Mani plāni empty |
| `out_of_cards` | 280×220 | 2 s | loop | Deck finished |
| `offline` | 240×200 | 1.5 s | loop | Offline |
| `loader_tick` | 160×80 | 1 s | loop | Loading, pull to refresh |
| `submit_success` | 280×220 | 1.2 s | once | Submission sent |
| `pin_drop` | 120×140 | 0.67 s | once | Location rationale, map pin selection |

Fills and strokes are named by colour role (`brand`, `ink`, `go`, `sun`, `card`, `line`, `ink2`). For dark mode set them with lottie-ios `ColorValueProvider` on keypaths such as `**.ink.Color` → `text.primary`, `**.card.Color` → `surface.card`, `**.line.Color` → `border.subtle`. The files were rendered and checked in lottie-web 5.12 only; verify once in lottie-ios.

## 7. Responsive notes

- 375 pt: nothing is removed; the card image area absorbs the height loss. Minimum deck height 260 pt, below that the screen scrolls.
- 430 pt: content margins stay 20 pt (deck 16 pt); the card grows, text sizes do not.
- Interest tiles: 3 columns at all widths; switch to 2 columns at Dynamic Type XL and above (spec only, the prototype keeps 3).
- Long titles: 2 lines + ellipsis on cards and rows, unlimited on detail.
- RU and EN strings are 20–35 % longer; all buttons are full width or flexible, chips scroll horizontally.
- Android: bottom navigation bar, system back = pop, bottom sheets with Material detents, 48 dp targets, Google Maps for the map and directions, permission rationale before the system dialog (same copy).

## 8. Accessibility

- Contrast (light / dark): text.primary on canvas 16.7 / 17.7, text.secondary on canvas 6.3 / 9.3, label on brand 5.7 / 6.2, label on going 6.1 / 6.8, error on error tint 4.7 / 6.9, warning on warning tint 6.0 / 9.0.
- Every swipe action has a button. The card is one accessibility element: "title, date, time, venue, city, price"; custom actions "Interesē", "Izlaist", "Vairāk".
- Focus order: header → quick filters → card → actions → tab bar.
- Interesē vs Plānoju iet differ by icon (heart / check), shape (ring / dot), text and lightness, not hue alone.
- Dynamic Type: all text uses relative text styles (see `tokens.json` → `type.*.textStyle`); verified at ×1.3 in the prototype.
- Poster text is never the only source of date, time or price.
- Forms: visible labels, error text with icon, `aria-invalid` equivalent, focus moves to the first error; keyboard types: URL, e-mail, decimal.
- Toggles and checkboxes show a check mark in the on state.

## 9. Localisation

- LV is the source language. EN is complete. RU is a draft and needs a native review before release (marked in the RU strings file and in Profils → Valoda).
- UI language is independent of event content language; untranslated descriptions carry "Oriģinālvalodā · LV".
- Dates: LV "Sestdien, 12. decembrī", EN "Saturday, Dec 12", RU "Суббота, 12 декабря"; short form "12. dec." / "Dec 12" / "12 дек.". Use `Date.FormatStyle` with the app locale; LV weekday and month need the locative forms in `source/app.js` (`WD`, `MOL`).
- Plural-sensitive strings were written to avoid plural forms ("Rezultāti: 5", "Izvēlētas: 3"). `sessions` ("{n} seansi") needs a stringsdict for 1 / other in LV and RU.
- Open questions: EN name on the App Store ("LAIŽAM! — Let's Go"?), RU tab label "Открыть" vs "Афиша", city names in EN (Riga vs Rīga).

## 10. Scope split

- **V1**: onboarding, Atklāt with deck/undo/filters, detail, Izpētīt search + categories + list, Mani plāni calendar + list, Interesē vs Plānoju iet, share, external ticket link, guest mode, all empty/loading/error states, profile basics.
- **V1.1** (designed and prototyped): map view, calendar export, notifications, event submission + moderation statuses, account and sync.
- **V2** (concept screens only): "Laižam kopā?" shared plan with voting, weekly roundup. Sponsored placement and organiser dashboard are not designed.
