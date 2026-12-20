import SwiftUI

struct RiderView: View {
    @State private var pickups: [Order] = []
    @State private var selected: Order?
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            List(pickups) { order in
                Button { selected = order } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(order.productName).font(.headline)
                        Text("\(order.id) · ₹\(Int(order.amountRupees)) · \(order.paymentMode)")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .overlay {
                if pickups.isEmpty {
                    ContentUnavailableView("No pickups", systemImage: "shippingbox",
                                           description: Text(errorText ?? "Pull to refresh"))
                }
            }
            .navigationTitle("Return pickups")
            .toolbar {
                Button("Reset demo") { Task { try? await APIClient.shared.resetDemo(); await load() } }
            }
            .refreshable { await load() }
            .task { await load() }
            .navigationDestination(item: $selected) { order in
                PickupView(order: order) { Task { await load() } }
            }
        }
    }

    private func load() async {
        do { pickups = try await APIClient.shared.pickups(); errorText = nil }
        catch { errorText = error.localizedDescription }
    }
}

extension Order: Hashable {
    static func == (l: Order, r: Order) -> Bool { l.id == r.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

struct PickupView: View {
    let order: Order
    var onDone: () -> Void

    @State private var otp = ""
    @State private var itemPhoto: UIImage?
    @State private var sealPhoto: UIImage?
    @State private var showItemCamera = false
    @State private var showSealCamera = false
    @State private var isChecking = false
    @State private var result: VerifyResponse?
    @State private var errorText: String?

    var body: some View {
        Form {
            Section("Order") {
                Text(order.productName).font(.headline)
                Text(order.productDescription).font(.footnote).foregroundStyle(.secondary)
                Text("₹\(Int(order.amountRupees)) · paid by \(order.paymentMode)")
            }
            Section("Return OTP from customer") {
                TextField("4-digit OTP", text: $otp).keyboardType(.numberPad)
            }
            Section("Photos") {
                photoRow("Item photo", image: itemPhoto) { showItemCamera = true }
                photoRow("Seal bag (optional)", image: sealPhoto) { showSealCamera = true }
            }
            Section {
                Button {
                    Task { await check() }
                } label: {
                    HStack { Spacer(); if isChecking { ProgressView() } else { Text("Check and refund") }; Spacer() }
                }
                .disabled(otp.count < 4 || itemPhoto == nil || isChecking)
            }
            if let errorText { Section { Text(errorText).foregroundStyle(.red) } }
            if let result { VerdictSection(result: result) }
        }
        .navigationTitle(order.id)
        .sheet(isPresented: $showItemCamera) { CameraPicker(image: $itemPhoto).ignoresSafeArea() }
        .sheet(isPresented: $showSealCamera) { CameraPicker(image: $sealPhoto).ignoresSafeArea() }
    }

    private func photoRow(_ title: String, image: UIImage?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                if let image {
                    Image(uiImage: image).resizable().scaledToFill().frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    Image(systemName: "camera")
                }
            }
        }
    }

    private func check() async {
        guard let itemPhoto else { return }
        isChecking = true; errorText = nil; result = nil
        defer { isChecking = false }
        do {
            result = try await APIClient.shared.verifyReturn(orderID: order.id, otp: otp, photo: itemPhoto, sealPhoto: sealPhoto)
            onDone()
        } catch {
            errorText = error.localizedDescription
        }
    }
}

struct VerdictSection: View {
    let result: VerifyResponse

    var body: some View {
        let v = result.verdict
        Section("AI verdict") {
            Label(title, systemImage: icon).font(.title3.bold()).foregroundStyle(color)
            Text(v.reason)
            LabeledContent("Matches order", value: v.match ? "Yes" : "No")
            LabeledContent("Tags on", value: v.tagsOn ? "Yes" : "No")
            LabeledContent("Damage", value: v.damage)
            LabeledContent("Screen photo", value: v.screenPhoto ? "Yes" : "No")
            if !v.sealNumber.isEmpty { LabeledContent("Seal", value: v.sealNumber) }
            LabeledContent("Credited", value: "₹\(Int(result.creditedRupees))")
        }
    }

    private var title: String {
        switch result.verdict.decision {
        case "full_refund": return "Full refund sent"
        case "partial_refund": return "Part refund sent"
        default: return "Refund on hold"
        }
    }
    private var icon: String { result.verdict.decision == "hold" ? "hand.raised.fill" : "checkmark.seal.fill" }
    private var color: Color { result.verdict.decision == "hold" ? .orange : .green }
}
