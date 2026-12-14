import Foundation

extension JiaClient {
    /// 设备列表来自服务端渲染的 myList 页面：window.__ipcs_data = [...]
    func devices() async throws -> [Camera] {
        guard let url = URL(string: "https://my.jia.360.cn/web/myList") else { throw JiaError.badURL }

        var req = URLRequest(url: url)
        req.timeoutInterval = 20
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36",
                     forHTTPHeaderField: "User-Agent")
        req.setValue("https://my.jia.360.cn/web/index", forHTTPHeaderField: "Referer")
        if let cookies = HTTPCookieStorage.shared.cookies(for: url), !cookies.isEmpty {
            for (key, value) in HTTPCookie.requestHeaderFields(with: cookies) {
                req.setValue(value, forHTTPHeaderField: key)
            }
        }

        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? -1
        guard code == 200 else { throw JiaError.badStatus(code) }
        guard let html = String(data: data, encoding: .utf8) else {
            throw JiaError.server("设备页不是 UTF-8 文本")
        }

        let pattern = #"window\.__ipcs_data\s*=\s*(\[[\s\S]*?\]);"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
              let range = Range(match.range(at: 1), in: html) else {
            throw JiaError.server("未找到 __ipcs_data，可能被重定向到登录页")
        }

        let json = String(html[range])
        guard let jsonData = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: jsonData),
              let rows = object as? [[String: Any]] else {
            throw JiaError.server("设备 JSON 解析失败")
        }
        return rows.compactMap(parseCamera)
    }

    private func parseCamera(_ raw: [String: Any]) -> Camera? {
        guard let sn = raw["sn"] as? String, !sn.isEmpty else { return nil }
        let extend = raw["extend"] as? [String: Any] ?? [:]
        let status = intValue(raw["status"]) ?? 1
        return Camera(
            sn: sn,
            title: (raw["title"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? sn,
            model: raw["model"] as? String ?? "",
            thumbnail: raw["thumbnail"] as? String,
            online: status == 0,
            cloudStatus: intValue(raw["cloudStatus"]) ?? 0,
            sdSize: int64Value(extend["sd_size"]) ?? 0
        )
    }

    private func intValue(_ any: Any?) -> Int? {
        if let n = any as? NSNumber { return n.intValue }
        if let s = any as? String { return Int(s) }
        return nil
    }

    private func int64Value(_ any: Any?) -> Int64? {
        if let n = any as? NSNumber { return n.int64Value }
        if let s = any as? String { return Int64(s) }
        return nil
    }
}