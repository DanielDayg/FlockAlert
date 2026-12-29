import Foundation
import UIKit

/// Uploads a camera-report photo to imgbb and returns a permanent public URL.
///
/// The app has no backend, so to let the reviewer actually SEE a reported camera
/// (and approve the real ones into a future update) we host the photo on imgbb and
/// pass the durable link along in the ntfy report alert. Best-effort: if no key is
/// configured or the upload fails, we return nil and the report still lands locally.
struct ImageUploadService {
    static let shared = ImageUploadService()

    private let endpoint = "https://api.imgbb.com/1/upload"

    /// Returns a public image URL, or nil if hosting isn't configured/available.
    func upload(_ image: UIImage) async -> String? {
        let key = AppConfiguration.imgbbAPIKey
        guard !key.isEmpty else { return nil }
        // Downscale a touch so uploads are fast and well under imgbb's limit.
        guard let data = image.jpegData(compressionQuality: 0.7) else { return nil }
        let base64 = data.base64EncodedString()

        guard let url = URL(string: "\(endpoint)?key=\(key)") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        // Form-encode the base64 payload.
        var comps = URLComponents()
        comps.queryItems = [URLQueryItem(name: "image", value: base64)]
        request.httpBody = comps.percentEncodedQuery?.data(using: .utf8)

        do {
            let (respData, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            // { "data": { "url": "https://i.ibb.co/....jpg", ... }, "success": true }
            if let json = try? JSONSerialization.jsonObject(with: respData) as? [String: Any],
               let dataObj = json["data"] as? [String: Any],
               let link = dataObj["url"] as? String {
                return link
            }
            return nil
        } catch {
            return nil
        }
    }
}
