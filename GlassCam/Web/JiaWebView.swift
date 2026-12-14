import SwiftUI
import WebKit

/// Thin WKWebView wrapper that also harvests session cookies and device SNs.
struct JiaWebView: UIViewRepresentable {
    let url: URL
    var scanSNs: Bool = false
    var onCookies: (([HTTPCookie]) -> Void)?
    var onSNs: (([String]) -> Void)?

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.load(URLRequest(url: url))

        context.coordinator.webView = webView
        if scanSNs { context.coordinator.startScan() }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        coordinator.stopScan()
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        private let parent: JiaWebView
        weak var webView: WKWebView?
        private var timer: Timer?

        init(_ parent: JiaWebView) {
            self.parent = parent
        }

        func startScan() {
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
                self?.scan()
            }
        }

        func stopScan() {
            timer?.invalidate()
            timer = nil
        }

        private func scan() {
            guard let webView else { return }
            let js = """
            Array.from(new Set((((document.documentElement.innerText)||'') + ' ' + ((document.documentElement.innerHTML)||'')).match(/\\b360\\d{8}\\b/g) || []))
            """
            webView.evaluateJavaScript(js) { [weak self] result, _ in
                guard let self, let list = result as? [String], !list.isEmpty else { return }
                DispatchQueue.main.async {
                    self.parent.onSNs?(list)
                }
            }
        }

        private func syncCookies(from webView: WKWebView) {
            webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
                guard let self else { return }
                DispatchQueue.main.async {
                    self.parent.onCookies?(cookies)
                }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            syncCookies(from: webView)
            if parent.scanSNs { scan() }
        }

        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
            syncCookies(from: webView)
        }

        /// 360 登录页部分按钮使用 target=_blank，WKWebView 默认不处理，这里改为当前页加载。
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
            }
            return nil
        }
    }
}