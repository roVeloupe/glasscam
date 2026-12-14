import Foundation

struct LiveTicket {
    let streamURL: URL
    let playKey: String?
}

extension JiaClient {
    /// Web player bootstrap: /app/playV2 returns relayStream + playKey.
    /// Requires a real web session (jia_web_sid), not the App's q5 session.
    func liveTicket(sn: String) async throws -> LiveTicket {
        var comps = URLComponents(string: "https://my.jia.360.cn/app/playV2")
        let taskid = String(Int(Date().timeIntervalSince1970 * 1000))
        comps?.queryItems = [
            URLQueryItem(name: "taskid", value: taskid),
            URLQueryItem(name: "from", value: "mpc_ipcam_web"),
            URLQueryItem(name: "sn", value: sn),
            URLQueryItem(name: "mode", value: "0")
        ]
        guard let url = comps?.url else { throw JiaError.badURL }

        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36",
                     forHTTPHeaderField: "User-Agent")
        req.setValue("https://my.jia.360.cn/web/myList", forHTTPHeaderField: "Referer")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let cookies = HTTPCookieStorage.shared.cookies(for: url), !cookies.isEmpty {
            for (key, value) in HTTPCookie.requestHeaderFields(with: cookies) {
                req.setValue(value, forHTTPHeaderField: key)
            }
        }

        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? -1
        guard code == 200 else { throw JiaError.badStatus(code) }

        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let errCode = intValue(obj["errorCode"]) ?? 0
        if errCode != 0 {
            if errCode == 452 {
                throw JiaError.server("网页会话已失效，请到「我的」重新登录一次")
            }
            let msg = (obj["errorMsg"] as? String) ?? "开流失败 (\(errCode))"
            throw JiaError.server(msg)
        }

        guard let relay = obj["relayStream"] as? String, !relay.isEmpty,
              let stream = URL(string: "https://flv-live.jia.360.cn/live_jia_personal/\(relay).flv") else {
            throw JiaError.server("接口没有返回 relayStream")
        }
        let key = (obj["playKey"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        return LiveTicket(streamURL: stream, playKey: key)
    }

    private func intValue(_ any: Any?) -> Int? {
        if let n = any as? NSNumber { return n.intValue }
        if let s = any as? String { return Int(s) }
        return nil
    }
}