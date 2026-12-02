import XCTest

/// End-to-end tests of the discovery screen against the real fixture service.
final class DiscoveryUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private func launch(scenario: String, reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["CATINDER_SCENARIO"] = scenario
        if reset { app.launchEnvironment["CATINDER_RESET"] = "1" }
        app.launch()
        return app
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func assertNotHittable(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(element.exists && element.isHittable, "\(element) should not be hittable", file: file, line: line)
    }

    /// Waits until `cat.name` is shown with the given cat ID as its accessibility value.
    private func waitForCat(_ app: XCUIApplication, _ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let name = element(app, "cat.name")
        let predicate = NSPredicate(format: "exists == true AND value == %@", id)
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: name)], timeout: 10)
        XCTAssertEqual(result, .completed, "Expected cat \(id), got \(String(describing: name.exists ? name.value : nil))", file: file, line: line)
    }

    func testLoadingStateHidesCatAndControls() {
        let app = launch(scenario: "loading")
        XCTAssertTrue(element(app, "cat.loading").waitForExistence(timeout: 5))
        XCTAssertFalse(element(app, "cat.image").exists)
        XCTAssertFalse(element(app, "cat.name").exists)
        assertNotHittable(element(app, "cat.next"))
        assertNotHittable(element(app, "cat.favorite"))
        assertNotHittable(element(app, "cat.retry"))
    }

    func testFirstCatIsMiloWithImage() {
        // Loading is asserted in the `loading` scenario: with the 1 s fixture delay the first
        // request can finish while XCUITest is still waiting for the app to become idle.
        let app = launch(scenario: "success")
        waitForCat(app, "milo")
        XCTAssertTrue(element(app, "cat.image").exists)
        XCTAssertFalse(element(app, "cat.loading").exists)
        XCTAssertTrue(element(app, "cat.next").isHittable)
        XCTAssertTrue(element(app, "cat.favorite").isHittable)
        XCTAssertFalse(element(app, "cat.error").exists)
    }

    func testNextCyclesLunaLeoMilo() {
        let app = launch(scenario: "success")
        waitForCat(app, "milo")
        for id in ["luna", "leo", "milo"] {
            element(app, "cat.next").tap()
            waitForCat(app, id)
        }
    }

    func testNextShowsLoadingAndHidesControls() {
        let app = launch(scenario: "success")
        waitForCat(app, "milo")
        element(app, "cat.next").tap()
        XCTAssertTrue(element(app, "cat.loading").exists)
        XCTAssertFalse(element(app, "cat.name").exists)
        assertNotHittable(element(app, "cat.next"))
        assertNotHittable(element(app, "cat.favorite"))
        waitForCat(app, "luna")
    }

    func testFailFirstShowsErrorThenRetryReturnsMilo() {
        let app = launch(scenario: "fail-first")
        XCTAssertTrue(element(app, "cat.error").waitForExistence(timeout: 10))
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
        let app = launch(scenario: "success")
        waitForCat(app, "milo")
        let favorite = element(app, "cat.favorite")
        favorite.tap()
        XCTAssertTrue(favorite.isHittable, "Re-saving must stay possible (idempotent)")
        favorite.tap()
        waitForCat(app, "milo")
    }
}
