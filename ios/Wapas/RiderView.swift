import SwiftUI

// MARK: - Pickup list

struct RiderView: View {
    @State private var pickups: [Order] = []
    @State private var path: [Order] = []
    @State private var errorText: String?
    @State private var isLoading = false
    @State private var showSettings = false
    @AppStorage(AppSettings.Keys.mockMode) private var mockMode = true

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if let errorText { ErrorBanner(text: errorText) }
                    Text("Return pickups")
                        .font(.title3.bold())
                        .foregroundStyle(Brand.navy)
                    if isLoading && pickups.isEmpty {
                        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 40)
                    } else if pickups.isEmpty {
                        emptyState
                    }
                    ForEach(pickups) { order in
                        NavigationLink(value: order) { PickupCard(order: order) }
                            .buttonStyle(.plain)
                    }
                    BuiltForFooter()
                }
                .padding()
            }
            .background(Brand.background.ignoresSafeArea())
            .refreshable { await load() }
            .task { await load() }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Order.self) { order in
                PickupFlowView(order: order) {
                    path.removeAll()
                    Task { await load() }
                }
            }
            .sheet(isPresented: $showSettings, onDismiss: { Task { await load() } }) {
                SettingsView()
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Wordmark()
            Pill(text: "Rider", color: Brand.navy)
            if mockMode { Pill(text: "MOCK", color: Brand.warning) }
            Spacer()
            Menu {
                Button("Reset demo", systemImage: "arrow.counterclockwise") {
                    Task { try? await APIClient.shared.resetDemo(); await load() }
                }
                Button("Settings", systemImage: "gearshape") { showSettings = true }
            } label: {
                Image(systemName: "ellipsis.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Brand.navy)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill").font(.largeTitle).foregroundStyle(Brand.sky)
            Text("No pickups waiting").font(.headline).foregroundStyle(Brand.navy)
            Text("Pull to refresh, or use Reset demo from the menu.")
                .font(.subheadline).foregroundStyle(Brand.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            pickups = try await APIClient.shared.pickups()
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }
}

struct PickupCard: View {
    let order: Order

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "shippingbox.fill")
                .font(.title2)
                .foregroundStyle(Brand.sky)
                .frame(width: 52, height: 52)
                .background(Brand.skySoft, in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 4) {
                Text(order.productName).font(.headline).foregroundStyle(Brand.navy)
                Text(order.id).font(.subheadline).foregroundStyle(Brand.textSecondary)
                HStack(spacing: 6) {
                    Pill(text: order.paymentMode)
                    Pill(text: "Return pickup", color: Brand.navy)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                Text(order.amountRupees.rupees).font(.headline).foregroundStyle(Brand.navy)
                Image(systemName: "chevron.right").foregroundStyle(Brand.textSecondary)
            }
        }
        .card()
    }
}

// MARK: - Pickup flow: OTP -> photos -> checking -> verdict

struct PickupFlowView: View {
    let order: Order
    var onDone: () -> Void

    private enum Stage {
        case form
        case checking
        case verdict(VerifyResponse)
    }

    @State private var stage: Stage = .form
    @State private var otp = ""
    @State private var itemPhoto: UIImage?
    @State private var sealPhoto: UIImage?
    @State private var showItemCamera = false
    @State private var showSealCamera = false
    @State private var errorText: String?

