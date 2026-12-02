import XCTest

/// Favorites must survive termination and relaunch (without `CATINDER_RESET`), and the
/// reset flag must clear them. Each relaunch starts a new app process, so nothing can come
/// from the previous process's memory.
final class PersistenceUITests: CatinderUITestCase {
    /// Terminates the running app and launches it again without resetting.
    private func relaunch(_ app: XCUIApplication, scenario: String = "success") -> XCUIApplication {
        app.terminate()
        return launchCatinder(scenario: scenario, reset: false)
    }

    private func saveMiloAndLuna(_ app: XCUIApplication) {
        waitForCat(app, "milo")
        element(app, "cat.favorite").tap()
        element(app, "cat.next").tap()
        waitForCat(app, "luna")
        element(app, "cat.favorite").tap()
    }

    func testAddedCatsSurviveRelaunchAndRemovedStayRemoved() {
        var app = launchCatinder(scenario: "success")
        saveMiloAndLuna(app)

        // Relaunch 1: both favorites are back, in insertion order, with their display data.
        app = relaunch(app)
        openFavorites(app)
        assertFavorites(app, ["milo", "luna"])
        XCTAssertEqual(element(app, "favorite.milo").label, "Milo")
        XCTAssertEqual(element(app, "favorite.luna").label, "Luna")

        element(app, "favorite.remove.milo").tap()
        assertFavorites(app, ["luna"])

        // Relaunch 2: the removed cat stays removed.
        app = relaunch(app)
        openFavorites(app)
        assertFavorites(app, ["luna"])
    }

    func testRemovingAllSurvivesRelaunch() {
        var app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        element(app, "cat.favorite").tap()
        openFavorites(app)
        element(app, "favorite.remove.milo").tap()
        assertFavorites(app, [])

        app = relaunch(app)
        openFavorites(app)
        assertFavorites(app, [])
    }

    func testResetClearsFavorites() {
        var app = launchCatinder(scenario: "success")
        saveMiloAndLuna(app)

        app.terminate()
        app = launchCatinder(scenario: "success", reset: true)
        openFavorites(app)
        assertFavorites(app, [])
    }

    func testRelaunchStartsANewServiceButKeepsFavorites() {
        var app = launchCatinder(scenario: "success")
        saveMiloAndLuna(app)

        // A new fixture service starts at the first cat again.
        app = relaunch(app)
        waitForCat(app, "milo")
        element(app, "cat.favorite").tap()     // already saved: no duplicate
        element(app, "cat.next").tap()
        waitForCat(app, "luna")

        openFavorites(app)
        assertFavorites(app, ["milo", "luna"])
    }

    func testFavoritesSurviveRelaunchIntoAnotherScenario() {
        var app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        element(app, "cat.favorite").tap()

        // Favorites are available while the new launch's first request is still pending.
        app = relaunch(app, scenario: "loading")
        XCTAssertTrue(element(app, "cat.loading").waitForExistence(timeout: Self.timeout))
        openFavorites(app)
        assertFavorites(app, ["milo"])
    }
}
