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

/// Navigation and favorites-list helpers shared by UI tests.
extension XCTestCase {
    func openFavorites(_ app: XCUIApplication) {
        app.element("nav.favorites").tap()
    }

    func openDiscovery(_ app: XCUIApplication) {
        app.element("nav.discovery").tap()
    }

    /// Asserts the favorites list shows exactly these IDs, top to bottom.
    func assertFavorites(_ app: XCUIApplication, _ ids: [String], file: StaticString = #filePath, line: UInt = #line) {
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
}
