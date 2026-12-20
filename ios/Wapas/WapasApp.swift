import SwiftUI

@main
struct WapasApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                RiderView()
                    .tabItem { Label("Rider", systemImage: "shippingbox") }
                CustomerView()
                    .tabItem { Label("Customer", systemImage: "wallet.pass") }
            }
        }
    }
}
