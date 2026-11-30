//
//  BrowserTab.swift
//  PY-Surf
//
//  Satu tab = satu WKWebView beserta status yang ditampilkan di UI.
//  Juga menangani unduhan, popup, upload file, dialog JavaScript,
//  halaman error, dan pemulihan saat proses web crash.
//

import AppKit
import Foundation
import Observation
import WebKit

@MainActor
@Observable
final class BrowserTab: NSObject, Identifiable {
    let id = UUID()
    let webView: BrowserWebView

    private(set) var title: String = ""
    private(set) var url: URL?
    private(set) var isLoading = false
    private(set) var progress: Double = 0
    private(set) var canGoBack = false
    private(set) var canGoForward = false
    private(set) var isShowingErrorPage = false

    /// True jika halaman dimuat lewat HTTPS (dan bukan halaman error).
    var isSecure: Bool { url?.scheme?.lowercased() == "https" && !isShowingErrorPage }

    @ObservationIgnored weak var manager: TabManager?

    /// Diaktifkan sesaat oleh menu klik kanan "Unduh …": permintaan jendela baru
    /// berikutnya diunduh, bukan dibuka sebagai tab.
    @ObservationIgnored private var downloadsNextNewWindow = false
    @ObservationIgnored private var observations: [NSKeyValueObservation] = []
    @ObservationIgnored private var isLoadingErrorPage = false

    init(configuration: WKWebViewConfiguration, manager: TabManager?) {
        self.webView = BrowserWebView(frame: .zero, configuration: configuration)
        self.manager = manager
        super.init()

        title = tr("Tab Baru", "New Tab")
        webView.tab = self
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true   // swipe trackpad
        webView.allowsMagnification = true                   // pinch zoom

        observeWebView()
        applyContentBlocker()
    }

    func load(_ url: URL) {
        webView.load(URLRequest(url: url))
    }

    /// Dipanggil menu klik kanan "Unduh …" sebelum menjalankan aksi "buka di jendela baru".
    func downloadNextNewWindowRequest() {
        downloadsNextNewWindow = true
        // Pengaman: jika WebKit tidak jadi meminta jendela baru, batalkan setelah 2 detik.
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard let self, self.downloadsNextNewWindow else { return }
            self.downloadsNextNewWindow = false
            self.manager?.services.downloads.reportFailure(
                filename: tr("Unduhan", "Download"),
                message: tr("Unduhan tidak dimulai: WebKit tidak mengirim alamatnya.",
                            "The download didn't start: WebKit didn't provide the address."),
                isPrivate: self.manager?.isPrivate ?? false
            )
        }
    }

    /// Memasang / melepas daftar blokir pelacak sesuai pengaturan.
    func applyContentBlocker() {
        let controller = webView.configuration.userContentController
        controller.removeAllContentRuleLists()
        if let blocker = manager?.services.contentBlocker, blocker.isEnabled, let list = blocker.ruleList {
            controller.add(list)
        }
    }

    // MARK: - Sinkronisasi status dari WKWebView (KVO)

    private func observeWebView() {
        observations = [
            webView.observe(\.title) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.syncState() }
            },
            webView.observe(\.url) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.syncState() }
            },
            webView.observe(\.isLoading) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.syncState() }
            },
            webView.observe(\.estimatedProgress) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.syncState() }
            },
            webView.observe(\.canGoBack) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.syncState() }
            },
            webView.observe(\.canGoForward) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.syncState() }
            },
        ]
    }

    private func syncState() {
        if let pageTitle = webView.title, !pageTitle.isEmpty {
            title = pageTitle
        } else {
            title = webView.url?.host() ?? tr("Tab Baru", "New Tab")
        }
        url = webView.url
        isLoading = webView.isLoading
        progress = webView.estimatedProgress
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
    }

    // MARK: - Halaman error

    private func showErrorPage(for error: Error) {
        let nsError = error as NSError
        Log.navigation.info("gagal muat: \(nsError.domain, privacy: .public) \(nsError.code) \(nsError.localizedDescription, privacy: .public)")
        // Bukan error sungguhan: navigasi dibatalkan, atau berubah menjadi unduhan.
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 { return }

        let failingURL = (nsError.userInfo[NSURLErrorFailingURLErrorKey] as? URL) ?? webView.url
        isLoadingErrorPage = true
        webView.loadHTMLString(ErrorPage.html(for: nsError, url: failingURL), baseURL: failingURL)
    }
}

