import XCTest

/// End-to-end tests of the discovery screen against the real fixture service.
final class DiscoveryUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func testLoadingStateHidesCatAndControls() {
        let app = XCUIApplication.launchCatinder(scenario: "loading")
        XCTAssertTrue(app.element("cat.loading").waitForExistence(timeout: 5))
        XCTAssertFalse(app.element("cat.image").exists)
        XCTAssertFalse(app.element("cat.name").exists)
        assertNotHittable(app.element("cat.next"))
        assertNotHittable(app.element("cat.favorite"))
        assertNotHittable(app.element("cat.retry"))
    }

    func testFirstCatIsMiloWithImage() {
        // Loading is asserted in the `loading` scenario: with the 1 s fixture delay the first
        // request can finish while XCUITest is still waiting for the app to become idle.
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        XCTAssertTrue(app.element("cat.image").exists)
        XCTAssertFalse(app.element("cat.loading").exists)
        XCTAssertTrue(app.element("cat.next").isHittable)
        XCTAssertTrue(app.element("cat.favorite").isHittable)
        XCTAssertFalse(app.element("cat.error").exists)
    }

    func testNextCyclesLunaLeoMilo() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        for id in ["luna", "leo", "milo"] {
            app.element("cat.next").tap()
            waitForCat(app, id)
        }
    }

    func testNextShowsLoadingAndHidesControls() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        app.element("cat.next").tap()
        XCTAssertTrue(app.element("cat.loading").exists)
        XCTAssertFalse(app.element("cat.name").exists)
        assertNotHittable(app.element("cat.next"))
        assertNotHittable(app.element("cat.favorite"))
        waitForCat(app, "luna")
    }

    func testFailFirstShowsErrorThenRetryReturnsMilo() {
        let app = XCUIApplication.launchCatinder(scenario: "fail-first")
        XCTAssertTrue(app.element("cat.error").waitForExistence(timeout: 10))
        XCTAssertTrue(app.element("cat.retry").isHittable)
        XCTAssertFalse(app.element("cat.name").exists)
        assertNotHittable(app.element("cat.favorite"))

        app.element("cat.retry").tap()
        XCTAssertTrue(app.element("cat.loading").exists)
        assertNotHittable(app.element("cat.retry"))
        waitForCat(app, "milo")
        XCTAssertFalse(app.element("cat.error").exists)
        assertNotHittable(app.element("cat.retry"))
    }

    func testFavoriteStaysHittableAfterSaving() {
        let app = XCUIApplication.launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        let favorite = app.element("cat.favorite")
        favorite.tap()
        XCTAssertTrue(favorite.isHittable, "Re-saving must stay possible (idempotent)")
        favorite.tap()
        waitForCat(app, "milo")
    }
}
