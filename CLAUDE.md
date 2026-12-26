# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Patrol is a watchOS, iOS, iPadOS and macOS app that shows live surf and wind conditions for places: in the app, in WidgetKit widgets and complications, and by voice through Siri and Shortcuts. Conditions come from pluggable sources; more are expected, covering other places and publishing in other languages and formats — so how any one source represents its data is that plugin's business, documented in the plugin and pinned by its tests, not here.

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

## Building and Testing

The Makefile has the package commands. Beyond it:

- The apps and widgets build only from Xcode; there is no command-line target for them, and CI doesn't build them.
- `make server-test-linux` runs the Server tests in the same image as CI, so a compile error that only Linux's toolchain reports shows up before the push. It needs Docker.
- Every test runs offline. Fetching lives behind `ConditionsPlugin` in the apps and behind each adapter in the Server, and tests stub it. The one exception is `ValkeyStore`'s integration tests, which run only when `REDIS_URL` is set.
- CI does not check formatting. The pre-commit hook does; `make install-hooks` installs it once after cloning.

## Architecture

### Boundaries

- **`DomainTypes` and `Observations` depend on nothing, and no source's vocabulary may appear in them**: not its language, labels, abbreviations or wire units. Sources are plural and multilingual by design, so each one maps its own vocabulary behind its own boundary, and adding a source never edits either module. English is the app's first language, so rendering a `Cardinal` for display belongs in `DomainTypes`.
- **Every measurement is optional**, so a source's gaps are representable and a missing value is never invented.
- **`SurfEntry` is the Server's output and the apps' input, never a parse target.** Sources produce observations, in SI units with directions in degrees *from* true north, converted by the adapter at its boundary.
- **The Server runs on Linux**; macOS is only where it is developed. Its source layer stays independent of Hummingbird, and Hummingbird never enters the app builds.
- **A plugin does exactly two things**: HTTP, with a session handed to it, and mapping the response into a `SurfEntry`. Caching, freshness, place selection, background downloads and widget reloads belong to the coordinator.
- **Cache keys and session identifiers name what they store, not a source.** The single exception is `LegacySessionCleanup.sessionIdentifier`, which has to name the literal string an older build used in order to retire it.
- **`PlaceSettings` is one concrete struct**, not a generic per-consumer type, because the app's UI surface is fixed and known ahead of time.

### Places

- `Place.name` is a label and free to change; `key` is the stable identity; `pluginID` is what routing keys on, so two sources covering the same spot stay distinct. A place is a station, one to one, and its id is the same in the apps and on the Server, so nothing maps between them.
- A plugin must return conditions for the place it was asked about. An entry for another place would be filed under a key nothing reads, and every request would silently re-fetch forever.
- The widget and the coordinator read the list of places synchronously, so it is bundled and refreshed, never awaited. `make server-places` regenerates the bundled list; the apps replace it with the last one fetched, so a new or retired buoy needs no app release.
- There is one default place per device. Selecting a pin on the map never changes it, so it never changes what Siri or an unconfigured widget reports. Only its id is stored, because the plugin stays the source of truth for its name.
- App Groups share storage only between processes on the same device, so the Watch's cache and the iPhone's are entirely separate.

### Surfaces

- The Watch app and the map are the *drivers*: they fetch while on screen, and only the Watch app also refreshes in the background. Every other surface, including any new one, is a stateless *consumer* that calls `ConditionsCoordinator` once per invocation. Model a new surface after the widget's timeline provider, not after `SurfProvider`.
- Every process has exactly one coordinator, `ConditionsCoordinator.shared`, defined by each target that needs its own configuration. Don't create a second one: its de-duplication of requests in flight covers only its own callers.
- Where platforms differ, each target defines the same name once, so the shared views need no `#if`.
- `MockData` is for previews only, never a runtime fallback, so a screen can't show fabricated data as if it were live.
- The map apps follow Apple Maps. On the Mac, the map's leading safe area is always padded by the card's width, whether a card is showing or not, so cards never move the map and MapKit keeps its logo and legal link visible. The Mac's card is built by hand because `PresentationPlacement.leading` is unavailable there.
- The Mac app is native, not Mac Catalyst, and shares the iOS app's bundle id so that one App Store listing can cover both.

### Siri on the Mac

- `PatrolMac/Siri/` uses Apple's Siri AI Developer Preview, which works only in development-signed and internal TestFlight builds on macOS 27.3 or later.
- `GetConditionsIntent` is Mac-only on purpose: adding any tool intent to an app makes that app's App Shortcuts unavailable to Siri, so one in `PatrolIntents/` could cost the iPhone app its phrases.
- The open and search intents change `PlacesModel.live` and `PlaceSearch.shared` in `perform()`, because SwiftUI can't route an intent to a window on macOS.
- Spotlight indexes the places, never their conditions, which would go stale.

### Background Downloads

- Only the widget extensions use a background `URLSession`; the Watch app refreshes through `WKApplication` background tasks. The two meet in the shared `Cache`, never in memory.
- A background session created inside an app extension **must** set `sharedContainerIdentifier`, or downloads silently fail to start.
- A finished download is written straight to the `Cache`, so the result survives the extension process being relaunched.
- The session identifier and the widget's `onBackgroundURLSessionEvents` match must both come from `DeferredDownloadConfiguration.defaultSessionIdentifier()`, so they cannot drift apart. It is bundle-scoped, which keeps the watchOS and iOS extensions' sessions apart.

### Server Deployment

The Server runs on Fly.io next to the Upstash Redis `patrol`, and `make server-deploy` deploys it. Exactly one machine runs, all the time: the refresher only runs while a machine does, and `--ha=false` stops Fly from creating a second one, which would double the refreshes. `REDIS_URL` is a Fly secret taken from `fly redis status patrol` and never lives in the repository. The endpoints are public and Upstash bills per command, which is why Cloudflare caches them. The app carries no secret; Cloudflare adds the origin header.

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

- The app and extension targets default to `MainActor`; the packages have no default isolation. Do not add `defaultIsolation(MainActor.self)` to Core targets: it makes the `Cache` actor conflict with `@MainActor`-isolated `Codable` conformances.
- `DeferredDownloader` is a lock-guarded class, not an actor, because the WidgetKit background-events handler and the `URLSession` delegate queue both reach it from `nonisolated` contexts and need answers synchronously. `NSLock` rather than `Mutex` is an unmigrated choice, not a requirement.
- `ConditionsCoordinator.handleBackgroundSessionEvents` is `nonisolated` for the same reason: registering the completion behind an `await` lets a download that already finished find nothing to call.

## Quirks

- `Direction.degrees` is not a bearing. It is the clockwise rotation of an arrow that points up at 0° and shows where the wind or waves are heading, so conditions *from* the south are 0° and *from* the north 180°. This is intentional.
- Source-specific quirks are pinned by the tests of the target that owns the source. They do not belong in this file, because they multiply with every source and writing them here invites the domain to depend on them.
