# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Patrol is a watchOS, iOS and iPadOS app that shows live surf and wind conditions for places: in the app, in WidgetKit widgets and complications, and by voice through Siri and Shortcuts. Conditions come from pluggable sources; more are expected, covering other places and publishing in other languages and formats — so how any one source represents its data is that plugin's business, documented in the plugin and pinned by its tests, not here.

## Workflow for New Features

When discussing a new thing (a feature, change, or non-trivial fix), follow this sequence rather than jumping straight to code:

1. **Basic plan** — a short back-and-forth with the user to sketch the approach and confirm scope/direction.
2. **GitHub issue** — file an issue capturing that basic plan. This is a snapshot of the initial understanding, not a living document — don't go back and update it as the detailed plan or implementation evolves.
3. **Detailed plan** — work out the concrete implementation plan in plan mode, and get the user's explicit sign-off (`ExitPlanMode`) before touching any code. Informal back-and-forth earlier in the conversation doesn't substitute for this step — if plan mode was entered and then exited (including auto-exit) before approval, re-enter it rather than treating the discussion so far as good enough. The plan stays in the session; the issue from step 2 doesn't need to be updated to reflect it.
4. **Branch** — create a feature branch for the work.
5. **PR** — implement on the branch and open a pull request that closes the issue. The PR description is where the detailed, as-built understanding gets written down. Before requesting review, pull the PR's base branch into the feature branch, so review and merge are based on current state rather than whatever was there when the branch was cut.

The reason for the strict ordering: work should be abortable at any stage and still leave one coherent artifact behind. Before the issue exists, aborting just drops the chat — that's fine, nothing was committed to yet. Once the issue exists, it's the recoverable checkpoint: the initial understanding is enough to pick the thread back up later, even if the detailed plan or a branch never materialized, which is exactly why the issue doesn't need to be kept in sync with later changes of mind. A branch with no PR isn't a coherent artifact, so don't leave one open without a PR.

This sequence applies even when a change looks small, obviously-scoped, or "trivial" — that self-judgment has repeatedly turned out wrong in practice and led to fixes landing straight on `main`. The only real exception is a literal typo or one-character fix; when in doubt, run the full sequence rather than deciding a change is too minor for it.

Every distinct piece of work gets its own issue, branch, and PR — never stack unrelated changes onto one branch/PR. If the conversation seems to move on to a new topic partway through, ask whether a new issue should be opened for it rather than folding it into the current one.

**Reviewing a PR**: fetch the base branch first, then check out the PR's branch (or open a worktree) so that any direct file reads — by you or a subagent — see the PR's actual content rather than whatever the working tree happened to have. Don't rely on `git diff` alone once files are being read by path.

## Code Style

Comments are treated as a code smell in this project. Prefer clear naming, extracted functions, and types that make constraints unrepresentable over prose explaining "why." If you feel the urge to write a comment — including for a non-obvious invariant, a fallback, or a tolerated failure — prefer writing a test that demonstrates the behavior instead: the test name carries the "why" and the assertion pins it down. This overrides the global CLAUDE.md's "comments are fine when the WHY is non-obvious" carve-out; for this project, treat that carve-out as effectively unused. It's fine to leave existing comments alone, but don't add new ones as a way to explain a design decision — put that explanation in the PR description or commit message instead.

Group assignment statements and call statements separately within a block, and separate each group with a single blank line. Reorder interleaved statements to form groups only when doing so doesn't change behavior — e.g. don't reorder across a dependency, where a call's effect feeds a later assignment or an assignment's value feeds a later call. For example, in an initializer, a call like `super.init()` is followed by a blank line before a run of property assignments.

## Repository Structure

The product is now called Patrol (GH-76). The project file is `Patrol.xcodeproj`, the five targets are `Patrol`, `Patrol Watch App`, `PatrolWidgetExtension`, `PatrolWidgetIOSExtension`, and `Patrol Mac`, and the synced folders and scheme filenames below have been renamed to match.

