# State matrix

P = implemented in the prototype, C = also an artboard on the design canvas (artboard code in brackets).

| State | Where | UI and recovery | Status |
|---|---|---|---|
| First load | Atklāt | Skeleton ticket of the final size + `loader_tick` | P, C (C16) |
| Slow network | Atklāt, Izpētīt | Skeleton up to 8 s, then the offline state with "Mēģināt vēlreiz" | spec (timeout not simulated) |
| Offline | Atklāt, Izpētīt search | Banner "Bezsaistē · rādām saglabāto", `offline` animation, retry, "Skatīt Mani plāni"; plans stay readable | P, C (C17) |
| No events for city/date | Atklāt | "Šai izvēlei nekā nav" + Rādīt arī tuvākās pilsētas / Jebkurš datums / Skatīt visu Latviju / Atiestatīt filtri | P, C (C14) |
| No events in category | Category page, Izpētīt | Inline message + reset | P |
| Out of cards | Atklāt | "Tu esi visu apskatījis!" + Mainīt filtrus / Skatīt Mani plāni / Skatīt visu Latviju | P, C (C15) |
| Image fetch failed | Feed | Event is not in the public feed; admin placeholder is out of scope | rule only |
| Deleted event | Deep link | "Pasākums vairs nav pieejams" + back to Atklāt | spec |
| Cancelled event | Detail, plans | Red pill + banner with source; saved → banner in Mani plāni; never in deck | P, C (E09, F13) |
| Postponed event | Card, detail | Yellow pill; banner with new and old date | P, C (E10) |
| Time unknown | Card, detail, agenda, export | "Laiks nav norādīts"; separate agenda group; export never all-day | P, C (E07, F11, F12) |
| Price unknown | Card, list, filters, sort | "Cena nav norādīta" outline pill; last in "Lētākie"; own checkbox in filters | P, C (E08, D04) |
| Location denied | Onboarding, Manas vietas | Info banner; manual city works fully | P, C (B07) |
| Notifications denied | Profils → Paziņojumi | Toggle stays off; note with "open Settings" | spec (grant path prototyped, C H06) |
| Sign-in cancelled | Profils | Stay in guest mode, nothing lost | P (demo toggle) |
| Duplicate save | Any | No second entry; toast "Jau saglabāts" | P |
| Multi-date, no session | Detail | Session picker before "Plānoju iet" | P, C (E06) |
| Long content | Card, detail | 2-line clamp on card; full title and "Lasīt vairāk" on detail | P, C (C02, E01) |
| Form validation | Submission | Inline error with icon, red 2.5 pt border, focus on first error | P, C (G13) |
| Image missing | Submission | Step blocked, explanation shown, submit disabled | P, C (G06) |
| Upload failed | Submission | Draft kept, retry | spec ("Saglabāt melnrakstu" prototyped) |
| Submission pending / needs changes / rejected / published | Mani iesniegumi | Status pill + reason + Rediģēt | P, C (G14) |
| Session unavailable | Session picker | Row disabled with reason, other sessions selectable | spec |
| URL unavailable | Detail | "Oficiālā saite pašlaik nav pieejama" + Ziņot par kļūdu | spec |
| Possible / certain time overlap | Mani plāni | Yellow pill on both rows; never blocks | P, C (F06) |
| Large font | Everywhere | ×1.3 verified; action pills stack; everything scrolls | P, C (J03) |
| Dark mode | Everywhere | Full token set | P, C (J04, J05) |
| Reduce Motion | Everywhere | Fades; Lottie static | P |

"spec" rows are described here and in HANDOFF.md but are not simulated in the prototype.
