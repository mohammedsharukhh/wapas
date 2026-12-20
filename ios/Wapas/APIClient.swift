import Foundation
import UIKit

enum APIError: LocalizedError {
    case server(String)

    var errorDescription: String? {
        switch self {
        case .server(let message): return message
        }
    }
}

/// Talks to the FastAPI backend (docs/api.md), or to MockBackend when mock mode is on.
@MainActor
struct APIClient {
    static let shared = APIClient()

    private var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }

    func health() async throws -> Health {
        if AppSettings.mockMode { return Health(ok: true, aiProvider: "mock (in app)") }
        return try await get("health")
    }

    func pickups() async throws -> [Order] {
        if AppSettings.mockMode { return MockBackend.shared.pickups() }
        return try await get("pickups")
    }

    func wallet(_ customerID: String) async throws -> Wallet {
        if AppSettings.mockMode { return MockBackend.shared.wallet() }
        return try await get("wallet/\(customerID)")
    }

    func verifyReturn(orderID: String, otp: String, photo: UIImage, sealPhoto: UIImage?) async throws -> VerifyResponse {
        if AppSettings.mockMode { return try await MockBackend.shared.verify(orderID: orderID, otp: otp) }

        var form = MultipartForm()
        form.addField("otp", otp)
        form.addJPEG("photo", photo)
        if let sealPhoto { form.addJPEG("seal_photo", sealPhoto) }

        var req = URLRequest(url: AppSettings.baseURL.appendingPathComponent("returns/\(orderID)/verify"))
        req.httpMethod = "POST"
        req.timeoutInterval = 60
        req.setValue("multipart/form-data; boundary=\(form.boundary)", forHTTPHeaderField: "Content-Type")
        req.httpBody = form.finish()
        return try await send(req)
    }

    func resetDemo() async throws {
        if AppSettings.mockMode { MockBackend.shared.reset(); return }
        var req = URLRequest(url: AppSettings.baseURL.appendingPathComponent("demo/reset"))
        req.httpMethod = "POST"
        _ = try await URLSession.shared.data(for: req)
    }

    // MARK: - Helpers

    private func get<T: Decodable>(_ path: String) async throws -> T {
        var req = URLRequest(url: AppSettings.baseURL.appendingPathComponent(path))
        req.timeoutInterval = 10
        return try await send(req)
    }

    private func send<T: Decodable>(_ req: URLRequest) async throws -> T {
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await URLSession.shared.data(for: req)
        } catch {
            throw APIError.server("Can't reach the backend at \(AppSettings.baseURL.absoluteString). Check Settings, or turn on mock mode.")
        }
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
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
    }

    mutating func addJPEG(_ name: String, _ image: UIImage) {
        let data = image.resizedForUpload().jpegData(compressionQuality: 0.8) ?? Data()
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"; filename=\"\(name).jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".utf8))
        body.append(data)
        body.append(Data("\r\n".utf8))
    }

    mutating func finish() -> Data {
        body.append(Data("--\(boundary)--\r\n".utf8))
        return body
    }
}

extension UIImage {
    /// Longest side 1600px keeps uploads quick on venue Wi-Fi.
    func resizedForUpload(maxSide: CGFloat = 1600) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxSide else { return self }
        let scale = maxSide / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: newSize).image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}
