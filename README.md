# LAIŽAM!

Event discovery for Latvia: swipe a deck of ticket cards, keep the ones you like in Mani plāni,
mark the ones you're going to. Native SwiftUI, iOS 17+.

| Path | What |
|---|---|
| `app/Laizam/` | App sources (`App`, `Core`, `UI`, `Screens`, `Resources`, `Assets.xcassets`) |
| `app/LaizamTests/` | Unit tests for the data rules (`design/docs/HANDOFF.md` §3) |
| `app/LaizamUITests/` | UI journeys; every step saves a real simulator screenshot |
| `app/project.yml` | XcodeGen spec — the Xcode project is generated on CI, never committed |
| `design/` | Designer hand-off: clickable prototype (source of truth), docs, tokens, copy, Lottie, haptics |
| `.github/workflows/ios-ci.yml` | Build + unit tests + UI tests on a macOS runner; screenshots artifact |

## Build loop (no Mac needed)

Push → `bash scripts/ci-wait.sh` prints compiler errors and the test summary →
`gh run download <id> -n screenshots` fetches the screens.

## UI-test launch arguments

`-uitest` skips the splash and enables `-onboarded NO`, `-lang lv|en|ru`, `-scheme light|dark`,
`-dusk auto|on|off`, `-seed plans`, `-tab discover|explore|plans|profile` (see `Core/LaunchConfig.swift`).

All events, venues, organisers and links are invented DEMO content.
