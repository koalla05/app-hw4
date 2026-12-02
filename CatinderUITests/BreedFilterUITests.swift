import XCTest

/// Bonus: breed filtering on discovery.
final class BreedFilterUITests: CatinderUITestCase {
    private func select(_ app: XCUIApplication, _ filter: String) {
        element(app, "breed.\(filter)").tap()
        waitForValue(element(app, "breed.selection"), filter)
    }

    func testControlsSelectFiltersAndExposeSelection() {
        let app = launchCatinder(scenario: "success")
        waitForValue(element(app, "breed.selection"), "all")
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
        let app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        select(app, "tabby")
        waitForCat(app, "milo")
        element(app, "cat.next").tap()
        waitForCat(app, "leo")
        element(app, "cat.next").tap()
        waitForCat(app, "milo")
    }

    func testSiameseCyclesLuna() {
        let app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        select(app, "siamese")
        waitForCat(app, "luna")
        for _ in 0..<2 {
            element(app, "cat.next").tap()
            waitForCat(app, "luna")
        }
    }

    func testFilterSurvivesRelaunchAndResetRestoresAll() {
        var app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        select(app, "siamese")
        waitForCat(app, "luna")

        app.terminate()
        app = launchCatinder(scenario: "success", reset: false)
        waitForValue(element(app, "breed.selection"), "siamese")
        waitForCat(app, "luna")      // new service, first siamese result
        element(app, "cat.next").tap()
        waitForCat(app, "luna")

        app.terminate()
        app = launchCatinder(scenario: "success", reset: true)
        waitForValue(element(app, "breed.selection"), "all")
        waitForCat(app, "milo")
    }

    func testRetryUsesActiveFilter() {
        var app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        select(app, "siamese")
        waitForCat(app, "luna")

        app.terminate()
        app = launchCatinder(scenario: "fail-first", reset: false)
        XCTAssertTrue(element(app, "cat.error").waitForExistence(timeout: Self.timeout))
        XCTAssertEqual(element(app, "breed.selection").value as? String, "siamese")
        element(app, "cat.retry").tap()
        waitForCat(app, "luna")
    }

    func testSwitchingFiltersKeepsFavoritesAndFilteredCatCanBeSavedAndRemoved() {
        let app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        element(app, "cat.favorite").tap()

        select(app, "siamese")
        waitForCat(app, "luna")
        select(app, "tabby")
        waitForCat(app, "milo")
        openFavorites(app)
        assertFavorites(app, ["milo"])

        openDiscovery(app)
        select(app, "siamese")
        waitForCat(app, "luna")
        element(app, "cat.favorite").tap()
        openFavorites(app)
        assertFavorites(app, ["milo", "luna"])

        element(app, "favorite.remove.luna").tap()
        assertFavorites(app, ["milo"])
        openDiscovery(app)
        waitForValue(element(app, "breed.selection"), "siamese")
        select(app, "all")
        openFavorites(app)
        assertFavorites(app, ["milo"])
    }

    func testSelectingFilterWhileLoadingReplacesRequest() {
        let app = launchCatinder(scenario: "loading")
        XCTAssertTrue(element(app, "cat.loading").waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(element(app, "breed.tabby").isHittable)
        select(app, "tabby")
        XCTAssertTrue(element(app, "cat.loading").exists)
        assertNotHittable(element(app, "cat.next"))
        assertNotHittable(element(app, "cat.favorite"))
    }
}
