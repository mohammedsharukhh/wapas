import Foundation

/// In-app stand-in for the backend (Settings > Mock mode). Same shapes as docs/api.md.
@MainActor
final class MockBackend {
    static let shared = MockBackend()

    private let demoOrder = Order(
        id: "ORD1499",
        customerId: AppSettings.demoCustomerID,
        brand: "Demo D2C Store",
        productName: "Cotton kurta",
        productDescription: "Indigo blue straight-cut cotton kurta, size M, white thread embroidery at the neck. Brand tags attached.",
        amountRupees: 1499,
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
            verdict = Verdict(match: true, tagsOn: false, damage: "none", used: false, screenPhoto: false,
                              sealNumber: "WP-000123", decision: "partial_refund", confidence: 0.86,
                              reason: "Matches the order, but the brand tag is missing.")
        case "wrong":
            verdict = Verdict(match: false, tagsOn: true, damage: "none", used: false, screenPhoto: false,
                              sealNumber: "WP-000123", decision: "hold", confidence: 0.9,
                              reason: "Colour does not match the ordered indigo kurta.")
        case "screen":
            verdict = Verdict(match: true, tagsOn: true, damage: "none", used: false, screenPhoto: true,
                              sealNumber: "", decision: "hold", confidence: 0.95,
                              reason: "This is a photo of a screen, not the real item.")
        default:
            verdict = Verdict(match: true, tagsOn: true, damage: "none", used: false, screenPhoto: false,
                              sealNumber: "WP-000123", decision: "full_refund", confidence: 0.93,
                              reason: "Matches the order, tags on, no signs of use.")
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
