# LAIŽAM! SwiftUI rebuild — notes for the developer

## Status

- 16 Swift files, about 4,500 hand-written lines plus generated copy and demo data.
- **Not compiled.** Written without Xcode or a Swift toolchain. Every file passes a tree-sitter Swift syntax parse and a cross-check of copy keys and type names; nothing was type-checked, built or run. Budget time for compiler errors on first build, most likely in the places listed under "Check first".
- Requires Xcode 16+ (uses the iOS 18 zoom transition behind `#available`) and iOS 17+.

## Open and run

1. Open `LAIZAM.swiftpm` in Xcode (File › Open…). It is a Swift Playgrounds app package, so there is no `.xcodeproj`.
2. Wait for SwiftPM to resolve `lottie-spm`.
3. Set a development team in the package's app settings if you run on a device.
4. To move to a normal Xcode project: create an iOS App target, drag in `App`, `Core`, `UI`, `Screens`, `Resources`, add the Lottie package, and replace `Bundle.module` in `Core/Theme.swift` (`Res`) with `Bundle.main`.

## Structure

| Path | Contents |
|---|---|
| `Core/Models.swift` | Event model, filters, routes, `DateKit` (Europe/Riga, Monday first) |
| `Core/AppState.swift` | All state and rules: deck, filters, plans, undo, conflicts, stickers, date and price formatting |
| `Core/Theme.swift` | Colour tokens (light, dark, dusk), variable-font loader, haptics, resource lookup |
| `Core/Copy.swift`, `Core/DemoData.swift` | Generated from the prototype: 347 strings in LV/EN/RU, 16 DEMO events |
| `UI/Components.swift` | Wordmark, buttons, chips, pills, ticket card, rows, toast, Lottie player, confetti, EJU stamp, stickers |
| `Screens/` | Onboarding, RootView (tab bar and overlays), Discover (deck and filters), Explore, EventDetail, Plans, SubmitEvent, Profile |
| `Resources/` | Poster PNGs, 13 Lottie files, 4 `.ahap` patterns, Unbounded and Onest variable fonts with their OFL licences |

## Implemented

- Onboarding (7 steps), four tabs with a custom tab bar, per-tab `NavigationStack`.
- Swipe deck: 1:1 drag, 96 pt threshold with haptic tick, velocity commit, stamps, sheen, CoreMotion tilt, next-card spring, undo, buttons and VoiceOver custom actions for every swipe action.
- Tear-off stub flying into the Mani plāni tab, tab bump, confetti on landing.
- Poster colour aura and detail wash; Šovakar (dusk) palette 17:00–04:00 with a glow on tonight's events.
- Event detail with the status bar state machine, session picker, status menu, report, calendar-export preview, full-screen poster, MapKit preview.
- iOS 18 zoom transition from deck card, list thumbnails and wallet tickets (`zoomSource` / `zoomDestination`); plain push on iOS 17.
- Explore: search with diacritic and z/s folding, shelves, results list, MapKit map with counted pins, sort menu, category page.
- Mani plāni: month grid, list, ticket wallet with fan-out, conflict warnings, cancelled banner.
- Share ticket rendered to 1080×1920 with `ImageRenderer` and shared through `ShareLink`.
- Submit-event flow with inline validation and `PhotosPicker`; Mani iesniegumi.
- Profile, settings pages, stickers with unlock animation, EJU stamp slam, toast with undo.
- In-app language switch (LV/EN/RU), Dynamic Type through `UIFontMetrics`, Reduce Motion fallbacks.

## Simplified compared with the prototype

- State is in memory only. Nothing is persisted between launches.
- External links, directions and tickets open an explanatory sheet instead of `SFSafariViewController` / Maps.
- Calendar export, notifications and location show the rationale UI only; EventKit, `UNUserNotificationCenter` and CoreLocation are not called.
- Sounds: the prototype's synthesised sounds are not ported. `Sound.tick()` is a system-sound placeholder.
- Undo re-deals the card with the normal spring; it does not fly back from the side it left.
- Lottie files keep their light-theme colours in dark mode.
- Fonts are sized with `UIFontMetrics` at creation, so a Dynamic Type change applies on the next view update.
- The V2 "Laižam kopā?" and weekly-roundup concept screens were not rebuilt.

## Not included

- Live Activity, Dynamic Island and widgets. They need ActivityKit and WidgetKit extension targets, which a `.swiftpm` app cannot contain. `SurfacesView` is a static design reference only.
- API layer, account and sync, moderation backend.
- App icon (placeholder), launch screen, String Catalog, unit and UI tests.

## Check first

These are the spots most likely to need a fix on first build or first run:

1. `Package.swift` — the `AppleProductTypes` manifest and the Lottie version range.
2. `Core/Theme.swift` — variable-font registration and the `wght` variation descriptor; confirm Unbounded and Onest render in all weights, including with Dynamic Type.
3. `Screens/Discover.swift` › `SwipeCard.commit` — it assumes the stub frame reported through `FrameKey` already includes the drag offset. If the flying stub starts from the wrong place, offset the frame by the drag translation.
4. `Screens/RootView.swift` › `Overlays` — toast, flying stub and stamp positions depend on the `"root"` coordinate space and safe-area handling.
5. `UI/Components.swift` › `zoomSource` / `zoomDestination` — iOS 18 APIs behind `#available`.
6. `Screens/EventDetail.swift` › `ShareTicketSheet` — `ImageRenderer` output size and fonts.
7. `Screens/Plans.swift` › `calendar` — month maths around month boundaries and the 42-cell grid.
8. Long SwiftUI bodies may hit "unable to type-check this expression in reasonable time"; split the offending view if so.

All events, venues, organisers and links are invented DEMO content.