    var body: some View {
        ZStack {
            Brand.background.ignoresSafeArea()
            switch stage {
            case .form:
                form
            case .checking:
                CheckingView()
            case .verdict(let result):
                VerdictView(result: result, onDone: onDone, onReshoot: {
                    itemPhoto = nil
                    sealPhoto = nil
                    withAnimation { stage = .form }
                })
            }
        }
        .navigationTitle(order.id)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isChecking)
        .sheet(isPresented: $showItemCamera) { CameraPicker(image: $itemPhoto).ignoresSafeArea() }
        .sheet(isPresented: $showSealCamera) { CameraPicker(image: $sealPhoto).ignoresSafeArea() }
    }

    private var isChecking: Bool {
        if case .checking = stage { return true }
        return false
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Order summary
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(order.productName).font(.title3.bold()).foregroundStyle(Brand.navy)
                        Spacer()
                        Text(order.amountRupees.rupees).font(.title3.bold()).foregroundStyle(Brand.navy)
                    }
                    Text(order.productDescription).font(.subheadline).foregroundStyle(Brand.textSecondary)
                    HStack(spacing: 6) {
                        Pill(text: "Paid by \(order.paymentMode)")
                        Pill(text: order.brand, color: Brand.navy)
                    }
                }
                .card()

                // Step 1: OTP
                VStack(alignment: .leading, spacing: 12) {
                    StepHeader(number: 1, title: "Return OTP", subtitle: "Ask the customer for the 4-digit code")
                    OTPField(code: $otp)
                }
                .card()

                // Step 2: photos
                VStack(alignment: .leading, spacing: 12) {
                    StepHeader(number: 2, title: "Photos", subtitle: "The phone with its IMEI visible (box label or About screen), then the seal bag")
                    HStack(spacing: 12) {
                        CaptureTile(title: "Phone", required: true, image: itemPhoto) { showItemCamera = true }
                        CaptureTile(title: "Seal bag", required: false, image: sealPhoto) { showSealCamera = true }
                    }
                }
                .card()

                if let errorText { ErrorBanner(text: errorText) }

                Button(action: submit) {
                    Label("Check and refund", systemImage: "sparkles")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(otp.count < 4 || itemPhoto == nil)

                BuiltForFooter()
            }
            .padding()
        }
    }

    private func submit() {
        guard let itemPhoto else { return }
        errorText = nil
        withAnimation { stage = .checking }
        Task {
            do {
                let result = try await APIClient.shared.verifyReturn(
                    orderID: order.id, otp: otp, photo: itemPhoto, sealPhoto: sealPhoto)
                let feedback = UINotificationFeedbackGenerator()
                feedback.notificationOccurred(result.verdict.decision == "hold" ? .warning : .success)
                withAnimation(.spring(duration: 0.5)) { stage = .verdict(result) }
            } catch {
                errorText = error.localizedDescription
                withAnimation { stage = .form }
            }
        }
    }
}

struct StepHeader: View {
    let number: Int
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Brand.sky, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(Brand.navy)
                Text(subtitle).font(.footnote).foregroundStyle(Brand.textSecondary)
            }
        }
    }
}

/// Four boxes over a hidden text field.
struct OTPField: View {
    @Binding var code: String
    var length = 4
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            TextField("", text: $code)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused($focused)
                .foregroundStyle(.clear)
                .tint(.clear)
                .frame(width: 1, height: 1)
                .opacity(0.02)
                .onChange(of: code) { _, newValue in
                    let digits = String(newValue.filter(\.isNumber).prefix(length))
                    if digits != newValue { code = digits }
                    if digits.count == length { focused = false }
                }
            HStack(spacing: 12) {
                ForEach(0..<length, id: \.self) { index in
                    let digit = index < code.count ? String(Array(code)[index]) : ""
                    Text(digit)
                        .font(.title2.bold())
                        .foregroundStyle(Brand.navy)
                        .frame(width: 54, height: 58)
                        .background(Brand.skySoft, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(focused && index == min(code.count, length - 1) ? Brand.sky : Color.clear, lineWidth: 2)
                        )
                }
            }
            .frame(maxWidth: .infinity)
        }
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
    }
}

struct CaptureTile: View {
    let title: String
    let required: Bool
    let image: UIImage?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 130)
                        .clipped()
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "camera.fill").font(.title2).foregroundStyle(Brand.sky)
                        Text(required ? "Required" : "Optional").font(.caption).foregroundStyle(Brand.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 130)
                    .background(Brand.skySoft)
                }
                Text(image == nil ? title : "\(title) ✓  Retake")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(image == nil ? Brand.navy : .white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(image == nil ? Color.white.opacity(0.9) : Brand.navy.opacity(0.75), in: Capsule())
                    .padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Brand.sky.opacity(image == nil ? 0.6 : 0), style: StrokeStyle(lineWidth: 1.5, dash: [6]))
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Checking

