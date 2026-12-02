import XCTest

/// End-to-end tests of the discovery screen against the real fixture service.
final class DiscoveryUITests: CatinderUITestCase {
    func testLoadingStateHidesCatAndControls() {
        let app = launchCatinder(scenario: "loading")
        XCTAssertTrue(element(app, "cat.loading").waitForExistence(timeout: Self.timeout))
        XCTAssertFalse(element(app, "cat.image").exists)
        XCTAssertFalse(element(app, "cat.name").exists)
        assertNotHittable(element(app, "cat.next"))
        assertNotHittable(element(app, "cat.favorite"))
        assertNotHittable(element(app, "cat.retry"))
    }

    func testFirstCatIsMiloWithImage() {
        // Loading is asserted in the `loading` scenario: with the 1 s fixture delay the first
        // request can finish while XCUITest is still waiting for the app to become idle.
        let app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        XCTAssertTrue(element(app, "cat.image").exists)
        XCTAssertFalse(element(app, "cat.loading").exists)
        XCTAssertTrue(element(app, "cat.next").isHittable)
        XCTAssertTrue(element(app, "cat.favorite").isHittable)
        XCTAssertFalse(element(app, "cat.error").exists)
    }

    func testNextCyclesLunaLeoMilo() {
        let app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        for id in ["luna", "leo", "milo"] {
            element(app, "cat.next").tap()
            waitForCat(app, id)
        }
    }

    func testNextShowsLoadingAndHidesControls() {
        let app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        element(app, "cat.next").tap()
        XCTAssertTrue(element(app, "cat.loading").exists)
        XCTAssertFalse(element(app, "cat.name").exists)
        assertNotHittable(element(app, "cat.next"))
        assertNotHittable(element(app, "cat.favorite"))
        waitForCat(app, "luna")
    }

    func testFailFirstShowsErrorThenRetryReturnsMilo() {
        let app = launchCatinder(scenario: "fail-first")
        XCTAssertTrue(element(app, "cat.error").waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(element(app, "cat.retry").isHittable)
        XCTAssertFalse(element(app, "cat.name").exists)
        assertNotHittable(element(app, "cat.favorite"))

        element(app, "cat.retry").tap()
        XCTAssertTrue(element(app, "cat.loading").exists)
        assertNotHittable(element(app, "cat.retry"))
        waitForCat(app, "milo")
        XCTAssertFalse(element(app, "cat.error").exists)
        assertNotHittable(element(app, "cat.retry"))
    }

    func testFavoriteStaysHittableAfterSaving() {
        let app = launchCatinder(scenario: "success")
        waitForCat(app, "milo")
        let favorite = element(app, "cat.favorite")
        favorite.tap()
        XCTAssertTrue(favorite.isHittable, "Re-saving must stay possible (idempotent)")
        favorite.tap()
        waitForCat(app, "milo")
    }
}
