import XCTest

/// Base class for Catinder's own UI tests, holding the shared helpers.
///
/// The helpers deliberately live in this subclass instead of extensions on `XCTestCase` /
/// `XCUIApplication`: the grader compiles its own `HW4GradingTests.swift` into this same
/// target, and a helper with the same name in a global extension would fail the build.
/// `HW4GradingTests` derives from `XCTestCase` directly, so it never sees these members.
class CatinderUITestCase: XCTestCase {
    /// Generous default wait. CI simulators can be very slow (a single element query took
    /// 4–25 s on a GitHub runner); waits return as soon as the condition holds, so a long
    /// timeout costs nothing on a fast machine.
    static let timeout: TimeInterval = 20
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    // MARK: - Launching and finding elements

    /// Launches with a scenario; `reset` sets `CATINDER_RESET=1` (use only on a scenario's first launch).
    func launchCatinder(scenario: String, reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["CATINDER_SCENARIO"] = scenario
        if reset { app.launchEnvironment["CATINDER_RESET"] = "1" }
        app.launch()
        return app
    }

    /// Any element with the given accessibility identifier.
    func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    // MARK: - Assertions and waiting

    func assertNotHittable(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(element.exists && element.isHittable, "\(element) should not be hittable", file: file, line: line)
    }

    /// Waits until `element` exists and has the given accessibility value.
    func waitForValue(_ element: XCUIElement, _ value: String, timeout: TimeInterval = CatinderUITestCase.timeout,
                      file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "exists == true AND value == %@", value)
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout)
        XCTAssertEqual(result, .completed,
                       "Expected value \(value), got \(String(describing: element.exists ? element.value : nil))",
                       file: file, line: line)
    }

    /// Waits until discovery displays the cat with the given ID.
    func waitForCat(_ app: XCUIApplication, _ id: String, file: StaticString = #filePath, line: UInt = #line) {
        waitForValue(element(app, "cat.name"), id, file: file, line: line)
    }

    /// Waits until the element disappears.
    func waitForDisappearance(_ element: XCUIElement, timeout: TimeInterval = CatinderUITestCase.timeout,
                              file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "exists == false")
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout)
        XCTAssertEqual(result, .completed, "\(element) did not disappear", file: file, line: line)
    }

    // MARK: - Navigation and favorites

    func openFavorites(_ app: XCUIApplication) {
        element(app, "nav.favorites").tap()
    }

    func openDiscovery(_ app: XCUIApplication) {
        element(app, "nav.discovery").tap()
    }

    /// Asserts the favorites list shows exactly these IDs, top to bottom.
    func assertFavorites(_ app: XCUIApplication, _ ids: [String], file: StaticString = #filePath, line: UInt = #line) {
        if ids.isEmpty {
            XCTAssertTrue(element(app, "favorites.empty").waitForExistence(timeout: Self.timeout), file: file, line: line)
            return
        }
        XCTAssertFalse(element(app, "favorites.empty").exists, file: file, line: line)
        var previousY = -CGFloat.infinity
        for id in ids {
            let row = element(app, "favorite.\(id)")
            XCTAssertTrue(row.waitForExistence(timeout: Self.timeout), "favorite.\(id) missing", file: file, line: line)
            XCTAssertEqual(row.value as? String, id, file: file, line: line)
            XCTAssertTrue(element(app, "favorite.remove.\(id)").isHittable, file: file, line: line)
            XCTAssertGreaterThan(row.frame.minY, previousY, "\(id) out of order", file: file, line: line)
            previousY = row.frame.minY
        }
        for id in ["milo", "luna", "leo"] where !ids.contains(id) {
            XCTAssertFalse(element(app, "favorite.\(id)").exists, "favorite.\(id) should be absent", file: file, line: line)
        }
    }
}
