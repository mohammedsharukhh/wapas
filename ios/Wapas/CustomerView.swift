import SwiftUI

/// Customer side: wallet balance that animates up when the refund lands. Polls every 2 seconds.
struct CustomerView: View {
    @State private var wallet: Wallet?
    @State private var shownBalance: Double = 0
    @State private var justCredited = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Wordmark()
                        Pill(text: "Customer", color: Brand.navy)
                        Spacer()
                    }

                    balanceCard

                    if let errorText { ErrorBanner(text: errorText) }

                    Text("Refunds").font(.title3.bold()).foregroundStyle(Brand.navy)
                    if (wallet?.transactions ?? []).isEmpty {
                        Text("No refunds yet. Return a parcel and it lands here.")
                            .font(.subheadline)
                            .foregroundStyle(Brand.textSecondary)
                            .card()
                    }
                    ForEach(wallet?.transactions ?? [], id: \.self) { t in
                        TxnRow(txn: t)
                    }
                    BuiltForFooter()
                }
                .padding()
            }
            .background(Brand.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .task {
                while !Task.isCancelled {
                    await load()
                    try? await Task.sleep(for: .seconds(2))
                }
            }
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Hi \(wallet?.name ?? "there")").font(.headline).foregroundStyle(.white.opacity(0.9))
            Text("Wallet balance (sandbox)").font(.subheadline).foregroundStyle(.white.opacity(0.75))
            Text(shownBalance.rupees)
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText(value: shownBalance))
            if justCredited {
                Label("Refund received", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Brand.navy)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.white, in: Capsule())
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [Brand.navy, Brand.sky], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .scaleEffect(justCredited ? 1.03 : 1)
        .shadow(color: Brand.navy.opacity(0.2), radius: 12, y: 6)
    }

    private func load() async {
        do {
            let w = try await APIClient.shared.wallet(AppSettings.demoCustomerID)
            let increased = w.balanceRupees > shownBalance
            wallet = w
            errorText = nil
            withAnimation(.spring(duration: 0.9)) {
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

struct TxnRow: View {
    let txn: WalletTxn

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: txn.amountRupees > 0 ? "arrow.down.left" : "hand.raised.fill")
                .foregroundStyle(txn.amountRupees > 0 ? Brand.success : Brand.warning)
                .frame(width: 40, height: 40)
                .background((txn.amountRupees > 0 ? Brand.success : Brand.warning).opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(Brand.navy)
                Text(txn.reason).font(.caption).foregroundStyle(Brand.textSecondary).lineLimit(2)
            }
            Spacer()
            Text(txn.amountRupees > 0 ? "+" + txn.amountRupees.rupees : "₹0")
                .font(.headline)
                .foregroundStyle(txn.amountRupees > 0 ? Brand.success : Brand.textSecondary)
        }
        .card()
    }

    private var title: String {
        switch txn.decision {
        case "full_refund": return "Refund for \(txn.orderId)"
        case "partial_refund": return "Part refund for \(txn.orderId)"
        default: return "Refund on hold"
        }
    }
}
