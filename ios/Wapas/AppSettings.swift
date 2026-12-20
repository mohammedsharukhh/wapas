import Foundation

/// Settings live in UserDefaults so they can be changed in the app (gear icon) without rebuilding.
enum AppSettings {
    enum Keys {
        static let baseURL = "wapas.baseURL"
        static let mockMode = "wapas.mockMode"
        static let mockVerdict = "wapas.mockVerdict"
    }

    /// Simulator: http://127.0.0.1:8000. Real iPhone: the laptop's Wi-Fi IP, e.g. http://192.168.1.20:8000
    static let defaultBaseURL = "http://127.0.0.1:8000"
    static let demoCustomerID = "CUST1"

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            Keys.baseURL: defaultBaseURL,
            Keys.mockMode: true,        // works with no backend; turn off in Settings for the real demo
            Keys.mockVerdict: "ok",
        ])
    }

    static var baseURL: URL {
        let raw = (UserDefaults.standard.string(forKey: Keys.baseURL) ?? defaultBaseURL)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return URL(string: raw) ?? URL(string: defaultBaseURL)!
    }

    static var mockMode: Bool { UserDefaults.standard.bool(forKey: Keys.mockMode) }

    /// ok | partial | wrong | screen
    static var mockVerdict: String { UserDefaults.standard.string(forKey: Keys.mockVerdict) ?? "ok" }
}
