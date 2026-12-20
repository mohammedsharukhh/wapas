import SwiftUI

/// Paytm-style palette: light blue + navy on white cards. Not the Paytm logo; Wapas has its own text wordmark.
enum Brand {
    static let navy = Color(red: 0 / 255, green: 46 / 255, blue: 110 / 255)          // #002E6E
    static let sky = Color(red: 0 / 255, green: 186 / 255, blue: 242 / 255)          // #00BAF2
    static let skySoft = Color(red: 230 / 255, green: 247 / 255, blue: 253 / 255)    // #E6F7FD
    static let background = Color(red: 245 / 255, green: 247 / 255, blue: 250 / 255) // #F5F7FA
    static let textSecondary = Color(red: 102 / 255, green: 112 / 255, blue: 133 / 255)
    static let success = Color(red: 18 / 255, green: 161 / 255, blue: 94 / 255)
    static let warning = Color(red: 232 / 255, green: 135 / 255, blue: 0 / 255)
    static let danger = Color(red: 214 / 255, green: 64 / 255, blue: 64 / 255)
}

/// Text wordmark: "wa" in navy, "pas" in light blue.
struct Wordmark: View {
    var size: CGFloat = 28

    var body: some View {
        HStack(spacing: 0) {
            Text("wa").foregroundStyle(Brand.navy)
            Text("pas").foregroundStyle(Brand.sky)
        }
        .font(.system(size: size, weight: .heavy, design: .rounded))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Wapas")
    }
}

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Brand.navy.opacity(0.07), radius: 10, x: 0, y: 3)
    }
}

extension View {
    func card() -> some View { modifier(CardModifier()) }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PrimaryButtonBody(configuration: configuration)
    }

    private struct PrimaryButtonBody: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(isEnabled ? Brand.sky : Brand.sky.opacity(0.35), in: Capsule())
                .scaleEffect(configuration.isPressed ? 0.98 : 1)
        }
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Brand.navy)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Capsule().stroke(Brand.navy.opacity(0.25), lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Small rounded label, e.g. "COD", "MOCK".
struct Pill: View {
    let text: String
    var color: Color = Brand.sky

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.12), in: Capsule())
    }
}

struct ErrorBanner: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline)
            .foregroundStyle(Brand.danger)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Brand.danger.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct BuiltForFooter: View {
    var body: some View {
        Text("Built for Paytm Build for India · sandbox demo")
            .font(.caption2)
            .foregroundStyle(Brand.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
    }
}

extension Double {
    /// Indian rupee style, e.g. ₹69,900.
    var rupees: String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "en_IN")
        f.maximumFractionDigits = 0
        return "₹" + (f.string(from: NSNumber(value: self)) ?? String(Int(self)))
    }
}
