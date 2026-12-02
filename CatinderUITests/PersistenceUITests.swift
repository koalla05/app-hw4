import XCTest

/// Favorites must survive termination and relaunch (without `CATINDER_RESET`), and the
/// reset flag must clear them. Each relaunch starts a new app process, so nothing can come
/// from the previous process's memory.
final class PersistenceUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    /// Terminates the running app and launches it again without resetting.
    private func relaunch(_ app: XCUIApplication, scenario: String = "success") -> XCUIApplication {
        app.terminate()
        return XCUIApplication.launchCatinder(scenario: scenario, reset: false)
    }

    private func saveMiloAndLuna(_ app: XCUIApplication) {
        waitForCat(app, "milo")
        app.element("cat.favorite").tap()
        app.element("cat.next").tap()
        waitForCat(app, "luna")
        app.element("cat.favorite").tap()
    }

    func testAddedCatsSurviveRelaunchAndRemovedStayRemoved() {
        var app = XCUIApplication.launchCatinder(scenario: "success")
        saveMiloAndLuna(app)

        // Relaunch 1: both favorites are back, in insertion order, with their display data.
        app = relaunch(app)
        openFavorites(app)
        assertFavorites(app, ["milo", "luna"])
        XCTAssertEqual(app.element("favorite.milo").label, "Milo")
        XCTAssertEqual(app.element("favorite.luna").label, "Luna")

        app.element("favorite.remove.milo").tap()
        assertFavorites(app, ["luna"])

        // Relaunch 2: the removed cat stays removed.
        app = relaunch(app)
        openFavorites(app)
        assertFavorites(app, ["luna"])
    }

    func testRemovingAllSurvivesRelaunch() {
        var app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        app.element("cat.favorite").tap()
        openFavorites(app)
        app.element("favorite.remove.milo").tap()
        assertFavorites(app, [])

        app = relaunch(app)
        openFavorites(app)
        assertFavorites(app, [])
    }

    func testResetClearsFavorites() {
        var app = XCUIApplication.launchCatinder(scenario: "success")
        saveMiloAndLuna(app)

        app.terminate()
        app = XCUIApplication.launchCatinder(scenario: "success", reset: true)
        openFavorites(app)
        assertFavorites(app, [])
    }

    func testRelaunchStartsANewServiceButKeepsFavorites() {
        var app = XCUIApplication.launchCatinder(scenario: "success")
        saveMiloAndLuna(app)

        // A new fixture service starts at the first cat again.
        app = relaunch(app)
        waitForCat(app, "milo")
        app.element("cat.favorite").tap()     // already saved: no duplicate
        app.element("cat.next").tap()
        waitForCat(app, "luna")

        openFavorites(app)
        assertFavorites(app, ["milo", "luna"])
    }

    func testFavoritesSurviveRelaunchIntoAnotherScenario() {
        var app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        app.element("cat.favorite").tap()

        // Favorites are available while the new launch's first request is still pending.
        app = relaunch(app, scenario: "loading")
        XCTAssertTrue(app.element("cat.loading").waitForExistence(timeout: 5))
        openFavorites(app)
        assertFavorites(app, ["milo"])
    }
}
