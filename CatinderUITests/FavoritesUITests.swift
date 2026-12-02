import XCTest

/// End-to-end tests of navigation and the favorites screen.
final class FavoritesUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private func openFavorites(_ app: XCUIApplication) {
        app.element("nav.favorites").tap()
    }

    private func openDiscovery(_ app: XCUIApplication) {
        app.element("nav.discovery").tap()
    }

    /// Asserts the favorites list shows exactly these IDs, top to bottom.
    private func assertFavorites(_ app: XCUIApplication, _ ids: [String], file: StaticString = #filePath, line: UInt = #line) {
        if ids.isEmpty {
            XCTAssertTrue(app.element("favorites.empty").waitForExistence(timeout: 5), file: file, line: line)
            return
        }
        XCTAssertFalse(app.element("favorites.empty").exists, file: file, line: line)
        var previousY = -CGFloat.infinity
        for id in ids {
            let row = app.element("favorite.\(id)")
            XCTAssertTrue(row.waitForExistence(timeout: 5), "favorite.\(id) missing", file: file, line: line)
            XCTAssertEqual(row.value as? String, id, file: file, line: line)
            XCTAssertTrue(app.element("favorite.remove.\(id)").isHittable, file: file, line: line)
            XCTAssertGreaterThan(row.frame.minY, previousY, "\(id) out of order", file: file, line: line)
            previousY = row.frame.minY
        }
        for id in ["milo", "luna", "leo"] where !ids.contains(id) {
            XCTAssertFalse(app.element("favorite.\(id)").exists, "favorite.\(id) should be absent", file: file, line: line)
        }
    }

    func testNavigationControlsPresentAndDiscoveryInitiallySelected() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        let discoveryTab = app.element("nav.discovery")
        let favoritesTab = app.element("nav.favorites")
        XCTAssertTrue(discoveryTab.waitForExistence(timeout: 5))
        XCTAssertTrue(discoveryTab.isHittable)
        XCTAssertTrue(favoritesTab.isHittable)
        XCTAssertTrue(discoveryTab.isSelected)
        XCTAssertFalse(favoritesTab.isSelected)

        openFavorites(app)
        XCTAssertTrue(favoritesTab.isSelected)
        openDiscovery(app)
        XCTAssertTrue(discoveryTab.isSelected)
    }

    /// Checks the element types XCUITest reports, in case queries are typed (e.g. `app.buttons[...]`).
    func testElementsHaveExpectedTypes() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        XCTAssertTrue(app.tabBars.buttons["nav.discovery"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["nav.favorites"].exists)
        XCTAssertTrue(app.activityIndicators["cat.loading"].exists || app.staticTexts["cat.name"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["cat.name"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.images["cat.image"].exists)
        XCTAssertTrue(app.buttons["cat.next"].exists)
        XCTAssertTrue(app.buttons["cat.favorite"].exists)
        app.buttons["cat.favorite"].tap()
        app.tabBars.buttons["nav.favorites"].tap()
        XCTAssertTrue(app.staticTexts["favorite.milo"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["favorite.remove.milo"].exists)
        app.buttons["favorite.remove.milo"].tap()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 5))
    }

    func testLoadingIndicatorType() {
        let app = XCUIApplication.launchCatinder(scenario: "loading")
        XCTAssertTrue(app.activityIndicators["cat.loading"].waitForExistence(timeout: 5))
    }

    func testErrorElementTypes() {
        let app = XCUIApplication.launchCatinder(scenario: "fail-first")
        XCTAssertTrue(app.staticTexts["cat.error"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["cat.retry"].isHittable)
    }

    func testEmptyStateAfterReset() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        openFavorites(app)
        assertFavorites(app, [])
    }

    func testAddIdempotentOrderRemoveAndReAdd() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        app.element("cat.favorite").tap()
        app.element("cat.favorite").tap()            // idempotent re-add
        app.element("cat.next").tap()
        waitForCat(app, "luna")
        app.element("cat.favorite").tap()

        openFavorites(app)
        assertFavorites(app, ["milo", "luna"])

        app.element("favorite.remove.milo").tap()
        waitForDisappearance(app.element("favorite.milo"))
        assertFavorites(app, ["luna"])

        // Back on discovery: same cat, no new request.
        openDiscovery(app)
        waitForCat(app, "luna")
        XCTAssertFalse(app.element("cat.loading").exists)

        // Re-saving a removed cat appends it at the end.
        app.element("cat.next").tap()
        waitForCat(app, "leo")
        app.element("cat.next").tap()
        waitForCat(app, "milo")
        app.element("cat.favorite").tap()
        openFavorites(app)
        assertFavorites(app, ["luna", "milo"])

        app.element("favorite.remove.luna").tap()
        app.element("favorite.remove.milo").tap()
        assertFavorites(app, [])
    }

    func testSwitchingScreensDoesNotRequestOrChangeFavorites() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        app.element("cat.favorite").tap()
        for _ in 0..<2 {
            openFavorites(app)
            assertFavorites(app, ["milo"])
            openDiscovery(app)
            XCTAssertFalse(app.element("cat.loading").exists, "Returning must not start a request")
            waitForCat(app, "milo")
        }
        // The next request continues the same sequence.
        app.element("cat.next").tap()
        waitForCat(app, "luna")
    }

    func testNavigationAvailableWhileLoading() {
        let app = XCUIApplication.launchCatinder(scenario: "loading")
        XCTAssertTrue(app.element("cat.loading").waitForExistence(timeout: 5))
        XCTAssertTrue(app.element("nav.favorites").isHittable)
        openFavorites(app)
        assertFavorites(app, [])
        XCTAssertTrue(app.element("nav.discovery").isHittable)
        openDiscovery(app)
        XCTAssertTrue(app.element("cat.loading").exists, "Still the same pending request")
        assertNotHittable(app.element("cat.next"))
    }
}
