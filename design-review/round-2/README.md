# LAIŽAM! — design review, round 2

54 real screenshots from the app (iOS 26 simulator, iPhone 17 Pro, 1206×2622 @3x; J01 shots on an
iPhone SE 3rd gen, 375 pt). Same naming as round 1. This build is also on TestFlight (1.0.0, build 1).

## Your 8 fixes

| # | Fix | Where to check | Status |
|---|---|---|---|
| 1 | Interest tile labels never break mid-word (single words shrink, multi-word wrap to 2 lines) | B05 ("Meistarklases" whole) | Done |
| 2 | Keyboard covers the tab bar | D02, D04 | Done |
| 3 | Sticker unlock ~0.7 s after the stub lands; surface.card, 3 pt ink border, shadow, 30 % scrim | C05b | Done |
| 4 | Overlap warning on its own full-width line, max 2 lines, never truncated | F01b, F02, J05 | Done |
| 5 | Location banner hidden in v1 (feature flag, returns in V1.1 with the button + sheet) | B04 | Done |
| 6 | Detail bar: transparent over the hero, solid canvas bar with inline title after 250 pt | E01c | Done, see note A |
| 7 | `.link` button style, 0 padding: "Lasīt vairāk" and "Ziņot par kļūdu" flush with the text column | E01b, E01c | Done |
| 8 | Detail always covers the tab bar (tab bar now lives on each tab's root screen) | E01, E06, E09, E10 | Done |

Your four answers applied: Unbounded 700 kept; capsule kept; full-bleed hero kept; `ViewThatFits`
on Izlaist / Interesē (icon + label, label-only fallback; RU words unchanged — J07, J03).

## "Simplified" decisions applied

- Lottie recoloured in dark mode via `ColorValueProvider` on `**.ink / ink2 / card / line` → F08_…_dark_lottie, C15_…_dark_lottie.
- Biļetes / Informācijas avots: open the event's real URL in `SFSafariViewController`; the explanatory sheet stays only as the DEMO fallback (no DEMO event has a URL).
- Saraksts / Karte switch hidden behind a flag (map stays built).
- No sounds in v1 (placeholder tick removed).

## Polish

`mappin` header icon (C01); wallet thumbnails crop from the top (K05, J01b); `infoTint` fill behind
the detail map while tiles load (E01b).

## Retakes and new coverage

| Shot | What |
|---|---|
| F02 | List view (now genuinely the list, opened directly) |
| K01 | Šovakar with Džeza vakars on top — brand ring + glow, "Šovakar" pill still present |
| E06 | Session picker, "Trīs māsas un jūra" |
| E09 / E10 | Cancelled detail (red banner, "Noņemt no plāniem") / postponed detail (new + old date) |
| E_EJU_* | Plānoju iet: mid-animation frame and after (see note B) |
| G13 / G06 | Submit validation errors / image required |
| F08 / C15 `_dark_lottie` | Lottie empty states in dark mode after recolour |
| J03 / J03b | Dynamic Type XL on C01 and E01 |
| J01 / J01b | 375 pt: Atklāt and fanned wallet |
| C05_reduce_motion* | Reduce Motion: no stub flight, card cross-fades, badge updates |

## Notes

- **A.** The solid detail bar uses the system navigation bar with your canvas colour. It shows the system hairline rather than an exact 1.5 pt border. If the exact border matters, I'll replace it with a custom bar.
- **B.** The EJU stamp is short (0.22 s slam). The "mid-animation" frame caught the confetti and toast, but the stamp is hard to see in a still. Please judge this one on the TestFlight build.
- Undo still re-deals the card with a spring (your "nice to have", `GAME_FEEL.md`). Not done yet.
