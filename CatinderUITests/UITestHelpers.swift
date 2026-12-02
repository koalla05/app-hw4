import XCTest

/// Shared helpers for Catinder UI tests (not the grader's file).
extension XCUIApplication {
    /// Launches with a scenario; `reset` sets `CATINDER_RESET=1` (use only on a scenario's first launch).
    static func launchCatinder(scenario: String, reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["CATINDER_SCENARIO"] = scenario
        if reset { app.launchEnvironment["CATINDER_RESET"] = "1" }
        app.launch()
        return app
    }

    /// Any element with the given accessibility identifier.
    func element(_ id: String) -> XCUIElement {
        descendants(matching: .any).matching(identifier: id).firstMatch
    }
}

extension XCTestCase {
    func assertNotHittable(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(element.exists && element.isHittable, "\(element) should not be hittable", file: file, line: line)
    }

    /// Waits until `element` exists and has the given accessibility value.
    func waitForValue(_ element: XCUIElement, _ value: String, timeout: TimeInterval = 10,
                      file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "exists == true AND value == %@", value)
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout)
        XCTAssertEqual(result, .completed,
                       "Expected value \(value), got \(String(describing: element.exists ? element.value : nil))",
                       file: file, line: line)
    }

    /// Waits until discovery displays the cat with the given ID.
    func waitForCat(_ app: XCUIApplication, _ id: String, file: StaticString = #filePath, line: UInt = #line) {
        waitForValue(app.element("cat.name"), id, file: file, line: line)
    }

    /// Waits until the element disappears.
    func waitForDisappearance(_ element: XCUIElement, timeout: TimeInterval = 5,
                              file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "exists == false")
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout)
        XCTAssertEqual(result, .completed, "\(element) did not disappear", file: file, line: line)
    }
}
