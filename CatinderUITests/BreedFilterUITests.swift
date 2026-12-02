import XCTest

/// Bonus: breed filtering on discovery.
final class BreedFilterUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private func select(_ app: XCUIApplication, _ filter: String) {
        app.element("breed.\(filter)").tap()
        waitForValue(app.element("breed.selection"), filter)
    }

    func testControlsSelectFiltersAndExposeSelection() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForValue(app.element("breed.selection"), "all")
        for id in ["breed.all", "breed.tabby", "breed.siamese"] {
            XCTAssertTrue(app.buttons[id].isHittable, "\(id) missing or not hittable")
        }
        XCTAssertTrue(app.staticTexts["breed.selection"].exists)
        waitForCat(app, "milo")

        select(app, "tabby")
        waitForCat(app, "milo")      // tabby sequence starts at milo
        select(app, "siamese")
        waitForCat(app, "luna")
        select(app, "all")
        waitForCat(app, "luna")      // "all" continues its own sequence: milo was first
    }

    func testTabbyCyclesMiloLeoMilo() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        select(app, "tabby")
        waitForCat(app, "milo")
        app.element("cat.next").tap()
        waitForCat(app, "leo")
        app.element("cat.next").tap()
        waitForCat(app, "milo")
    }

    func testSiameseCyclesLuna() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        select(app, "siamese")
        waitForCat(app, "luna")
        for _ in 0..<2 {
            app.element("cat.next").tap()
            waitForCat(app, "luna")
        }
    }

    func testFilterSurvivesRelaunchAndResetRestoresAll() {
        var app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        select(app, "siamese")
        waitForCat(app, "luna")

        app.terminate()
        app = XCUIApplication.launchCatinder(scenario: "success", reset: false)
        waitForValue(app.element("breed.selection"), "siamese")
        waitForCat(app, "luna")      // new service, first siamese result
        app.element("cat.next").tap()
        waitForCat(app, "luna")

        app.terminate()
        app = XCUIApplication.launchCatinder(scenario: "success", reset: true)
        waitForValue(app.element("breed.selection"), "all")
        waitForCat(app, "milo")
    }

    func testRetryUsesActiveFilter() {
        var app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        select(app, "siamese")
        waitForCat(app, "luna")

        app.terminate()
        app = XCUIApplication.launchCatinder(scenario: "fail-first", reset: false)
        XCTAssertTrue(app.element("cat.error").waitForExistence(timeout: 10))
        XCTAssertEqual(app.element("breed.selection").value as? String, "siamese")
        app.element("cat.retry").tap()
        waitForCat(app, "luna")
    }

    func testSwitchingFiltersKeepsFavoritesAndFilteredCatCanBeSavedAndRemoved() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        app.element("cat.favorite").tap()

        select(app, "siamese")
        waitForCat(app, "luna")
        select(app, "tabby")
        waitForCat(app, "milo")
        openFavorites(app)
        assertFavorites(app, ["milo"])

        openDiscovery(app)
        select(app, "siamese")
        waitForCat(app, "luna")
        app.element("cat.favorite").tap()
        openFavorites(app)
        assertFavorites(app, ["milo", "luna"])

        app.element("favorite.remove.luna").tap()
        assertFavorites(app, ["milo"])
        openDiscovery(app)
        waitForValue(app.element("breed.selection"), "siamese")
        select(app, "all")
        openFavorites(app)
        assertFavorites(app, ["milo"])
    }

    func testSelectingFilterWhileLoadingReplacesRequest() {
        let app = XCUIApplication.launchCatinder(scenario: "loading")
        XCTAssertTrue(app.element("cat.loading").waitForExistence(timeout: 5))
        XCTAssertTrue(app.element("breed.tabby").isHittable)
        select(app, "tabby")
        XCTAssertTrue(app.element("cat.loading").exists)
        assertNotHittable(app.element("cat.next"))
        assertNotHittable(app.element("cat.favorite"))
    }
}
