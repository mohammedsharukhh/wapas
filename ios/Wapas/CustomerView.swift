import SwiftUI

struct CustomerView: View {
    @State private var wallet: Wallet?
    @State private var shownBalance: Double = 0
    @State private var justCredited = false
    @State private var errorText: String?

    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text("Paytm Wallet (sandbox)").font(.subheadline).foregroundStyle(.secondary)
                    Text("₹\(Int(shownBalance))")
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .contentTransition(.numericText(value: shownBalance))
                    if justCredited {
                        Label("Refund received", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background(RoundedRectangle(cornerRadius: 20).fill(Color.blue.opacity(0.1)))
                .scaleEffect(justCredited ? 1.04 : 1)

                List(wallet?.transactions ?? [], id: \.self) { t in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(t.decision.replacingOccurrences(of: "_", with: " ").capitalized).font(.headline)
                            Text(t.reason).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(t.amountRupees > 0 ? "+₹\(Int(t.amountRupees))" : "₹0")
                            .foregroundStyle(t.amountRupees > 0 ? .green : .secondary)
                    }
                }
                .listStyle(.plain)
                if let errorText { Text(errorText).font(.footnote).foregroundStyle(.red) }
            }
            .padding()
            .navigationTitle("Hi \(wallet?.name ?? "")")
            .task { await load() }
            .onReceive(timer) { _ in Task { await load() } }
        }
    }

    private func load() async {
        do {
            let w = try await APIClient.shared.wallet(Config.demoCustomerID)
            let increased = w.balanceRupees > shownBalance
            wallet = w
            errorText = nil
            withAnimation(.spring(duration: 0.8)) {
                shownBalance = w.balanceRupees
                if increased { justCredited = true }
            }
            if increased {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                try? await Task.sleep(for: .seconds(3))
                withAnimation { justCredited = false }
            }
        } catch {
            errorText = error.localizedDescription
        }
    }
}
