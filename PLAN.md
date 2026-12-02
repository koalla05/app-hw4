# Plan — Catinder (HW4)

## Goal

A two-screen UIKit iOS app (Discovery + Favorites) that uses the provided offline
`FixtureCatService`, exposes the exact accessibility identifiers from
`TASKS_AND_GRADES.md`, persists favorites (and the bonus breed filter) across launches,
and is covered by my own unit and UI tests.

## Design

- **UIKit**, keeping the starter's `SceneDelegate` as the composition root.
- `AppEnvironment` — parses `CATINDER_SCENARIO` / `CATINDER_RESET` and creates a **new**
  `FixtureCatService(failFirst:)` per launch (`true` only for `fail-first`; no scenario
  falls back to the same fixture, so the app is usable offline).
- `FavoritesStore` — ordered `[Cat]` encoded as JSON in Application Support, written
  atomically on every change. Add is idempotent; remove then add appends at the end.
  Posts a change notification so the Favorites screen can refresh.
- Reset happens in `SceneDelegate` before any UI is created, and only when
  `CATINDER_RESET=1`.
- `DiscoveryViewModel` — state `loading | loaded(Cat) | failed`, a single `Task?` so only
  one request is in flight; Next/Retry reuse the same service instance.
- `DiscoveryViewController` — `cat.loading`, `cat.image`, `cat.name` (value = cat ID),
  `cat.error`, `cat.retry`, `cat.next`, `cat.favorite`. Unavailable controls are
  **hidden** (not just disabled), because XCUITest treats a disabled visible button as
  hittable.
- `UITabBarController` with tab items `nav.discovery` (initially selected) and
  `nav.favorites`; switching tabs never starts a request.
- `FavoritesViewController` — vertical list in insertion order; each row has a label
  `favorite.<id>` (value = ID) and a button `favorite.remove.<id>`; `favorites.empty` when
  empty.
- **Bonus:** buttons `breed.all|tabby|siamese` and a `breed.selection` element with value
  `all|tabby|siamese`. Choosing a filter cancels any in-flight request and requests the
  next cat for that filter from the same service. Filter persisted; reset restores `all`.

## Milestones

1. **Setup** — verify toolchain, write plan/worklog. ✅
2. **Environment & persistence** — `AppEnvironment`, `FavoritesStore`, reset in
   `SceneDelegate`, unit tests. ✅
3. **Discovery screen** — view model + view controller, loading/error/retry/next.
4. **Navigation & Favorites screen** — tab bar, favorites list, add/remove.
5. **Persistence end-to-end** — relaunch UI tests.
6. **Bonus breed filter** — controls, filtered next/retry, persisted filter.
7. **Tests & wrap-up** — view-model unit tests with a stub service, UI tests for every
   scenario, final worklog, submission.

## Acceptance criteria

- Launch shows `cat.loading`, with `cat.image`/`cat.name`/`cat.next`/`cat.favorite` not
  hittable; then `cat.name` value is `milo` and `cat.image` exists.
- `fail-first`: `cat.error` + `cat.retry` shown; retry gives `milo`.
- Next repeatedly gives `luna`, `leo`, `milo`.
- Favorites: empty state, idempotent add, insertion order, remove, re-add appends;
  switching tabs doesn't change favorites or start a request.
- Favorites survive relaunch without reset; removed cats stay removed; reset clears them.
- Bonus: tabby cycles `milo, leo, milo`; siamese cycles `luna`; filter survives relaunch;
  reset restores `all`; favorites unaffected by filter changes.
- README test command passes locally with my own unit and UI tests.
