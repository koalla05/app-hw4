import Foundation

/// Reads the launch environment set by the grader / UI tests and builds app dependencies.
struct AppEnvironment {
    enum Scenario: String {
        case success
        case loading
        case failFirst = "fail-first"
    }

    /// `nil` when no (or an unknown) scenario was given; the app then runs offline with the fixture.
    let scenario: Scenario?
    /// `true` when `CATINDER_RESET=1`: persisted state must be cleared before the first screen.
    let shouldReset: Bool

    init(environment: [String: String] = ProcessInfo.processInfo.environment) {
        scenario = environment["CATINDER_SCENARIO"].flatMap(Scenario.init(rawValue:))
        shouldReset = environment["CATINDER_RESET"] == "1"
    }

    /// Always a **new** fixture service; only `fail-first` fails its first request.
    func makeCatService() -> CatService {
        FixtureCatService(failFirst: scenario == .failFirst)
    }
}
