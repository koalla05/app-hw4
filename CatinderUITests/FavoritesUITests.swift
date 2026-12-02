import XCTest

/// End-to-end tests of navigation and the favorites screen.
final class FavoritesUITests: CatinderUITestCase {
    func testNavigationControlsPresentAndDiscoveryInitiallySelected() {
        let app = launchCatinder(scenario: "success")
        let discoveryTab = element(app, "nav.discovery")
        let favoritesTab = element(app, "nav.favorites")
        XCTAssertTrue(discoveryTab.waitForExistence(timeout: Self.timeout))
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
        let app = launchCatinder(scenario: "success")
        XCTAssertTrue(app.tabBars.buttons["nav.discovery"].waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(app.tabBars.buttons["nav.favorites"].exists)
        XCTAssertTrue(app.activityIndicators["cat.loading"].exists || app.staticTexts["cat.name"].waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(app.staticTexts["cat.name"].waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(app.images["cat.image"].exists)
        XCTAssertTrue(app.buttons["cat.next"].exists)
        XCTAssertTrue(app.buttons["cat.favorite"].exists)
        app.buttons["cat.favorite"].tap()
        app.tabBars.buttons["nav.favorites"].tap()
        XCTAssertTrue(app.staticTexts["favorite.milo"].waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(app.buttons["favorite.remove.milo"].exists)
        app.buttons["favorite.remove.milo"].tap()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: Self.timeout))
    }

    func testLoadingIndicatorType() {
        let app = launchCatinder(scenario: "loading")
        XCTAssertTrue(app.activityIndicators["cat.loading"].waitForExistence(timeout: Self.timeout))
    }

    func testErrorElementTypes() {
        let app = launchCatinder(scenario: "fail-first")
        XCTAssertTrue(app.staticTexts["cat.error"].waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(app.buttons["cat.retry"].isHittable)
    }

    func testEmptyStateAfterReset() {
        let app = launchCatinder(scenario: "success")
        openFavorites(app)
        assertFavorites(app, [])
    }

    func testAddIdempotentOrderRemoveAndReAdd() {
        let app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        element(app, "cat.favorite").tap()
        element(app, "cat.favorite").tap()            // idempotent re-add
        element(app, "cat.next").tap()
        waitForCat(app, "luna")
        element(app, "cat.favorite").tap()

        openFavorites(app)
        assertFavorites(app, ["milo", "luna"])

        element(app, "favorite.remove.milo").tap()
        waitForDisappearance(element(app, "favorite.milo"))
        assertFavorites(app, ["luna"])

        // Back on discovery: same cat, no new request.
        openDiscovery(app)
        waitForCat(app, "luna")
        XCTAssertFalse(element(app, "cat.loading").exists)

        // Re-saving a removed cat appends it at the end.
        element(app, "cat.next").tap()
        waitForCat(app, "leo")
        element(app, "cat.next").tap()
        waitForCat(app, "milo")
        element(app, "cat.favorite").tap()
        openFavorites(app)
        assertFavorites(app, ["luna", "milo"])

        element(app, "favorite.remove.luna").tap()
        element(app, "favorite.remove.milo").tap()
        assertFavorites(app, [])
    }

    func testSwitchingScreensDoesNotRequestOrChangeFavorites() {
        let app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        element(app, "cat.favorite").tap()
        for _ in 0..<2 {
            openFavorites(app)
            assertFavorites(app, ["milo"])
            openDiscovery(app)
            XCTAssertFalse(element(app, "cat.loading").exists, "Returning must not start a request")
            waitForCat(app, "milo")
        }
        // The next request continues the same sequence.
        element(app, "cat.next").tap()
        waitForCat(app, "luna")
    }

    func testNavigationAvailableWhileLoading() {
        let app = launchCatinder(scenario: "loading")
        XCTAssertTrue(element(app, "cat.loading").waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(element(app, "nav.favorites").isHittable)
        openFavorites(app)
        assertFavorites(app, [])
        XCTAssertTrue(element(app, "nav.discovery").isHittable)
        openDiscovery(app)
        XCTAssertTrue(element(app, "cat.loading").exists, "Still the same pending request")
        assertNotHittable(element(app, "cat.next"))
    }
}
