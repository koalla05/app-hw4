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
