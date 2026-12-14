import Foundation

enum JiaError: LocalizedError {
    case badURL
    case badStatus(Int)
    case server(String)

    var errorDescription: String? {
        switch self {
        case .badURL:
            return "请求地址无效"
        case .badStatus(let code):
            return "服务返回 HTTP \(code)"
        case .server(let msg):
            return msg
        }
    }
}

/// HTTP client for the legacy jia.360.cn cloud APIs.
/// Cookie based (jia_web_sid), no request signing required.
struct JiaClient {
    static let shared = JiaClient()

    func events(sn: String, day: String) async throws -> [CloudEvent] {
        let parad: [String: Any] = [
            "sn": sn,
            "sday": day,
            "eday": day,
            "page": 0,
            "count": 50,
            "sort": 0,
            "channel_id": "ch_txyyb",
            "taskid": UUID().uuidString.lowercased()
        ]
        let paradData = try JSONSerialization.data(withJSONObject: parad)
        let paradString = String(data: paradData, encoding: .utf8) ?? "{}"
        let body: [String: Any] = ["from": "mpc_ipcam_and", "parad": paradString]
        let bodyData = try JSONSerialization.data(withJSONObject: body)

        // q2 uses a Volcengine private CA that iOS does not trust; plain HTTP is the fallback.
        var lastError: Error = JiaError.badURL
        for base in ["https://q2.jia.360.cn/cloud/getEventList", "http://q2.jia.360.cn/cloud/getEventList"] {
            guard var comps = URLComponents(string: base) else { continue }
            comps.queryItems = [URLQueryItem(name: "lang", value: "zh_CN")]
            guard let url = comps.url else { continue }

            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 20
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("okhttp/3.3.0", forHTTPHeaderField: "User-Agent")
            req.httpBody = bodyData

            do {
                let (data, resp) = try await URLSession.shared.data(for: req)
                let code = (resp as? HTTPURLResponse)?.statusCode ?? -1
                guard code == 200 else { throw JiaError.badStatus(code) }

                let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
                if let err = obj["errorCode"] as? Int, err != 0 {
                    let msg = (obj["errorMsg"] as? String) ?? (obj["errmsg"] as? String) ?? "服务端错误 \(err)"
                    throw JiaError.server(msg)
                }
                let rows = obj["data"] as? [[String: Any]] ?? []
                return rows.compactMap { CloudEvent.parse($0, fallbackSN: sn) }
            } catch {
                lastError = error
                continue
            }
        }
        throw lastError
    }
}
