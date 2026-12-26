import Combine
import UIKit
import WebKit

struct BrowserLoadError: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

/// Owns one WKWebView for one account space. The web view's configuration
/// points at a persistent, per-profile WKWebsiteDataStore, so this controller
/// never has to read, copy or synchronise cookies manually.
final class BrowserController: NSObject, ObservableObject {
    let webView: WKWebView

    @Published private(set) var currentURLString: String = ""
    @Published private(set) var pageTitle: String = ""
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var isLoading = false
    @Published private(set) var estimatedProgress: Double = 0
    @Published private(set) var loadError: BrowserLoadError?

    private(set) var homeURL: URL
    private var lastRequestedURL: URL?
    private var observations: [NSKeyValueObservation] = []

    init(profileID: UUID, homeURL: URL) {
        self.homeURL = homeURL
        self.lastRequestedURL = homeURL

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore(forIdentifier: profileID)
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.allowsInlineMediaPlayback = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        self.webView = webView
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.scrollView.keyboardDismissMode = .interactive
        webView.scrollView.backgroundColor = .white
        webView.backgroundColor = .white

        observeWebView()
        currentURLString = homeURL.absoluteString
        load(homeURL)
    }

    deinit {
        observations.forEach { $0.invalidate() }
    }

    // MARK: - Browser actions

    func load(_ url: URL) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            return
        }
        lastRequestedURL = url
        loadError = nil
        webView.load(URLRequest(url: url))
    }

    func setHomeURL(_ url: URL) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            return
        }
        homeURL = url
    }

    func loadHome() {
        load(homeURL)
    }

    func reload() {
        loadError = nil
        if webView.url == nil {
            load(lastRequestedURL ?? homeURL)
        } else {
            webView.reload()
        }
    }

    func retry() {
        load(lastRequestedURL ?? webView.url ?? homeURL)
    }

    func goBack() {
        guard webView.canGoBack else { return }
        webView.goBack()
    }

    func goForward() {
        guard webView.canGoForward else { return }
        webView.goForward()
    }

    func stopLoading() {
        webView.stopLoading()
        isLoading = false
    }

    /// Clears every WebKit data type for this profile only, then returns to the
    /// profile's home page. The account-space record itself is preserved.
    func clearWebsiteData(completion: @escaping () -> Void = {}) {
        let dataStore = webView.configuration.websiteDataStore
        dataStore.removeData(
            ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
            modifiedSince: .distantPast
        ) { [weak self] in
            DispatchQueue.main.async {
                self?.loadHome()
                completion()
            }
        }
    }

    // MARK: - Observation

    private func observeWebView() {
        observations = [
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                self?.estimatedProgress = view.estimatedProgress
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
                self?.canGoBack = view.canGoBack
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] view, _ in
                self?.canGoForward = view.canGoForward
            },
            webView.observe(\.title, options: [.new]) { [weak self] view, _ in
                self?.pageTitle = view.title ?? ""
            },
            webView.observe(\.url, options: [.new]) { [weak self] view, _ in
                self?.currentURLString = view.url?.absoluteString ?? ""
            }
        ]
    }

    // MARK: - Errors

    private func handleFailure(_ error: Error) {
        let nsError = error as NSError
        // Cancelled loads and policy-interrupted navigations are normal.
        if nsError.code == NSURLErrorCancelled || nsError.code == 102 {
            isLoading = false
            return
        }
        isLoading = false
        loadError = BrowserLoadError(
            title: "网页无法打开",
            message: Self.friendlyMessage(for: nsError)
        )
    }

    private static func friendlyMessage(for error: NSError) -> String {
        guard error.domain == NSURLErrorDomain else {
            return error.localizedDescription
        }
        switch error.code {
        case NSURLErrorNotConnectedToInternet:
            return "当前没有网络连接，请检查网络后重试。"
        case NSURLErrorTimedOut:
            return "页面加载超时，请稍后重试。"
        case NSURLErrorCannotFindHost:
            return "找不到这个网站，请检查网址是否填写正确。"
        case NSURLErrorCannotConnectToHost:
            return "暂时无法连接到这个网站，请稍后重试。"
        case NSURLErrorNetworkConnectionLost:
            return "网络连接中断了，请检查网络后重试。"
        case NSURLErrorSecureConnectionFailed:
            return "无法与这个网站建立安全连接。"
        default:
            return error.localizedDescription
        }
    }
}

// MARK: - WKNavigationDelegate

extension BrowserController: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "http" || scheme == "https" {
            if navigationAction.targetFrame == nil || navigationAction.targetFrame?.isMainFrame == true {
                lastRequestedURL = url
            }
            decisionHandler(.allow)
            return
        }

        if scheme == "about" || scheme == "data" || scheme == "blob" {
            decisionHandler(.allow)
            return
        }

        // tel:, mailto:, weixin://, itms-apps: and similar links belong to the
        // system. They are never loaded inside the isolated web view.
        decisionHandler(.cancel)
        DispatchQueue.main.async {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        loadError = nil
        isLoading = true
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        loadError = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        loadError = nil
        estimatedProgress = 1
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        handleFailure(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        isLoading = false
        loadError = BrowserLoadError(
            title: "网页已停止响应",
            message: "网页内容进程已中断。重新加载后通常可以恢复，账号的登录状态不会受影响。"
        )
    }
}

// MARK: - WKUIDelegate

extension BrowserController: WKUIDelegate {
    /// Turns links that ask for a new window into navigation in this same
    /// isolated web view, instead of silently ignoring them.
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let url = navigationAction.request.url else { return nil }
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "http" || scheme == "https" || scheme == "about" || scheme == "data" || scheme == "blob" {
            webView.load(navigationAction.request)
        } else {
            DispatchQueue.main.async {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default) { _ in
            completionHandler()
        })
        presentInTopViewController(alert, fallback: completionHandler)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
            completionHandler(false)
        })
        alert.addAction(UIAlertAction(title: "好", style: .default) { _ in
            completionHandler(true)
        })
        presentInTopViewController(alert, fallback: { completionHandler(false) })
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { field in
            field.text = defaultText
        }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
            completionHandler(nil)
        })
        alert.addAction(UIAlertAction(title: "好", style: .default) { [weak alert] _ in
            completionHandler(alert?.textFields?.first?.text)
        })
        presentInTopViewController(alert, fallback: { completionHandler(nil) })
    }

    private func presentInTopViewController(
        _ alert: UIAlertController,
        fallback: @escaping () -> Void
    ) {
        guard let presenter = Self.topViewController() else {
            fallback()
            return
        }
        presenter.present(alert, animated: true)
    }

    private static func topViewController() -> UIViewController? {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })

        guard var top = window?.rootViewController else { return nil }
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
}
