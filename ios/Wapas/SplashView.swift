import SwiftUI

/// Shown for about 1.5 s on launch, then fades into the tabs.
/// The system launch screen (Info > Launch Screen) uses the same navy and white mark, so the hand-off is seamless.
struct SplashView: View {
    @State private var logoIn = false
    @State private var textIn = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Brand.navy, Brand.sky], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            VStack(spacing: 20) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 128, height: 128)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    .shadow(color: .black.opacity(0.25), radius: 16, y: 8)
                    .scaleEffect(logoIn ? 1 : 0.6)
                    .rotationEffect(.degrees(logoIn ? 0 : -90))
                    .opacity(logoIn ? 1 : 0)
                VStack(spacing: 6) {
                    Text("wapas")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Parcel back, money right away")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .opacity(textIn ? 1 : 0)
                .offset(y: textIn ? 0 : 12)
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.7, bounce: 0.35)) { logoIn = true }
            withAnimation(.easeOut(duration: 0.5).delay(0.35)) { textIn = true }
        }
    }
}

/// Splash first, then the main tabs.
struct RootView: View {
    @State private var showSplash = true

    var body: some View {
        ZStack {
            MainTabs()
            if showSplash {
                SplashView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation(.easeInOut(duration: 0.4)) { showSplash = false }
        }
    }
}
