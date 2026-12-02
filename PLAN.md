# Plan — Catinder (HW4)

## Goal

A two-screen UIKit iOS app (Discovery + Favorites) that uses the provided offline
`FixtureCatService`, exposes the exact accessibility identifiers from
`TASKS_AND_GRADES.md`, persists favorites (and the bonus breed filter) across launches,
and is covered by my own unit and UI tests.

## Design

**Architecture: MVVM on UIKit.** Models hold data and persistence, view models hold
screen state and logic (no UIKit, unit-tested with stubs), and view controllers only render
state and forward user actions. View controllers talk only to their own view model; only
view models talk to the model layer.

All components shown are implemented.

```mermaid
flowchart TD
    subgraph Launch["Launch & composition"]
        ENV["Launch environment<br/>CATINDER_SCENARIO · CATINDER_RESET"]
        AE["AppEnvironment<br/>parses scenario & reset flag"]
        SD["SceneDelegate<br/>composition root"]
    end

    subgraph View["View (UIKit)"]
        TAB["UITabBarController<br/>nav.discovery · nav.favorites"]
        DVC["DiscoveryViewController<br/>cat.loading · cat.image · cat.name<br/>cat.error · cat.retry · cat.next · cat.favorite<br/>breed.* (bonus)"]
        FVC["FavoritesViewController<br/>favorites.empty · favorite.&lt;id&gt; · favorite.remove.&lt;id&gt;"]
    end

    subgraph ViewModel["ViewModel"]
        DVM["DiscoveryViewModel<br/>state: idle → loading → loaded / failed<br/>one in-flight Task"]
        FVM["FavoritesViewModel<br/>rows in insertion order · isEmpty · remove(id)"]
    end

    subgraph Model["Model"]
        SVC["FixtureCatService : CatService<br/>(provided, unchanged)<br/>new instance per launch"]
        FS["FavoritesStore<br/>ordered [Cat] → favorites.json<br/>(Application Support, atomic writes)"]
        BF["BreedFilterStore (bonus)<br/>active filter → breedFilter.txt<br/>default all"]
    end

    ENV --> AE --> SD
    SD -->|"creates (failFirst only for fail-first)"| SVC
    SD -->|"creates; removeAll() if reset"| FS
    SD -->|"creates & injects"| DVM
    SD -->|"creates & injects"| FVM
    SD -->|"creates; reset() if reset"| BF
    SD --> TAB
    TAB --> DVC
    TAB --> FVC

    DVC -->|"next / retry / favorite"| DVM
    DVM -->|"onStateChange · onFavoritesChange"| DVC
    FVC -->|"remove(id)"| FVM
    FVM -->|"onChange"| FVC

    DVM -->|"nextCat(breedID:) async"| SVC
    DVM -->|"add(cat)"| FS
    FVM -->|"rows · remove(id)"| FS
    FS -->|"didChange notification"| DVM
    FS -->|"didChange notification"| FVM
    DVM -->|"read / save filter"| BF

    classDef planned stroke-dasharray: 5 5,color:#888;
```

### Components

- **UIKit**, keeping the starter's `SceneDelegate` as the composition root.
- `AppEnvironment` — parses `CATINDER_SCENARIO` / `CATINDER_RESET` and creates a **new**
  `FixtureCatService(failFirst:)` per launch (`true` only for `fail-first`; no scenario
  falls back to the same fixture, so the app is usable offline).
- `FavoritesStore` — ordered `[Cat]` encoded as JSON in Application Support, written
  atomically on every change. Add is idempotent; remove then add appends at the end.
  Posts a change notification that both view models observe.
- Reset happens in `SceneDelegate` before any UI is created, and only when
  `CATINDER_RESET=1`.
- `DiscoveryViewModel` — state `loading | loaded(Cat) | failed`, a single `Task?` so only
  one request is in flight; Next/Retry reuse the same service instance; Favorite saves the
  displayed cat; reports favorites changes so the button shows "Favorite"/"Saved".
- `DiscoveryViewController` — `cat.loading`, `cat.image`, `cat.name` (value = cat ID),
  `cat.error`, `cat.retry`, `cat.next`, `cat.favorite`. Unavailable controls are
  **hidden** (not just disabled), because XCUITest treats a disabled visible button as
  hittable.
- `UITabBarController` with tab items `nav.discovery` (initially selected) and
  `nav.favorites`; switching tabs never starts a request.
- `FavoritesViewModel` — display rows in insertion order, `isEmpty`, `remove(id:)`, and an
  `onChange` callback for changes made on either screen.
- `FavoritesViewController` — vertical list in insertion order; each row has a label
  `favorite.<id>` (value = ID) and a button `favorite.remove.<id>`; `favorites.empty` when
  empty.
- **Bonus:** buttons `breed.all|tabby|siamese` and a `breed.selection` element with value
  `all|tabby|siamese`. Choosing a filter cancels any in-flight request and requests the
  next cat for that filter from the same service (also when tapping the active filter:
  "selecting a filter requests a cat"). Filter buttons stay available while loading; the
  stale result of a replaced request is ignored. `BreedFilterStore` persists the filter as
  a small file written atomically; reset restores `all`.

## Milestones

1. **Setup** — verify toolchain, write plan/worklog. ✅
2. **Environment & persistence** — `AppEnvironment`, `FavoritesStore`, reset in
   `SceneDelegate`, unit tests. ✅
3. **Discovery screen** — view model + view controller, loading/error/retry/next, unit
   and UI tests; `FavoritesViewModel` added ahead of the favorites screen. ✅
4. **Navigation & Favorites screen** — tab bar, favorites view controller, add/remove,
   UI tests. ✅
5. **Persistence end-to-end** — relaunch UI tests. ✅
6. **Bonus breed filter** — controls, filtered next/retry, persisted filter, unit and UI
   tests. ✅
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