```
Core/            # Swift Package — shared logic, no UI
Patrol/          # iOS companion app target (hosts the Watch app and the iOS widget extension); its map
                 # code is also compiled into Patrol Mac
PatrolMac/       # macOS app target: its entry point and the few definitions that differ from iOS
PatrolWatchApp/  # watchOS target
PatrolWidget/    # WidgetKit extension source, shared by two Xcode targets:
                 #   PatrolWidgetExtension    (watchOS, embedded in the Watch App)
                 #   PatrolWidgetIOSExtension (iOS, embedded in the "Patrol" container app)
PatrolIntents/   # Siri / Shortcuts App Intents source, shared by two Xcode targets:
                 #   Patrol Watch App (watchOS)
                 #   Patrol           (iOS)
Server/          # Swift Package — Hummingbird backend-for-frontend; depends on Core's DomainTypes by path,
                 # so Hummingbird never enters the app builds. Its source layer (Observations plus one
                 # target per source) does not depend on Hummingbird either
PatrolPlaces/    # PlaceEntity (the place picker's AppEntity), shared by all five targets, because the
                 # widget configuration UI runs its query inside the widget extension
```

Each target that runs coordinator code defines its own `ConditionsCoordinator.shared` (`Patrol/`, `PatrolWatchApp/`, `PatrolWidget/` each have a `Conditions+…` file; `Patrol Mac` compiles `Patrol/` and so uses its), so code shared across targets names one thing and every process still has exactly one coordinator.

## Building and Testing

The Core package has its own test suite:

```bash
cd Core
swift build
swift test                                 # run all tests
swift test --filter ParserTests            # run a single test class
swift test --filter ParserTests/testWave   # run a single test
```

Every test runs offline: fetching lives behind `ConditionsPlugin`, which tests stub. Parser tests run against hardcoded fixtures; any that lean on system text or markup parsing can be sensitive to OS version differences.

The Server package is separate, builds on macOS and Linux, and has its own tests:

```bash
cd Server
swift test
swift run Server        # serves on localhost:8080; set REDIS_URL, HOST, PORT (see Server Source Layer)
```

`make server-test-linux` runs the Server tests in the `swift:6.2` container, the same image as CI's Linux job, so a compile error that only Linux's toolchain reports shows up before the push. It needs Docker (OrbStack works).

Build and run the apps and widgets from Xcode — there is no command-line target for the apps.

CI does not check formatting. The pre-commit hook does, on the staged Swift files, and `make install-hooks` installs it once after cloning.

## Architecture

### Core Package (dependency order)

