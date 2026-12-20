import Foundation
import UIKit

enum APIError: LocalizedError {
    case server(String)
    var errorDescription: String? {
        if case .server(let msg) = self { return msg }
        return nil
    }
}

struct APIClient {
    static let shared = APIClient()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    func pickups() async throws -> [Order] {
        try await get("pickups")
    }

    func wallet(_ customerID: String) async throws -> Wallet {
        try await get("wallet/\(customerID)")
    }

    func verifyReturn(orderID: String, otp: String, photo: UIImage, sealPhoto: UIImage?) async throws -> VerifyResponse {
        var form = MultipartForm()
        form.addField("otp", otp)
        form.addJPEG("photo", photo)
        if let sealPhoto { form.addJPEG("seal_photo", sealPhoto) }
        var req = URLRequest(url: Config.baseURL.appendingPathComponent("returns/\(orderID)/verify"))
        req.httpMethod = "POST"
        req.timeoutInterval = 60
        req.setValue("multipart/form-data; boundary=\(form.boundary)", forHTTPHeaderField: "Content-Type")
        req.httpBody = form.finish()
        return try await send(req)
    }

    func resetDemo() async throws {
        var req = URLRequest(url: Config.baseURL.appendingPathComponent("demo/reset"))
        req.httpMethod = "POST"
        _ = try await URLSession.shared.data(for: req)
    }

    // MARK: - helpers

    private func get<T: Decodable>(_ path: String) async throws -> T {
        try await send(URLRequest(url: Config.baseURL.appendingPathComponent(path)))
    }

    private func send<T: Decodable>(_ req: URLRequest) async throws -> T {
        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            let detail = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["detail"] as? String
            throw APIError.server(detail ?? "Server error \(http.statusCode)")
        }
        return try decoder.decode(T.self, from: data)
    }
}

/// Small multipart/form-data builder.
struct MultipartForm {
    let boundary = "wapas-\(UUID().uuidString)"
    private var body = Data()

    mutating func addField(_ name: String, _ value: String) {
        body.append("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".data(using: .utf8)!)
    }

    mutating func addJPEG(_ name: String, _ image: UIImage) {
        let data = image.resizedForUpload().jpegData(compressionQuality: 0.8) ?? Data()
        body.append("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"; filename=\"\(name).jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(data)
        body.append("\r\n".data(using: .utf8)!)
    }

    mutating func finish() -> Data {
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        return body
    }
}

extension UIImage {
    /// Longest side 1600px keeps uploads small and fast on venue Wi-Fi.
    func resizedForUpload(maxSide: CGFloat = 1600) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxSide else { return self }
        let scale = maxSide / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: newSize).image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}
