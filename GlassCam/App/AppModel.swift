import Foundation
import Observation
import WebKit

@MainActor
@Observable
final class AppModel {
    var isLoggedIn = false
    var cookieCount = 0
    var knownSNs: [String] = []
    var cameras: [Camera] = []
    var isLoadingDevices = false
    var deviceError: String?
    var selectedTab = 0
    var events: [CloudEvent] = []
    var isLoading = false
    var errorText: String?
    var selectedSN: String = ""
    var lastQueryDay: Date = Date()

    private let snStoreKey = "glasscam.known.sns"

    init() {
        knownSNs = UserDefaults.standard.stringArray(forKey: snStoreKey) ?? []
    }

    func bootstrap() async {
        await refreshSession()
    }

    func refreshSession() async {
        let cookies = await Self.webCookies()
        apply(cookies: cookies)
    }

    func ingest(cookies: [HTTPCookie]) {
        apply(cookies: cookies)
    }

    func addSNs(_ list: [String]) {
        var changed = false
        for sn in list where !knownSNs.contains(sn) {
            knownSNs.append(sn)
            changed = true
        }
        if changed { persist() }
    }

    func addSN(_ raw: String) {
        let sn = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard sn.count >= 8, !knownSNs.contains(sn) else { return }
        knownSNs.append(sn)
        persist()
    }

    func removeSN(_ sn: String) {
        knownSNs.removeAll { $0 == sn }
        if selectedSN == sn { selectedSN = knownSNs.first ?? "" }
        persist()
    }

    func logout() async {
        let store = WKWebsiteDataStore.default()
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            store.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                             modifiedSince: .distantPast) {
                cont.resume()
            }
        }
        HTTPCookieStorage.shared.removeCookies(since: .distantPast)
        isLoggedIn = false
        cookieCount = 0
        events = []
        cameras = []
        deviceError = nil
        errorText = nil
    }

    var selectedCamera: Camera? {
        cameras.first { $0.sn == selectedSN }
    }

    func loadDevices() async {
        guard isLoggedIn else { return }
        isLoadingDevices = true
        deviceError = nil
        defer { isLoadingDevices = false }
        do {
            cameras = try await JiaClient.shared.devices()
            addSNs(cameras.map(\.sn))
            if selectedSN.isEmpty { selectedSN = cameras.first?.sn ?? "" }
        } catch {
            cameras = []
            deviceError = error.localizedDescription
        }
    }

    func loadEvents() async {
        let sn = selectedSN
        guard !sn.isEmpty else {
            errorText = "请先选择或添加设备序列号"
            return
        }
        isLoading = true
        errorText = nil
        defer { isLoading = false }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current

        do {
            events = try await JiaClient.shared.events(sn: sn, day: formatter.string(from: lastQueryDay))
        } catch {
            events = []
            errorText = error.localizedDescription
        }
    }

    // MARK: - Private

    private func apply(cookies: [HTTPCookie]) {
        let jia = cookies.filter { $0.domain.contains("360.cn") }
        for cookie in jia {
            HTTPCookieStorage.shared.setCookie(cookie)
        }
        cookieCount = jia.count
        isLoggedIn = jia.contains { $0.name == "jia_web_sid" && !$0.value.isEmpty }
    }

    private func persist() {
        UserDefaults.standard.set(knownSNs, forKey: snStoreKey)
    }

    private static func webCookies() async -> [HTTPCookie] {
        await withCheckedContinuation { cont in
            WKWebsiteDataStore.default().httpCookieStore.getAllCookies { cookies in
                cont.resume(returning: cookies)
            }
        }
    }
}