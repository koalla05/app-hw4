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
- `DiscoveryViewModel` — state `idle | loading | loaded(Cat) | failed`, a single `Task?` so only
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
7. **Tests & wrap-up** — final clean test run, plan/worklog review, CI green on
   Xcode 26.3, submission. ✅

## Acceptance criteria and how they are tested

All criteria are met; each is covered by at least one automated test.

| Criterion | Tests |
|---|---|
| While loading: `cat.loading` shown, `cat.image`/`cat.name` hidden, next/favorite/retry not hittable | `DiscoveryUITests.testLoadingStateHidesCatAndControls`, `testNextShowsLoadingAndHidesControls` |
| First cat is `milo` with `cat.image` | `DiscoveryUITests.testFirstCatIsMiloWithImage` |
| `fail-first`: `cat.error` + `cat.retry`; retry returns `milo` from the same service | `DiscoveryUITests.testFailFirstShowsErrorThenRetryReturnsMilo`, `DiscoveryViewModelTests.testFailureThenRetryUsesSameServiceAndRecovers` |
| Only one request in flight | `DiscoveryViewModelTests.testOnlyOneRequestInFlight`, `testSelectingFilterWhileLoadingReplacesPendingRequest` |
| Next gives `luna`, `leo`, `milo` | `DiscoveryUITests.testNextCyclesLunaLeoMilo` |
| Favorites: empty state, idempotent add, insertion order, remove, re-add appends | `FavoritesUITests.testEmptyStateAfterReset`, `testAddIdempotentOrderRemoveAndReAdd`; `FavoritesStoreTests`; `FavoritesViewModelTests` |
| Navigation: identifiers hittable, Discovery initially selected, switching screens neither requests nor changes favorites, available while loading | `FavoritesUITests.testNavigationControlsPresentAndDiscoveryInitiallySelected`, `testSwitchingScreensDoesNotRequestOrChangeFavorites`, `testNavigationAvailableWhileLoading`, `testElementsHaveExpectedTypes` |
| Favorites survive relaunch; removed stay removed; reset clears | `PersistenceUITests` (5 tests), `FavoritesStoreTests.testPersistsAcrossInstances` |
| Bonus: selection controls and `breed.selection` value | `BreedFilterUITests.testControlsSelectFiltersAndExposeSelection` |
| Bonus: tabby `milo, leo, milo`; siamese `luna`; next/retry use the filter | `BreedFilterUITests.testTabbyCyclesMiloLeoMilo`, `testSiameseCyclesLuna`, `testRetryUsesActiveFilter`; `DiscoveryViewModelTests.testNextAndRetryUseActiveFilter` |
| Bonus: filter survives relaunch; reset restores `all` | `BreedFilterUITests.testFilterSurvivesRelaunchAndResetRestoresAll`, `BreedFilterStoreTests` |
| Bonus: filters never change favorites; filtered cat can be saved and removed | `BreedFilterUITests.testSwitchingFiltersKeepsFavoritesAndFilteredCatCanBeSavedAndRemoved` |

Test suites: unit tests in `CatinderTests` (view models with a controllable `StubCatService`,
stores with temporary files, environment parsing) and UI tests in `CatinderUITests`
against the real fixture service. `HW4GradingTests` is left free for the grader.

## Known limitations and risks

- **Xcode 26.3 crash workaround.** Deallocating a plain Swift class under the target's
  default `MainActor` isolation crashed with Xcode 26.3 (CI) but not 26.6 (local).
  `FavoritesStore` and `BreedFilterStore` are therefore `nonisolated`; confirmed green
  on CI.
- **Loading in the `success` scenario.** `app.launch()` takes ~3–5 s, so the 1 s first
  request may already be finished when a test first looks. Loading is tested in the
  `loading` scenario (30 s), which exists for that purpose.
- **Tapping the active filter** requests the next cat for that filter (literal reading of
  "Selecting a filter requests a cat").
- **Grader file in the same target.** Shared UI-test helpers live in our own base class
  `CatinderUITestCase` (not in extensions on `XCTestCase`/`XCUIApplication`), so helper
  names in the staff `HW4GradingTests.swift` cannot clash with ours and break the build.
- All three fixture cats use the `cat.fill` SF Symbol; it is tinted by breed for visual
  distinction.
