# Agent worklog

AI assistant used: Claude Code (Claude Opus 5.5) in the VS Code extension.
Each session lists my prompt, what the agent did, the decisions made, and how the work was verified.

## Session 1 — 2026-12-02: assignment analysis and plan

**Prompt:** "Read please all files in this repository to get to know what I was assigned
to do. After that give me the plan of steps to perform to do basic implementations and
bonus points."

**Work done:** Read all repository files (README, TASKS_AND_GRADES, PLAN, SUBMISSION,
AGENT_WORKLOG, CI workflow, app sources, starter tests) and the key Xcode build settings
(iOS 18 deployment target, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`,
filesystem-synchronized groups). Produced a 7-step plan: setup → environment/persistence →
discovery → navigation/favorites → persistence → bonus → tests/wrap-up.

**Key decisions / risks identified:**
- Use UIKit (the starter is UIKit with a `SceneDelegate`).
- Hide unavailable controls during loading instead of only disabling them: the grader
  asserts next/favorite are *not hittable* while loading, and XCUITest counts a disabled
  but visible button as hittable.
- Rows in a table must not be accessibility elements themselves, or the
  `favorite.remove.<id>` button inside them is hidden from XCUITest.
- Bonus: switching filters during a request cancels the in-flight `Task`; the fixture's
  `Task.sleep` throws before it advances its index, so the sequences stay correct.
- Never name a test file/class `HW4GradingTests` (reserved for the grader).

## Session 2 — 2026-12-02: setup, environment, persistence

**Prompt:** "I already ran the command from README, do step 0-1, do not forget to fill in
AGENT_WORKLOG."

**Work done:**
- Wrote `PLAN.md` (design, milestones, acceptance criteria) and this worklog.
- Added `Catinder/AppEnvironment.swift`: parses `CATINDER_SCENARIO` and `CATINDER_RESET`
  (reset only for the exact value `1`) and creates a **new** `FixtureCatService` with
  `failFirst` true only for `fail-first`. No or unknown scenario → same fixture, so the
  app works offline.
- Added `Catinder/FavoritesStore.swift`: ordered `[Cat]` stored as JSON at
  `Application Support/favorites.json`, atomic write on every change, idempotent add,
  remove by ID, `removeAll` for reset, change notification for the UI. The file URL is
  injectable so tests use a temp directory.
- Updated `Catinder/SceneDelegate.swift`: builds the store and service before any UI and
  clears favorites only when `CATINDER_RESET=1`. The placeholder screen stays until the
  discovery screen is implemented.
- Added `CatinderTests/FavoritesStoreTests.swift` with unit tests for the store
  (empty start, idempotent add + order, remove-then-re-add appends, persistence across
  instances, reset, corrupt file) and for `AppEnvironment` (parsing, defaults,
  fail-first fails once then returns `milo`, success starts at `milo`).

**Decisions:**
- A JSON file instead of `UserDefaults` for favorites: an explicit atomic write is on disk
  as soon as `add`/`remove` returns, so nothing is lost if the grader terminates the app
  right after a tap.
- Cat images are the SF Symbols named by each fixture's `imageName` (all `cat.fill`); no
  image assets are added and nothing is downloaded.
- Fixture source left untouched.

**Verification:** Ran the README command
(`xcodebuild … -destination 'platform=iOS Simulator,name=iPhone 17' … test`):
**TEST SUCCEEDED**, with 12 unit tests (11 new + starter) and 1 starter UI test, 0 failures.

**Follow-up questions in the same session:**
- "Can I already launch an app to see results or not yet?" — The app builds and runs but
  still shows the starter placeholder; step 1 is non-visual plumbing. Explained how to set
  `CATINDER_SCENARIO` / `CATINDER_RESET` in the Xcode scheme for manual testing.
- "Where is the pictures of cats are stored? And favourite storage is just local json
  file?" — Images are SF Symbols built into iOS (`imageName` = `cat.fill` for all three
  cats), not repository assets. Favorites are a local JSON file in the app sandbox's
  Application Support directory, holding full `Cat` records in insertion order; explained
  how to inspect it with `xcrun simctl get_app_container`.

## Session 3 — 2026-12-02: discovery screen

**Prompt:** "okay lets proceed with the next step - Discover screen. Along with the actual
code implementation provide me with architecture diagram and add it to the PLAN after my
review"

**Work done:**
- Added `Catinder/DiscoveryViewModel.swift`: UI-independent state machine
  (`idle → loading → loaded(Cat) | failed`). Holds at most one request `Task`; `next()` and
  `retry()` are ignored while a request is in flight. Both reuse the same injected
  `CatService`. `favorite()` saves the displayed cat to `FavoritesStore` (no-op while
  loading/failed). Keeps a `breedID` (currently `nil`) ready for the bonus filter.
- Added `Catinder/DiscoveryViewController.swift` (UIKit): SF Symbol image (`cat.image`),
  name label (`cat.name`, accessibility value = cat ID), breed label, spinner
  (`cat.loading`), error label (`cat.error`) and buttons `cat.retry`, `cat.favorite`,
  `cat.next`. Renders purely from the view-model state. Favorite button shows
  "Favorite"/"Saved" but stays tappable (re-save is idempotent).
- `SceneDelegate` now builds `DiscoveryViewModel` + `DiscoveryViewController` and shows
  them in a navigation controller (the tab bar comes with the favorites screen).
- Added `CatinderTests/DiscoveryViewModelTests.swift` (9 tests) with a controllable
  `StubCatService` whose requests suspend until the test resolves them: loading → loaded,
  start only once, single request in flight, failure → retry on the same service, next
  replaces the cat, default `nil` breed, idempotent favorite, no favorite while
  loading/failed, state-change callbacks.
- Added `CatinderUITests/DiscoveryUITests.swift` (6 tests against the real fixture):
  loading scenario hides cat and makes next/favorite/retry not hittable; success shows
  `milo` with image; next cycles `luna, leo, milo`; next shows loading again;
  fail-first shows error, retry returns `milo`; favorite stays hittable after saving.

**Decisions:**
- Unavailable controls are hidden *and* disabled. While loading, everything except the
  spinner is hidden; after a failure, error + retry + next are shown (next stays
  available because a failed request should not trap the user); favorite only when a cat
  is displayed.
- The first request starts in `viewDidLoad`, so discovery requests a cat on launch.
- Cat image tinted by breed (orange tabby, teal siamese) for visual distinction, since all
  fixtures use the same `cat.fill` symbol.

**Problem found and fixed:** The first UI-test run failed because the success-scenario test
expected to see `cat.loading` right after launch. A temporary timing probe showed
`app.launch()` takes ~3.6 s (including ~1 s "wait for idle"), so the 1 s fixture request is
often already finished. The spinner does not block idle detection (same idle time in the
30 s `loading` scenario). Loading is therefore asserted only in the `loading` scenario,
which exists for exactly this purpose; the probe was deleted.

**Verification:** README command → **TEST SUCCEEDED**: 21 unit tests and 7 UI tests,
0 failures.

## Session 4 — 2026-12-02: MVVM for both screens

**Prompt:** "So we have MVC here with several controllers for each screen?" followed by
"add a view model for favorites too, then update diagram"

**Work done:**
- Explained that the app follows MVVM on top of UIKit: models (`Cat`, `CatService`,
  `FavoritesStore`), view models with the screen logic, and thin view controllers that
  only render state and forward user actions.
- Added `Catinder/FavoritesViewModel.swift`: exposes favorites as display `Row`s
  (id, title, breed, image name) in insertion order, `isEmpty`, `remove(id:)`, and an
  `onChange` callback fired by the store's change notification (filtered to its own store
  instance). The view controller follows in the next step.
- Moved favorites-change observation from `DiscoveryViewController` into
  `DiscoveryViewModel` (`onFavoritesChange`), so no view controller talks to
  `FavoritesStore` directly.
- Added `CatinderTests/FavoritesViewModelTests.swift` (6 tests: empty state, order and
  row data, remove, remove last → empty, change callbacks incl. no callback for an
  idempotent re-add, ignores other store instances) and one more `DiscoveryViewModel`
  test for favorites-change callbacks.
- Updated the architecture diagram for review (to be added to `PLAN.md` once approved).

**Decision:** A view model for favorites even though its logic is small: both screens now
follow the same pattern and the favorites logic is unit-testable without UI.

**Verification:** README command → **TEST SUCCEEDED**: 28 unit tests and 7 UI tests,
0 failures.
## Session 6 — 2026-12-02: tab bar and favorites screen

**Prompt:** "okay lets proceed with step 3 - tab bar and favorites screen"

**Work done:**
- Added `Catinder/FavoritesViewController.swift`: inset-grouped `UITableView` rendering
  `FavoritesViewModel.rows` top to bottom in insertion order. Each cell has the cat
  symbol, a name label `favorite.<id>` (accessibility value = ID), the breed, and a trash
  button `favorite.remove.<id>`. Empty state label `favorites.empty` replaces the table.
  Reloads on the view model's `onChange`, so cats saved on discovery appear immediately.
- `SceneDelegate` now builds a `UITabBarController` with two navigation controllers;
  tab items carry the identifiers `nav.discovery` and `nav.favorites`, and Discovery is
  selected at launch. Screens are created once, so switching tabs never starts a request.
- Added `CatinderUITests/UITestHelpers.swift` (launch with scenario/reset, element lookup
  by identifier, wait for value/disappearance, not-hittable assertion) and refactored
  `DiscoveryUITests` to use it.
- Added `CatinderUITests/FavoritesUITests.swift` (8 tests): tab identifiers present,
  hittable and Discovery initially selected; empty state after reset; add + idempotent
  re-add + insertion order (by row frame) + remove + re-add appends at the end;
  switching tabs neither requests nor changes favorites; navigation works while a
  request is pending; typed queries (`app.tabBars.buttons`, `app.buttons`,
  `app.staticTexts`, `app.images`, `app.activityIndicators`) find every identifier.
- Updated the `PLAN.md` diagram (tab bar and favorites screen now implemented) and
  marked milestone 4 done.

**Decisions:**
- Table cells are explicitly *not* accessibility elements; otherwise VoiceOver/XCUITest
  would merge the cell into one element and hide the remove button inside it.
- The identifier `favorite.<id>` is on the name label (a static text with value = ID), and
  the remove button is a sibling, so both are reachable individually.
- Added typed-query tests because the staff tests may query by element type rather than
  "any element with this identifier".

**Verification:** README command → **TEST SUCCEEDED**: 28 unit tests and 12 UI tests,
0 failures; the 3 typed-query tests were then added and run separately → all passed.

## Session 7 — 2026-12-02: red CI investigation

**Prompt:** "why each of the commit goes together with red error from CII?" (followed by
making the repository public and pasting parts of the CI log)

**Investigation:**
- First guess (Xcode 26.3 missing on the `macos-15` runner) was wrong: via the public
  GitHub API, the initial commit's run was green and "Select Xcode" succeeded in every run;
  only "Run tests" failed (exit code 65). Job logs need admin rights, so the log excerpts
  were pasted manually.
- A clean clone of the first failing commit passed locally — but locally Xcode is 26.6,
  CI uses 26.3 (the version required by the README).
- A second guess (unit and UI tests running concurrently, because log lines were
  interleaved) was also not the cause.
- The decisive log excerpt: every unit test that releases a `FavoritesStore` during the
  test crashed the test host with `malloc: *** error for object 0x262543f40: pointer being
  freed was not allocated` (same address in every process). Tests that keep the store
  alive in a property passed. Conclusion: deallocating `FavoritesStore` crashes when built
  with Xcode 26.3 — a compiler code-generation problem for a plain Swift class under the
  target's `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, not a bug in the store's logic.
  The app itself never releases its store, so app behavior and UI tests were unaffected.

**Fix:** Marked `FavoritesStore` as `nonisolated final class` so it no longer uses the
default MainActor isolation (it is a plain file-backed model and is still only used from
the main thread). Documented the reason in a code comment.

**Verification:** Local README command (Xcode 26.6) → **TEST SUCCEEDED**: 28 unit tests and
15 UI tests. The fix can only be confirmed on CI (Xcode 26.3) after the next push.

**CI result (added later in session 8):** the push containing the fix (`551bd3d`,
"Favourites screen") ran green on CI with Xcode 26.3, confirming the workaround.

## Session 8 — 2026-12-02: persistence end-to-end

**Prompt:** "I pushed and now I wait for results, lets proceed with the next step
menawhile"

**Work done:**
- Checked CI through the public GitHub API: the run for the pushed fix is green.
- Moved `openFavorites`, `openDiscovery` and `assertFavorites` (exact IDs, top-to-bottom
  order by frame, values, remove buttons hittable, absent cats really absent) from
  `FavoritesUITests` into `CatinderUITests/UITestHelpers.swift` for reuse.
- Added `CatinderUITests/PersistenceUITests.swift` (5 tests). Each relaunch terminates the
  app and launches a new process without `CATINDER_RESET`:
  - saved cats survive a relaunch in insertion order with their display names, a cat
    removed afterwards stays removed after a second relaunch;
  - removing all favorites survives a relaunch (empty state);
  - relaunching with `CATINDER_RESET=1` clears favorites;
  - a relaunch starts a new fixture service at `milo` while keeping favorites, and
    re-saving an already saved cat does not duplicate it;
  - favorites are available after relaunching into the `loading` scenario while the first
    request is still pending.
- Marked milestone 5 done in `PLAN.md`. No app code changes were needed: persistence was
  implemented in step 1 (`FavoritesStore` writes atomically on every change).

**Verification:** README command → **TEST SUCCEEDED**: 28 unit tests and 20 UI tests,
0 failures.

## Session 9 — 2026-12-02: bonus breed filter

**Prompt:** "okay lets proceed with step 5 - bonus breed filter"

**Work done:**
- Added `Catinder/BreedFilter.swift`: `BreedFilter` enum (`all`, `tabby`, `siamese`;
  raw value = `breed.selection` value, `breedID` = `nil` / `"tabby"` / `"siamese"` for the
  service) and `BreedFilterStore`, which persists the filter in
  `Application Support/breedFilter.txt` with atomic writes and defaults to `all`.
  Both are `nonisolated` (lesson from the Xcode 26.3 crash in session 7).
- `DiscoveryViewModel` now takes the filter store instead of a fixed `breedID`. Every
  request (start, next, retry) uses the active filter. `selectFilter(_:)` saves the
  filter, cancels a pending request and requests the next cat for the new filter from the
  same service instance.
- `DiscoveryViewController`: a row of three capsule buttons `breed.all`, `breed.tabby`,
  `breed.siamese` (active one filled, `.selected` trait) under a "Showing: …" label
  `breed.selection` whose accessibility value is `all|tabby|siamese`.
- `SceneDelegate` creates the filter store and resets it to `all` together with favorites
  when `CATINDER_RESET=1`.
- Tests: `CatinderTests/BreedFilterStoreTests.swift` (6: default, persistence, reset,
  unknown content, spec values, fixture filtered sequences) and 6 new
  `DiscoveryViewModelTests` (default filter, select → request + persist, next/retry use
  the filter, start uses the persisted filter, selecting during loading ignores the stale
  result, favorites unchanged). `CatinderUITests/BreedFilterUITests.swift` (7): controls
  hittable and selection value; tabby cycles `milo, leo, milo`; siamese cycles `luna`;
  filter survives relaunch, reset restores `all`; retry after relaunch into `fail-first`
  uses the persisted filter; switching filters keeps favorites and a filtered cat can be
  saved and removed; selecting a filter while loading.
- Took a simulator screenshot to check the layout (filter row under the title, cat
  centered, buttons above the tab bar — no overlap).
- `PLAN.md`: diagram updated (filter store implemented), bonus design details, milestone 6
  marked done.

**Decisions:**
- Tapping a filter always requests a cat, even if it is already active, following the
  literal wording "Selecting a filter requests a cat".
- Filter buttons stay enabled while loading. Selecting a filter cancels the pending
  request instead of being blocked: the fixture's `Task.sleep` throws on cancellation
  before it advances its sequence or consumes the `fail-first` failure, so sequences stay
  correct and there is still only one request whose result is used.
- A file instead of `UserDefaults` for the filter, for the same guarantee as favorites:
  it is on disk as soon as the tap is handled, even if the app is killed right after.

**Verification:** README command → **TEST SUCCEEDED**: 40 unit tests and 27 UI tests,
0 failures.

## Session 10 — 2026-12-02: wrap-up

**Prompt:** "yeah it makes sense to proceed to the next cat when active filter is tapped.
We can move on to last step"

**Decision confirmed by me:** tapping the already active filter requests the next cat for
that filter.

**Work done:**
- Final clean verification: deleted derived data and ran the README command from scratch
  → **TEST SUCCEEDED** (40 unit tests, 27 UI tests, 0 failures).
- Checked that no file or class uses the reserved name `HW4GradingTests`, that
  `Fixtures.swift` is unchanged since the initial commit, and that the
  `CatinderUITests` target and directory are intact.
- Finalized `PLAN.md`: milestone 7 done, a table mapping every acceptance criterion
  (including all bonus categories) to the tests that cover it (all referenced test
  names verified to exist), and a "Known limitations and risks" section (Xcode 26.3
  workaround, loading timing in the `success` scenario, active-filter tap, shared image).

## Summary of agent use

- **Tool:** Claude Code (Claude Opus 5.5) in the VS Code extension, across sessions 1–10.
- **What the agent did:** read the assignment, proposed the step plan, wrote the app code
  (environment parsing, stores, view models, view controllers, tab bar), all unit and UI
  tests, the architecture diagram, `PLAN.md` and this worklog; investigated the red CI
  runs and implemented the Xcode 26.3 workaround.
- **What I did:** set the order of steps, reviewed the plan and the architecture diagram
  before it was added to `PLAN.md`, asked for the MVVM structure on both screens, made
  the repository public so CI results could be checked, supplied the CI log excerpts,
  decided the active-filter behavior, and made every commit and push myself.
- **Verification approach:** every step ended with the full README test command; CI
  (Xcode 26.3) was checked after pushes, which caught a crash that did not reproduce
  locally on Xcode 26.6.

## Session 11 — 2026-12-02: independent compliance review

**Prompts:** "While I wait for CI run separate independent agent to check the compliance
with assignment whether everyhting was done correctly", then "My tests locally failed"
(with the failing test list), then "yes, make the helper fix".

**Work done:**
- Started a separate review agent that was given only the assignment files and the
  repository (not the main agent's conclusions), with read-only instructions, to build its
  own checklist from `TASKS_AND_GRADES.md` / `README.md` / `SUBMISSION.md` and audit code,
  tests, docs and the project file.
- My local test run failed while the review agent was running its own tests: all 10
  failures were `Test crashed with signal kill` with no assertion failures. Both runs
  used the same iPhone 17 simulator and terminated each other's app, so neither run was
  valid. The reviewer then re-ran all UI tests alone → 27/27 passed. (Lesson: never run
  two test runs on the same simulator at once.)
- Review result: all base categories (12) and all bonus categories (4) PASS; `Fixtures.swift`,
  README, TASKS_AND_GRADES and the CI workflow unchanged; no network use; UI test target
  intact; no use of the reserved `HW4GradingTests` name.
- One risk acted on: the shared UI-test helpers were global extensions on `XCTestCase`
  and `XCUIApplication` (`element(_:)`, `openFavorites(_:)`, …). The grader compiles
  `HW4GradingTests.swift` into the same target, and a staff helper with the same name
  would fail the build. Moved all helpers into a base class `CatinderUITestCase` that our
  four UI test classes inherit from; the grader's class derives from `XCTestCase`
  directly and cannot clash. Documented in `PLAN.md` (risks section).
- Risks reviewed and deliberately kept: controls are hidden (not just disabled) while
  loading, since the graded assertion is "not hittable"; `favorite.<id>` is on the row's
  name label rather than the cell ("an element" per spec); with `fail-first`, switching
  filter during the first pending request moves the planned failure to the next request.

**Verification:** README command → **TEST SUCCEEDED** (40 unit tests, 27 UI tests). Then
compiled once with a temporary fake `HW4GradingTests.swift` that declares the same helper
names (`XCUIApplication.element(_:)`, `openFavorites`, `waitForCat`, `assertFavorites`,
`launchCatinder`) → **TEST BUILD SUCCEEDED**; the temporary file was deleted afterwards.

## Session 12 — 2026-12-02: flaky UI test on CI

**Prompt:** "Tests failes in CI … FavoritesUITests.swift:112: error: …
testNavigationAvailableWhileLoading : XCTAssertTrue failed. Help me with that" (followed by
the test's timeline from the CI log)

**Analysis of the CI timeline:** one existence query for `cat.loading` took 4.3 s and the
next took 25 s (locally ~0.05 s), so by the time the test tapped the Favorites tab the 30 s
`loading` request had already finished; `favorites.empty` was then checked for only 5 s
and not found. The previous docs-only commit (`fb8236a`) also failed on CI while the same
app code had been green before, so this is an intermittently overloaded CI simulator, not
an app defect. The test passes reliably locally and passed on CI for `a606fa7`.

**Work done:** added `CatinderUITestCase.timeout` (20 s) and used it for every wait in our
UI tests (previously 5–10 s). Waits return as soon as their condition holds, so this does
not slow down passing runs. The starter test was left unchanged.

**Verification:** README command → **TEST SUCCEEDED** (40 unit tests, 27 UI tests). CI
result to be checked after the next push.
