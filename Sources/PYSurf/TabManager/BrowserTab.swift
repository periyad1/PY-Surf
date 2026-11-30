//
//  BrowserTab.swift
//  PY-Surf
//
//  Satu tab = satu WKWebView beserta status yang ditampilkan di UI
//  (judul, URL, loading, back/forward).
//

import Foundation
import Observation
import WebKit

@MainActor
@Observable
final class BrowserTab: NSObject, Identifiable {
    let id = UUID()
    let webView: WKWebView

    private(set) var title: String = "Tab Baru"
    private(set) var url: URL?
    private(set) var isLoading = false
    private(set) var progress: Double = 0
    private(set) var canGoBack = false
    private(set) var canGoForward = false

    /// True jika halaman dimuat lewat HTTPS.
    var isSecure: Bool { url?.scheme?.lowercased() == "https" }

    @ObservationIgnored weak var manager: TabManager?
    @ObservationIgnored private var observations: [NSKeyValueObservation] = []

    init(configuration: WKWebViewConfiguration, manager: TabManager?) {
        self.webView = WKWebView(frame: .zero, configuration: configuration)
        self.manager = manager
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true   // swipe trackpad
        webView.allowsMagnification = true                   // pinch zoom

        observeWebView()
    }

    func load(_ url: URL) {
        webView.load(URLRequest(url: url))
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
            title = webView.url?.host() ?? "Tab Baru"
        }
        url = webView.url
        isLoading = webView.isLoading
        progress = webView.estimatedProgress
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
    }
}

// MARK: - WKNavigationDelegate

extension BrowserTab: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let url = webView.url else { return }
        manager?.history.record(url: url, title: webView.title ?? "")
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
        let tab = manager.newTab(configuration: configuration)
        return tab.webView
    }

    func webViewDidClose(_ webView: WKWebView) {
        manager?.close(self)
    }
}
