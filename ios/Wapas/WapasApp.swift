import SwiftUI

@main
struct WapasApp: App {
    init() {
        AppSettings.registerDefaults()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct MainTabs: View {
    var body: some View {
        TabView {
            RiderView()
                .tabItem { Label("Rider", systemImage: "shippingbox.fill") }
            CustomerView()
                .tabItem { Label("Customer", systemImage: "wallet.pass.fill") }
        }
        .tint(Brand.sky)
    }
}