struct CheckingView: View {
    private let steps = ["Uploading photos", "Matching model and colour", "Checking screen and IMEI", "Deciding the refund"]
    @State private var current = 0

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                Circle().fill(Brand.skySoft).frame(width: 140, height: 140)
                ProgressView().controlSize(.large).tint(Brand.sky)
            }
            Text("Checking the return").font(.title2.bold()).foregroundStyle(Brand.navy)
            VStack(alignment: .leading, spacing: 12) {
                ForEach(steps.indices, id: \.self) { i in
                    HStack(spacing: 10) {
                        Image(systemName: i < current ? "checkmark.circle.fill" : (i == current ? "circle.dotted" : "circle"))
                            .foregroundStyle(i <= current ? Brand.sky : Brand.textSecondary.opacity(0.5))
                        Text(steps[i])
                            .foregroundStyle(i <= current ? Brand.navy : Brand.textSecondary)
                    }
                }
            }
            .card()
            .padding(.horizontal)
            Spacer()
        }
        .task {
            for i in steps.indices {
                withAnimation { current = i }
                try? await Task.sleep(for: .seconds(1.2))
            }
        }
    }
}

// MARK: - Verdict

struct VerdictView: View {
    let result: VerifyResponse
    var onDone: () -> Void
    var onReshoot: () -> Void
    @State private var appeared = false

    private var v: Verdict { result.verdict }
    private var isHold: Bool { v.decision == "hold" }
    private var color: Color { isHold ? Brand.warning : Brand.success }
    private var title: String {
        switch v.decision {
        case "full_refund": return "Full refund sent"
        case "partial_refund": return "Part refund sent"
        default: return "Refund on hold"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 12) {
                    Image(systemName: isHold ? "hand.raised.fill" : "checkmark")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 104, height: 104)
                        .background(color, in: Circle())
                        .scaleEffect(appeared ? 1 : 0.4)
                        .opacity(appeared ? 1 : 0)
                    Text(title).font(.title.bold()).foregroundStyle(Brand.navy)
                    if !isHold {
                        Text(result.creditedRupees.rupees)
                            .font(.system(size: 44, weight: .heavy, design: .rounded))
                            .foregroundStyle(color)
                        Text("Credited to the customer's wallet").font(.subheadline).foregroundStyle(Brand.textSecondary)
                    }
                    Text(v.reason)
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Brand.navy)
                }
                .frame(maxWidth: .infinity)
                .card()

                VStack(spacing: 10) {
                    CheckRow(label: "Same model and colour", ok: v.match)
                    CheckRow(label: "Screen intact", ok: v.screenIntact)
                    CheckRow(label: "IMEI matches the order", ok: v.serialMatch)
                    CheckRow(label: "Box and accessories", ok: v.packagingOk)
                    CheckRow(label: "No damage", ok: v.damage == "none", detail: v.damage == "none" ? nil : v.damage.capitalized)
                    CheckRow(label: "Real phone, not a photo of a screen", ok: !v.screenPhoto)
                    if !v.sealNumber.isEmpty {
                        HStack {
                            Text("Seal bag").foregroundStyle(Brand.textSecondary)
                            Spacer()
                            Text(v.sealNumber).font(.body.monospaced()).foregroundStyle(Brand.navy)
                        }
                    }
                    HStack {
                        Text("AI confidence").foregroundStyle(Brand.textSecondary)
                        Spacer()
                        Text("\(Int(v.confidence * 100))%").foregroundStyle(Brand.navy)
                    }
                }
                .card()

                if isHold {
                    Button("Re-shoot photos", action: onReshoot).buttonStyle(PrimaryButtonStyle())
                    Button("Back to pickups", action: onDone).buttonStyle(SecondaryButtonStyle())
                } else {
                    Button("Done", action: onDone).buttonStyle(PrimaryButtonStyle())
                }
                Text("Checked by \(result.aiProvider)").font(.caption2).foregroundStyle(Brand.textSecondary)
            }
            .padding()
        }
        .onAppear { withAnimation(.spring(duration: 0.6, bounce: 0.4)) { appeared = true } }
    }
}

struct CheckRow: View {
    let label: String
    let ok: Bool
    var detail: String? = nil

    var body: some View {
        HStack {
            Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(ok ? Brand.success : Brand.danger)
            Text(label).foregroundStyle(Brand.navy)
            Spacer()
            if let detail { Text(detail).foregroundStyle(Brand.textSecondary) }
        }
    }
}