- **DomainTypes** — `SurfEntry` (the clean model; every measurement is optional, so a source's gaps are representable and a missing value is never invented), `Place`, `Direction` and formatting extensions. Depends on nothing, and that is load-bearing: **no source's vocabulary may appear here** — not its language, not its labels, not its abbreviations, not its wire units. Sources are plural and multilingual by design, so each plugin maps its own vocabulary into these types behind its own boundary, and adding a plugin never edits `DomainTypes`. English is the app's first language, so rendering a `Cardinal` for display belongs here.
- **ConditionsPlugin** — `ConditionsPlugin` (a source of conditions) and `DeferredDownloadable` (opt-in: "my data is one plain download whose bytes decode standalone").
- **Cache** — `actor Cache` backed by App Group `UserDefaults` (`group.ink.codes.Patrol`), shared between app and widget. Methods are `throws` (not `async`) — actor isolation handles concurrency. Stores `SurfEntry` values keyed by `Place.id`, and the default place (one per device) as a bare id, because the plugin stays the source of truth for its display name. Per-place settings are one concrete `PlaceSettings` struct, not a generic per-consumer type, because the app's UI surface is fixed and known ahead of time.
- **PatrolServer** — the plugins the apps use: thin clients of our Server (`https://patrol.michaelnisi.com`) that parse nothing. `PatrolServer.plugins()` returns one plugin per source in the bundled place list, each with the source's id as its `id`, so the apps' `Place` values equal the Server's exactly and the coordinator's routing and its `placeMismatch` check need no mapping. The list of places is read synchronously by the widget and the coordinator, so it is bundled and refreshed, never awaited: `Places.generated.swift` is produced from `GET /places` by `make server-places`, and the apps replace it with the last list fetched from the Server, so a new or retired buoy needs no app release. The app carries no secret; Cloudflare adds the origin header.
- **Conditions** — `ConditionsCoordinator` plus the background `URLSession` machinery. Everything that isn't HTTP or parsing.
- **MockData** — Canned `SurfEntry` values for SwiftUI previews.

**Cache keys and session identifiers name what they store, not a source.** Cache keys are named for what they store (`ink.codes.Patrol.Cache.conditions`), the background session identifier is bundle-scoped, and `MockData` uses a `"mock"` plugin id rather than a real one. The single exception is `LegacySessionCleanup.sessionIdentifier`, which has to name the literal `"hyde.dk"` string an older build actually used in order to retire it, and which goes away with that file.

**Plugin responsibility** is exactly two things: HTTP (with a session handed to it) and mapping what came back into a `SurfEntry`; for `PatrolServer` that is decoding the Server's response, because parsing a source's own format is the Server's source adapters. Caching, freshness policy, place selection, background download scheduling and delivery, and widget timeline reloads all belong to the coordinator.

**Places are not strings.** `Place` splits three jobs a single `String` used to do at once: `name` is the label rendered in the UI and is free to change, `key` is the stable identity cached conditions are filed under, and `pluginID` is what routing keys on so two plugins covering the same spot stay distinct. A place may carry a `coordinate` (latitude and longitude in degrees, filled from the Server's stations), optional so places stored before it existed still decode. `Place.id` (`pluginID/key`) is the cache key. A plugin must vend every place it serves via `places`, each carrying that plugin's own `id`, and must return conditions for the place it was asked about — the coordinator checks, because an entry for the wrong place would be filed under a key nothing reads and every request would silently re-fetch forever.

### Data Flow

```
ConditionsCoordinator
  ├─ reads Cache first, subject to a FreshnessPolicy
  ├─ on miss: plugin.conditions(for:using:)  ── HTTP + parsing ──→ SurfEntry
  └─ writes through to Cache, then reloads widget timelines
                                      ↓
                              Cache (App Group UserDefaults)
                              → UI / Widget timeline

Deferred path (widget extensions only):
  scheduleDeferredRefresh(for: place) → background URLSession → DeferredDownloader
                                      ↓
                    plugin.decodeDeferred → Cache (same write-through)
```

Every coordinator call that fetches or reads takes a `Place`. The overloads without one resolve the default place (one per device, stored as the selected place) and delegate, so the Watch app and the Siri intents keep working on the default place while each widget passes its own.

### Container App

`Patrol/` uses `fileSystemSynchronizedGroups`, like the Watch App and widget targets — files dropped in the folder are picked up automatically, no manual pbxproj membership needed. The target is a real `application` product type (not the watch-only-companion stub it started as), declaring `INFOPLIST_KEY_WKCompanionAppBundleIdentifier` to pair with the Watch app.

The iOS app is a *driver* surface (see "Siri / Shortcuts" below): `PlacesMapView` is the root: a map with one pin per place that has a coordinate, under a card that is always on screen, as in Apple Maps: a system sheet at the leading edge on iPhone and iPad, which collapses to its search field and resizes to half and full height, and in iPhone landscape sits beside the map so the map stays visible. The card is `PlaceNavigator`, a search over the places by name. Choosing a place doesn't push: as in Maps, a second sheet, `PlaceCard`, is stacked over the search card with a place's conditions, fetched in the foreground through `ConditionsCoordinator`, and closed with its ✕. It is presented exactly while `PlacesModel.selection` is set, so a pin, a list row, a widget's link and ✕ all change one property, and a second pin swaps the card's content in place. A sheet can only be presented from the topmost one, so each stacked sheet is attached inside the sheet below it. The map's controls (`MapToolbar`: the compass and the Data Sources button) float at the trailing edge, in an overlay outside the part of the map that is shifted beside the landscape card, so they stay on screen; the button stacks `DataSourcesView` over whichever card is on top; `PlacesModel` takes a `Dependencies` struct, like the Watch's `SurfProvider`. Selecting a pin never changes the default place, so it never changes what Siri or an unconfigured widget reports. The Watch app's cache and the iPhone's are entirely separate, because App Groups only share storage between processes on the same device. `MockData` is preview-only, never a runtime fallback, so a screen can't show fabricated data as if it were live.

### Mac App

`Patrol Mac` is a native macOS target (not Mac Catalyst) with the same bundle id as the iOS app, so one App Store listing can cover both. It compiles `Patrol/` and `PatrolPlaces/` as they are, minus a membership exception set that leaves out the iOS entry point and the iOS-only definitions, and adds `PatrolMac/`. Where the platforms differ, each target defines the same name once, the way each defines `ConditionsCoordinator.shared`, so the shared views need no `#if`: `placeConditionsPresentation(model:isShowingDataSources:)` (on iOS the always-present `PlaceNavigator` in a sheet, with the place and Data Sources sheets stacked on it; on the Mac a `NavigationSplitView` as in Maps for Mac: `PlaceSidebar`, a list of the places whose selection is `PlacesModel.selection`, under a search field that `.searchable(placement: .sidebar)` puts at the top of the sidebar only while the sidebar holds no `NavigationStack`; and one card at a time beside the sidebar over the map, as in Maps: `PlaceConditionsPanel` while a place is selected, or `DataSourcesCard` while Data Sources is shown, so the Mac has no Data Sources sheet and opening one card clears the other. Both are a `MapCard`, a glass card built by hand because macOS has no leading sheet (`PresentationPlacement.leading` is unavailable there). Switching cards slides the old one down out of the window before the new one slides up, and the map's leading safe area is always padded by the card's width, whether a card is showing or not, so opening, closing and switching cards never moves the map and MapKit keeps its logo and legal link beside the card) and `PlacesModel.refreshPlaceList()` (iOS also updates Siri's place names through `PatrolShortcuts`; the Mac has no App Shortcuts). The Mac app is sandboxed with `network.client` and the `group.ink.codes.Patrol` App Group, and does not include `PatrolIntents/` or a widget; the macOS widget is #78.

`PatrolMac/Siri/` brings the Mac app to Siri AI through Apple's Siri AI Developer Preview, which works only in development-signed and internal TestFlight builds on macOS 27.3 or later. `GetConditionsIntent` is a tool intent that returns conditions for one, several or all places, and the place card and the sidebar are annotated with their `PlaceEntity`. `OpenPlaceIntent`, `OpenPlaceConditionsIntent` (for the results in Siri's answer) and `SearchPlacesIntent` use the `system` schemas and change `PlacesModel.live` and `PlaceSearch.shared` in `perform()`, because SwiftUI can't route an intent to a window on macOS; `PlaceIndex` keeps the places, never their conditions, in Spotlight. `GetConditionsIntent` is Mac-only on purpose: adding any tool intent to an app makes that app's App Shortcuts unavailable to Siri, so one in `PatrolIntents/` could cost the iPhone app its phrases.

### Watch App

`SurfProvider` is `@Observable` (Observation framework) and is injected into the view hierarchy via `.environment(SurfProvider.live)`. It uses a `Dependencies` struct for injection (swap `.live` for `.mock` in previews). `.live` is a thin wrapper over `ConditionsCoordinator.shared`; the coordinator owns the caching and the timeline reload.

The watch app's coordinator sets `deferredDownloads: nil` — it refreshes through `WKApplication` background tasks, not a background `URLSession`, so it creates no download session. The widget extension owns that path; the two meet in the shared `Cache`, never in memory.

### Widget Extension

The place is chosen per widget. `SurfPlaceConfigurationIntent` (a `WidgetConfigurationIntent`) has an optional `PlaceEntity` parameter edited in Edit Widget; empty means "follow the default place". The app (Watch app, iOS app, Siri) keeps one default place per device and widgets are independent of it.

A finished background download is written straight through to the `Cache` by `DeferredDownloader`, so nothing is handed over in memory and the result survives the extension process being relaunched. The widget registers for `onBackgroundURLSessionEvents` matching `DeferredDownloadConfiguration.defaultSessionIdentifier()` — the same helper that builds the session identifier, so the two cannot drift apart.

A background session created inside an app extension **must** set `sharedContainerIdentifier`, or downloads silently fail to start.

The `PatrolWidget/` source compiles unchanged into two separate Xcode targets — `PatrolWidgetExtension` (watchOS complications) and `PatrolWidgetIOSExtension` (iOS Lock Screen and Home Screen widgets) — via a shared `fileSystemSynchronizedGroups` membership, plus a shared `Info.plist` and `PatrolWidgetExtension.entitlements`. Each extension is a separate process/bundle ID, and the session identifier is bundle-scoped, so their background sessions stay apart.

### Siri / Shortcuts (App Intents)

`PatrolIntents/` holds the App Intents and `PatrolShortcuts`, their `AppShortcutsProvider`; both apps call `updateAppShortcutParameters()` at launch so Siri learns the place names. Unlike `PatrolWidget/`, this needs no separate extension target or Info.plist/entitlement keys — App Intents are just Swift code the OS discovers in a linked app binary, so the same folder compiles straight into both `Patrol` (iOS) and `Patrol Watch App`.

**Widget-first design**: the Watch app and the iOS map are the foreground "driver" surfaces — each owns a live, `@Observable`-driven UI (`SurfProvider`, `PlacesModel`) that fetches while it is on screen, and only the Watch app also owns a background-refresh lifecycle (`BackgroundRefresh`, via `WKApplication` background tasks). Every other surface — the widget, the Intents, and any future Mac target — is a stateless *consumer*: it calls `ConditionsCoordinator` once per invocation (`TimelineProvider.timeline(for:in:)`, `AppIntent.perform()`) and reports the result, without owning a refresh lifecycle of its own. When adding a new non-Watch surface, model it after the widget's `TimelineProvider`-style one-shot call, not after `SurfProvider`.

On watchOS, `ConditionsCoordinator.shared` is reused for both roles — the Watch's own driving (`SurfProvider`, `BackgroundRefresh`) and the Intent's on-demand consumer use — rather than standing up a second instance, so the existing `inFlight` de-dup in `ConditionsCoordinator` covers both call paths and they share one network session. On iOS, `.shared` in the app serves the Intents and the map. The widget extension has its own `.shared`, in its own process.

### Server Source Layer

The Server fetches conditions from sources and delivers complete `SurfEntry` values; `SurfEntry` is the Server's output and the apps' input, never a parse target. Sources measure different things, so what they produce is a separate, flexible type. The Server runs on Linux; macOS is only where it is developed.

- **Observations** — the types sources produce (`WaveObservation` and `WindObservation`, every measurement optional, so a wave-only buoy is a valid source) and `SourceAdapter`, the contract an adapter implements; an adapter owns its fetching and keeps its parsers testable offline. Units are SI and directions are degrees *from* true north, converted by the adapter at its boundary. Depends on nothing, and that is load-bearing: **no source's vocabulary may appear here**, so adding a source never edits `Observations`.
- **One target per source** (`Portus`, `DMI`; a source may be a model rather than a buoy, and it is still just a station and a `Place`) — owns its URL, its column names, its units and its stations. Source quirks are pinned by that target's tests, not documented here.
- **ObservationStore** — the cache the Server reads instead of asking a source on every request, over a `KeyValueStore`; `SourceRefresher` refreshes each source on its own interval. Depends on `Observations` only, so it needs no Hummingbird and no Redis.
- **ValkeyStore** — the `KeyValueStore` over Redis (Upstash for Redis on Fly.io), through `valkey-swift`. Its integration tests run only when `REDIS_URL` is set.
- **Composition** — turns a cached `StationReading` into a `SurfEntry`, with no I/O and no clock (freshness is the cache's job). A place is a station, one to one, so `Place.id` equals `StationID.description`.
- **App** — the Hummingbird application, the only target that depends on Hummingbird. It serves `GET /places` and `GET /conditions`; `ConditionsResponse` and `WireFormat` live in `DomainTypes` so the Server and a client share one definition. Configuration is the environment: `REDIS_URL` (absent means an in-memory cache, for local runs), `HOST` and `PORT`.

### Server Deployment

The Server runs on Fly.io as the app `patrol-server` in region `cdg`, next to the Upstash Redis `patrol`. `make server-deploy` deploys it (`Server/fly.toml`, `Server/Dockerfile`); the build context is the repository root, because the Server depends on `Core` by path, and `make server-image` builds the same image locally. The image adds `libcurl4`, which `URLSession` on Linux needs. One machine runs all the time (`--ha=false` so Fly does not create its default second one, which would double the refreshes), because the refresher only runs while a machine does; `/health` is its check. `REDIS_URL` is a Fly secret taken from `fly redis status patrol` and never lives in the repository. The endpoints are public and Upstash bills per command, which is why Cloudflare caches them.

### Cloudflare in front of the Server

The API is served at `https://patrol.michaelnisi.com`, a proxied Cloudflare record in front of `patrol-server.fly.dev`. Cloudflare does the caching and the rate limiting; the Server only makes sure a request really came through Cloudflare, because `patrol-server.fly.dev` is public and would otherwise let anyone skip both. None of this lives in the repository, so the setup is recorded here:

1. **Fly certificate.** `fly certs add patrol.michaelnisi.com -a patrol-server` creates it, and `fly certs setup patrol.michaelnisi.com -a patrol-server` prints the DNS records. With Cloudflare's proxy on, Fly cannot validate by the HTTP challenge and needs two extra records, both **DNS only** (grey cloud): the ACME challenge `CNAME _acme-challenge.patrol` (the target ends in `.flydns.net.`) and the ownership `TXT _fly-ownership.patrol` (the value looks like `app-<id>`, required when traffic goes through a proxy). Wait for `fly certs show patrol.michaelnisi.com -a patrol-server` to say `Issued`.
2. **DNS.** The record that routes traffic: the `CNAME patrol` that `fly certs setup` prints (it points into `patrol-server.fly.dev`), **proxied** (orange cloud).
3. **SSL/TLS mode: Full (strict)**, which works because of the Fly certificate above.
4. **Cache Rule.** When the hostname is `patrol.michaelnisi.com` and the path is `/places` or `/conditions`: eligible for cache, Edge TTL and Browser TTL taken from the origin's `Cache-Control` (the Server sends `public, max-age=60`). Cloudflare does not cache JSON by default, so without this rule nothing is cached. The cache key includes the query string, so a client should request places in a canonical order to share cache hits.
5. **Transform Rule (modify request header).** For the same hostname, set the static header `X-Origin-Secret` to the secret value.
6. **Rate limiting rule.** Per client IP on `/places` and `/conditions`, answering `429`. The free plan allows one rule with a 10 second window; the apps fetch a few times an hour, so a generous limit never touches them.
7. **The origin secret.** Generate it with `openssl rand -hex 32`; put the same value into the Transform Rule and into `fly secrets set ORIGIN_SECRET=<value> -a patrol-server` (this restarts the machine). Without `ORIGIN_SECRET` the Server is open, which is how it runs locally and during rollout. A secret that is set but empty is a configuration error. To rotate it, set the new value in the Transform Rule and in the Fly secret together; the few seconds in between answer `403`.

With the secret set, the Server answers `403` to any request without the right `X-Origin-Secret` header, except `/health`, which stays open because Fly's own check calls the machine directly. Check it from outside: `curl -i https://patrol-server.fly.dev/places` is `403`, `/health` is `200`, and `https://patrol.michaelnisi.com/places` is `200` with `cf-cache-status: HIT` on the second request.

## Concurrency Model

- **Core package**: No default isolation. `SurfEntry` and `Direction` are explicitly `Sendable`. Do not add `defaultIsolation(MainActor.self)` to Core targets — it causes the `Cache` actor to conflict with `@MainActor`-isolated `Codable` conformances.
- **Watch App and Widget Xcode targets**: `OTHER_SWIFT_FLAGS = "-default-isolation MainActor"` is set, so all unannotated code in those targets is `@MainActor` by default.
- `DeferredDownloader` is a lock-guarded class, not an actor, because the WidgetKit background-events handler and the `URLSession` delegate queue both reach it from `nonisolated` contexts and need answers synchronously. It still uses `NSLock` rather than `Synchronization.Mutex`; that was forced when the package deployed to watchOS 10 (`Mutex` needs 11), and is now just an unmigrated choice.
- `ConditionsCoordinator.handleBackgroundSessionEvents` is `nonisolated` for the same reason: registering the completion behind an `await` lets a download that already finished find nothing to call.

## Quirks

- `Direction.degrees` encodes rotation for a compass arrow that points toward the origin: South = 0°, values increase clockwise. This is intentional — the arrow rotates to show where wind/current is coming *from*.
- Source-specific quirks — labels, abbreviations, section ordering, wire formats, locale assumptions — are documented in the plugin that owns them and pinned by that plugin's tests. They do not belong in this file, because they multiply with every plugin added and because writing them here invites the domain to depend on them.
