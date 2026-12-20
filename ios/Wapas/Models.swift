import Foundation

struct Order: Codable, Identifiable, Hashable {
    let id: String
    let customerId: String
    let brand: String
    let productName: String
    let productDescription: String
    let amountRupees: Double
    let paymentMode: String
    let status: String
}

struct Verdict: Codable {
    let match: Bool
    let screenIntact: Bool
    let packagingOk: Bool
    let damage: String            // none | minor | major
    let used: Bool
    let serialMatch: Bool         // IMEI / serial readable and matches the order
    let screenPhoto: Bool
    let sealNumber: String
    let decision: String          // full_refund | partial_refund | hold
    let confidence: Double
    let reason: String
}

struct VerifyResponse: Codable {
    let orderId: String
    let verdict: Verdict
    let creditedRupees: Double
    let walletBalanceRupees: Double
    let aiProvider: String
}

struct WalletTxn: Codable, Hashable {
    let orderId: String
    let amountRupees: Double
    let decision: String
    let reason: String
    let createdAt: String
}

struct Wallet: Codable {
    let customerId: String
    let name: String
    let balanceRupees: Double
    let kyc: String
    let transactions: [WalletTxn]
}

struct Health: Codable {
    let ok: Bool
    let aiProvider: String
}
