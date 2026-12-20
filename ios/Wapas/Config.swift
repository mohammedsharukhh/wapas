import Foundation

enum Config {
    /// Simulator: http://127.0.0.1:8000
    /// Real iPhone: your laptop's Wi-Fi IP, e.g. http://192.168.1.20:8000 (same network)
    static let baseURL = URL(string: "http://127.0.0.1:8000")!
    static let demoOrderID = "ORD1499"
    static let demoCustomerID = "CUST1"
}
