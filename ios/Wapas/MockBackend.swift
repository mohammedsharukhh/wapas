import Foundation

/// In-app stand-in for the backend (Settings > Mock mode). Same shapes as docs/api.md.
@MainActor
final class MockBackend {
    static let shared = MockBackend()

    // Edit to match the phone you demo (the backend's copy is backend/app/demo_config.py).
    private let demoOrder = Order(
        id: "ORD1001",
        customerId: AppSettings.demoCustomerID,
        brand: "Demo Electronics Store",
        productName: "iPhone 15 (128 GB, Black)",
        productDescription: "Apple iPhone 15, 128 GB, Black. Screen and back glass intact. Original box with the USB-C cable.",
        amountRupees: 69900,
        paymentMode: "COD",
        status: "return_requested"
    )
    private var settled = false
    private var balance: Double = 0
    private var txns: [WalletTxn] = []

    func pickups() -> [Order] { settled ? [] : [demoOrder] }

    func wallet() -> Wallet {
        Wallet(customerId: AppSettings.demoCustomerID, name: "Priya", balanceRupees: balance, kyc: "otp_basic", transactions: txns)
    }

    func verify(orderID: String, otp: String) async throws -> VerifyResponse {
        guard otp == "4821" else { throw APIError.server("Wrong return OTP") }
        guard !settled else { throw APIError.server("Return already settled") }
        try await Task.sleep(for: .seconds(3))   // feels like a real model call

        let verdict: Verdict
        switch AppSettings.mockVerdict {
        case "partial":
            verdict = Verdict(match: true, screenIntact: true, packagingOk: true, damage: "none", used: false,
                              serialMatch: false, screenPhoto: false, sealNumber: "WP-000123",
                              decision: "partial_refund", confidence: 0.88,
                              reason: "Matches the order, but the IMEI isn't visible, so the rest comes after the hub check.")
        case "wrong":
            verdict = Verdict(match: false, screenIntact: true, packagingOk: true, damage: "none", used: false,
                              serialMatch: false, screenPhoto: false, sealNumber: "WP-000123",
                              decision: "hold", confidence: 0.9,
                              reason: "This is a different model from the one ordered.")
        case "screen":
            verdict = Verdict(match: true, screenIntact: true, packagingOk: true, damage: "none", used: false,
                              serialMatch: false, screenPhoto: true, sealNumber: "",
                              decision: "hold", confidence: 0.95,
                              reason: "This is a photo of another screen, not the real phone.")
        default:
            verdict = Verdict(match: true, screenIntact: true, packagingOk: true, damage: "none", used: false,
                              serialMatch: true, screenPhoto: false, sealNumber: "WP-000123",
                              decision: "full_refund", confidence: 0.93,
                              reason: "Same model and colour, screen intact, IMEI matches the order.")
        }

        let credit: Double
        switch verdict.decision {
        case "full_refund": credit = demoOrder.amountRupees
        case "partial_refund": credit = demoOrder.amountRupees / 2
        default: credit = 0
        }
        if verdict.decision != "hold" {
            settled = true
            balance += credit
        }
        txns.insert(WalletTxn(orderId: orderID, amountRupees: credit, decision: verdict.decision,
                              reason: verdict.reason, createdAt: "now"), at: 0)
        return VerifyResponse(orderId: orderID, verdict: verdict, creditedRupees: credit,
                              walletBalanceRupees: balance, aiProvider: "mock (in app)")
    }

    func reset() {
        settled = false
        balance = 0
        txns = []
    }
}
