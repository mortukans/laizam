# Decision log

Decisions the brief left open (section 26), plus every assumption made along the way. "Changes to defined decisions" are listed separately at the end as recommendations; nothing in the brief's defined list was changed.

## The ten open choices

| # | Question | Decision | Why |
|---|---|---|---|
| 1 | Card layout A or B | **B**, turned into a ticket: image on top, perforation, info stub below | Text never sits on the poster (brief 15.8), AA contrast is guaranteed regardless of image, and the stub makes missing data ("Laiks nav norādīts") readable instead of hidden in a gradient. Layout A is not built. |
| 2 | Visual identity | **A · Electric Weekend** main, **C · Fresh Local** reserve, B rejected as main | Best card legibility and poster compatibility; works for a concert, a children's morning and a hike alike; matches the request for a bright, light base. B's ideas live on in A's dark mode. All three are switchable in the prototype. |
| 3 | Merge timing and budget in onboarding | **Merged** into one optional step | Keeps onboarding at 5 decisions + 2 confirmations; both are ranking signals, not filters. |
| 4 | Map in V1 or V1.1 | **V1.1** | Depends on reliable coordinates; list view covers V1. Fully designed and prototyped. |
| 5 | Detail as full screen or sheet | **Full-screen push** | Long content, sticky action bar and a clean back stack; a sheet would nest sheets (session picker, report). |
| 6 | Plans start view | **Month grid**, list one tap away; the choice is remembered | The grid answers "when am I free"; today is preselected so the agenda is visible immediately. |
| 7 | Add event from Profile or global "+" | **Profile + CTA at the end of Izpētīt** | A global "+" would compete with the swipe actions and suggests a creator app. |
| 8 | Unknown time without implying all-day | Italic muted "Laiks nav norādīts" on cards; separate agenda group "Laiks vēl nav norādīts" with a clock icon; calendar export refuses all-day and offers a dated reminder | Three different treatments for `date_only`/`tba`, `all_day` and `exact`. |
| 9 | Long poster text vs card metadata | Poster is aspect-fitted on a fill of its own colour, never cropped, never overlaid; tap on detail opens it full screen | Posters keep their own typography intact; app metadata lives on the stub. Thumbnails (84 pt) may crop around the focus point. |
| 10 | Source attribution | Always-visible "Informācijas avots" row on detail with domain, verification date and external-link icon | Not hidden in a menu; "Pārbaudes datums nav zināms" when there is no timestamp. |

## Further assumptions

1. **Brand idea.** The caron on "ž" is drawn as a tick. It is the logo accent, the app icon, the splash animation and the "Plānoju iet" confirmation. Wordmark is lowercase "laižam!"; running text uses "LAIŽAM!".
2. **Two status colours.** Mandarin = Interesē, violet = Plānoju iet. Violet appears nowhere else, so a violet element always means a commitment. Each status also has its own icon and shape.
3. **Button label colour.** Labels on mandarin are dark ink (5.7:1), not white (about 3:1, which fails AA).
4. **"Bezmaksas" is strict.** Unknown-price events are included only under price caps and only while the checkbox is on.
5. **Saved events never re-enter the deck**, so there is no "already saved" card state in Atklāt. The state exists in Izpētīt rows, shelves and detail.
6. **Skip has no toast.** Undo is always visible in the action row; a toast after every left swipe would be noise.
7. **Toasts come from the top** so they never cover the swipe actions or sticky bars.
8. **Tapping a session row in detail marks "Plānoju iet" for that session** directly; choosing a time is an explicit commitment.
9. **Map clustering** merges cities closer than about 10 % of the map width (Rīga, Jūrmala, Jelgava, Sigulda form one cluster at country zoom).
10. **Date picking** in filters: presets plus a 14-day strip for a single date. A free date range uses the native range picker and is specified but not prototyped.
11. **Notification permission** is requested only when the user turns on the first notification toggle, after an in-app rationale.
12. **Account.** Guest mode is the only working mode. Apple sign-in is shown disabled and labelled V1.1; nothing promises sync.
13. **Submission** is labelled "Organizatoru pilots · V1.1". No review deadline is promised anywhere.
14. **"Vietas ierobežotas"** appears only when the data flags it (one DEMO event).
15. **Fonts.** Unbounded (display) and Onest (text): both OFL, both cover Latvian diacritics and Cyrillic. Direction C uses Lora for headings.
16. **DEMO marking.** Every poster carries a "DEMO" tag, the app chrome carries a "DEMO" tab, source rows read "example.com · DEMO avots", and event data has `is_demo: true`. Posters are original geometric illustrations made for this prototype; no third-party images are used.
17. **Demo dates are relative to today** so "Šodien", "Šonedēļ" and "Nākamnedēļ" always have content.

## Recommendations that would change the brief (not applied)

- RU tab label "Открыть" reads as "Open"; consider "Афиша" or "Лента" after native review.
- Consider dropping the "Skip has an overlay stamp" requirement to a lighter treatment in user testing if the "IZLAIST" stamp feels judgmental; it is implemented as specified.

## Premium layer (added 6 Dec)

18. **Swipe right = tear, not burst.** The stub flying into Mani plāni replaces the heart burst on swipe; running both was too busy. The burst stays for Interesē from buttons.
19. **Maks is a third Plans view**, not a replacement for the calendar; the calendar stays the default.
20. **Poster colour is decorative only** (aura, detail wash, wallet and share tickets). Buttons, pills and text keep token colours so contrast is guaranteed.
21. **Šovakar mode runs 17:00–04:00** over the light theme only and can be turned off. The glow never replaces the "Šovakar" pill.
22. **Live Activity only for Plānoju iet events with an exact time**, starting 3 hours before.
23. **Share image carries no QR code and no other plans.**
24. **Gyroscope tilt and the reverse hero transition are specified but not prototyped** (a browser sandbox cannot read device motion).
