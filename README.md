# Patrol 🌊📍

A glance at your wrist or your Lock Screen tells you whether it's time to go.

Wave height, period, and wind, live from offshore buoys, for the buoys you pick.

Built for watchOS 26, iOS, and macOS (the iPhone and Mac apps themselves target the 27 releases).

## What's in it

- **Watch app**: live wind and wave pages for a buoy, with a buoy picker.
- **Complications and widgets**: accessory widgets on the watch face, Lock Screen and Home Screen (small and medium) widgets on iPhone. Each widget shows the buoy you choose for it, or follows your default buoy.
- **iPhone, iPad and Mac app**: a map of every available buoy; select one for its current conditions in a sheet on iPhone, or a side panel on iPad and Mac; pull to refresh.
- **Siri and Shortcuts**: "Patrol surf", "How is the surf at ‹buoy› in Patrol", and "Switch Patrol to ‹buoy›".
- **Siri AI on the Mac**: ask about a buoy, compare several, or ask about the one on screen; open and search buoys by voice or from Spotlight. Asking uses Apple's developer preview, so it needs macOS 27.3 and a development build.

## Architecture

The apps do not read the buoys themselves. They ask our Server for conditions through a thin plugin, and every surface asks the coordinator, which reads what it wrote to the shared cache.

```mermaid
flowchart TD
    A["Source plugin<br/>(our Server)"] --> B["ConditionsCoordinator<br/>fetch, freshness policy, background downloads"]
    B --> C["Cache<br/>shared App Group storage"]
    C --> D1["Watch app"]
    C --> D2["Watch complications"]
    C --> D3["iPhone, iPad and Mac app"]
    C --> D4["iPhone widgets"]
    C --> D5["Siri and Shortcuts"]
```

The Server reads each buoy source on its own interval, keeps the latest observation per buoy in a Redis cache, composes it into the surf conditions the apps show, and serves them over two endpoints: `GET /places` lists the buoys and `GET /conditions` answers for the places you ask for. It runs on Fly.io behind Cloudflare, which caches the answers.

```mermaid
flowchart LR
    S1["Puertos del Estado<br/>(Spanish buoys)"] --> R["Refresher<br/>per source, on an interval"]
    S2["DMI<br/>(Danish wave model)"] --> R
    R --> K["Observation cache<br/>Redis"]
    K --> M["Composition<br/>into surf conditions"]
    M --> API["API<br/>/places and /conditions"]
    API --> P["App plugin"]
```

## Data

The readings come from:

- **Puertos del Estado**, the Spanish port authority's oceanographic network (Portus), for the buoys off Spain.
- **DMI**, the Danish Meteorological Institute: the wave model's forecasts for the Danish west coast (model output, not buoy readings), from [DMI's open data](https://www.dmi.dk/friedata/dokumentation/terms-of-use), published under [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/). Patrol converts and rounds the values for display.

## Repository layout

- `Core/`: Swift package with the shared logic and no UI: domain types, the plugin protocol, cache, the Server-backed plugin, the coordinator, and reusable surf views.
- `Patrol/`: the iOS and iPadOS app, which hosts the Watch app and the iOS widget extension. Its map code is shared with the Mac app.
- `PatrolMac/`: the macOS app, which compiles `Patrol/` too and adds what differs from iOS.
- `PatrolWatchApp/`: the watchOS app.
- `PatrolWidget/`: the WidgetKit extension, built for both watchOS and iOS.
- `PatrolIntents/`: Siri and Shortcuts intents, built into both apps.
- `PatrolPlaces/`: the buoy picker's entity, shared by all targets.
- `Server/`: Swift package with the Hummingbird backend: the source adapters that parse each buoy source, the Redis observation cache and its refresher, the composition into surf conditions, and the API.
- `scripts/`: git hooks, the generator for the app's bundled buoy list, and the script that stamps each app build with its number and commit.

### Source folders by target

| Folder | iOS | Mac | Watch | Widgets |
|---|:-:|:-:|:-:|:-:|
| `Patrol/` | ● | ◐ | | |
| `PatrolMac/` | | ● | | |
| `PatrolPlaces/` | ● | ● | ● | ● |
| `PatrolIntents/` | ● | | ● | |
| `PatrolWatchApp/` | | | ● | |
| `PatrolWidget/` | | | | ● |

The columns are the Xcode targets `Patrol` (iOS), `Patrol Mac` and `Patrol Watch App`. Widgets stands for two targets built from the same folders: `PatrolWidgetExtension` (watchOS) and `PatrolWidgetIOSExtension` (iOS).

● whole folder, ◐ all but `PatrolApp.swift`, `Modules/PlaceConditionsPresentation.swift`, `Modules/PlaceNavigator.swift` and `Modules/PlacesModel+PlaceList.swift`, which are iOS-only or for which `PatrolMac/` has its own definitions. `Info.plist` and entitlements files are left out of this picture.

## Development

Build and test the packages from the repository root:

```bash
make build         # build Core
make test          # test Core
make server-build  # build Server
make server-test   # test Server
make server-test-linux # test Server on Linux, like CI
make server-image  # build the Server's container image
make server-deploy # deploy the Server to Fly.io
make server-places # regenerate the app's bundled buoy list from the Server
make install-hooks # once after cloning: format check before each commit
```

The app and widgets build from Xcode.

To run the Server locally, `cd Server && swift run Server`. It listens on `127.0.0.1:8080` and keeps its cache in memory; set `REDIS_URL` to use Redis, and `HOST` and `PORT` to change where it listens. Deployment, Cloudflare and the origin secret are described in `CLAUDE.md`.

CI runs the Core tests on macOS and Linux, and the Server tests on Linux.

Code is formatted with Apple's [swift-format](https://github.com/apple/swift-format), bundled with Xcode. The pre-commit hook is the only format check, so run `make install-hooks` once after cloning; CI does not lint.