// MARK: - WKNavigationDelegate

extension BrowserTab: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        let download = navigationAction.shouldPerformDownload
        Log.navigation.debug("action \(navigationAction.request.url?.absoluteString ?? "-", privacy: .public) download=\(download)")
        return download ? .download : .allow
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        let response = navigationResponse.response
        var policy: WKNavigationResponsePolicy = navigationResponse.canShowMIMEType ? .allow : .download
        if let http = response as? HTTPURLResponse,
           let disposition = http.value(forHTTPHeaderField: "Content-Disposition"),
           disposition.lowercased().hasPrefix("attachment") {
            policy = .download
        }
        Log.navigation.info("response \(response.url?.absoluteString ?? "-", privacy: .public) mime=\(response.mimeType ?? "-", privacy: .public) canShow=\(navigationResponse.canShowMIMEType) → \(policy == .download ? "UNDUH" : "tampilkan", privacy: .public)")
        return policy
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        Log.download.info("didBecome (action) manager=\(self.manager != nil)")
        manager?.services.downloads.track(download, isPrivate: manager?.isPrivate ?? false)
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        Log.download.info("didBecome (response) manager=\(self.manager != nil)")
        manager?.services.downloads.track(download, isPrivate: manager?.isPrivate ?? false)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        // Navigasi berikutnya setelah loadHTMLString adalah halaman error itu sendiri.
        isShowingErrorPage = isLoadingErrorPage
        isLoadingErrorPage = false
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard !isShowingErrorPage else { return }
        manager?.tabDidFinishLoading(self)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showErrorPage(for: error)
    }

    /// Jika proses konten web crash, cukup muat ulang tab ini —
    /// aplikasi dan tab lain tetap berjalan.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

// MARK: - WKUIDelegate

extension BrowserTab: WKUIDelegate {
    /// Link `target="_blank"` dan `window.open()` dibuka sebagai tab baru.
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let manager else { return nil }

        if downloadsNextNewWindow {
            Log.download.info("menu klik kanan → unduh \(navigationAction.request.url?.absoluteString ?? "-", privacy: .public)")
            downloadsNextNewWindow = false
            let downloads = manager.services.downloads
            let isPrivate = manager.isPrivate
            webView.startDownload(using: navigationAction.request) { download in
                downloads.track(download, isPrivate: isPrivate)
            }
            return nil
        }

        let tab = manager.newTab(configuration: configuration)
        return tab.webView
    }

    func webViewDidClose(_ webView: WKWebView) {
        manager?.close(self)
    }

    /// `<input type="file">`: tampilkan panel pilih file.
    func webView(
        _ webView: WKWebView,
        runOpenPanelWith parameters: WKOpenPanelParameters,
        initiatedByFrame frame: WKFrameInfo
    ) async -> [URL]? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection

        let response: NSApplication.ModalResponse
        if let window = webView.window {
            response = await panel.beginSheetModal(for: window)
        } else {
            response = panel.runModal()
        }
        return response == .OK ? panel.urls : nil
    }

    /// `alert()` dari halaman web.
    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo
    ) async {
        _ = await showDialog(message: message, host: frame.securityOrigin.host, withCancel: false)
    }

    /// `confirm()` dari halaman web.
    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo
    ) async -> Bool {
        await showDialog(message: message, host: frame.securityOrigin.host, withCancel: true)
    }

    private func showDialog(message: String, host: String, withCancel: Bool) async -> Bool {
        let alert = NSAlert()
        alert.messageText = host.isEmpty ? tr("Pesan dari halaman", "Message from the page") : tr("Pesan dari \(host)", "Message from \(host)")
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        if withCancel { alert.addButton(withTitle: tr("Batal", "Cancel")) }

        let response: NSApplication.ModalResponse
        if let window = webView.window {
            response = await alert.beginSheetModal(for: window)
        } else {
            response = alert.runModal()
        }
        return response == .alertFirstButtonReturn
    }
}
