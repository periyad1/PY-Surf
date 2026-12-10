//
//  BrowserTab.swift
//  PY-Surf
//
//  Satu tab = satu WKWebView beserta status yang ditampilkan di UI.
//  Juga menangani unduhan, popup, upload file, dialog JavaScript,
//  halaman error, pemulihan saat proses web crash, zoom per situs,
//  print, dan "tidur" (tab tidak aktif dilepas dari memori).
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

    /// Tab sedang "tidur": halamannya dilepas dari memori dan dimuat lagi saat dibuka.
    private(set) var isSuspended = false
    /// Disematkan: tampil ringkas di kiri, tidak bisa ditutup, tersimpan di workspace sampai dilepas.
    var isPinned = false
    /// Zoom halaman saat ini (1.0 = 100%).
    private(set) var zoom: Double = 1.0
    /// Data artikel ilmiah di halaman ini (nil jika bukan artikel / belum dibaca).
    private(set) var article: ArticleInfo?
    /// Jenis isi halaman utama (mis. "text/html", "application/pdf").
    private(set) var mainMIMEType: String?
    /// True jika tab sedang menampilkan dokumen PDF.
    var isPDF: Bool { !isSuspended && mainMIMEType == "application/pdf" }

    /// Alamat yang ditampilkan: alamat asli juga saat tab sedang tidur.
    var displayURL: URL? { isSuspended ? suspendedURL : url }

    /// True jika halaman dimuat lewat HTTPS (dan bukan halaman error).
    var isSecure: Bool { displayURL?.scheme?.lowercased() == "https" && !isShowingErrorPage }

    /// Kapan tab terakhir dilihat (untuk menidurkan tab tidak aktif).
    @ObservationIgnored var lastActive = Date()
    @ObservationIgnored private var suspendedURL: URL?

    @ObservationIgnored weak var manager: TabManager?

    /// Host form login yang terdeteksi di halaman ini (untuk tombol 🔑 di address bar).
    private(set) var loginFormHost: String?
    /// Frame tempat form login berada (bisa iframe).
    @ObservationIgnored private(set) var loginFormFrame: WKFrameInfo?
    /// Login dua langkah: nama pengguna yang diketik di halaman sebelumnya.
    @ObservationIgnored var pendingUsername: (domain: String, value: String, date: Date)?
    /// Isi otomatis sudah dicoba di halaman ini (tidak ditanya Touch ID berulang kali).
    @ObservationIgnored var autoFillAttempted = false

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

    func noteLoginForm(host: String, frame: WKFrameInfo) {
        // Form di halaman utama lebih diutamakan daripada iframe pihak lain.
        if loginFormFrame?.isMainFrame == true, !frame.isMainFrame, loginFormHost != nil { return }
        loginFormHost = host
        loginFormFrame = frame
    }

    // MARK: - Tidur (hemat RAM)

    /// Untuk restore sesi: tab dibuat tanpa memuat halaman; dimuat saat pertama dibuka.
    func prepareSuspended(url: URL, title: String?) {
        suspendedURL = url
        isSuspended = true
        if let title, !title.isEmpty {
            self.title = title
        } else {
            self.title = url.host() ?? url.absoluteString
        }
    }

    /// Lepaskan halaman dari memori jika aman: tidak memutar media, tidak memakai
    /// kamera/mikrofon, dan bukan sedang memuat.
    func suspendIfIdle(allowSelected: Bool = false) async {
        guard !isSuspended, !isLoading, !isShowingErrorPage,
              let current = webView.url,
              let scheme = current.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return }
        let media = await webView.requestMediaPlaybackState()
        guard media != .playing,
              webView.cameraCaptureState == .none,
              webView.microphoneCaptureState == .none,
              !isSuspended, allowSelected || manager?.selectedID != id,
              manager?.splitTabID != id else { return }   // tab di split view sedang tampil

        suspendedURL = current
        isSuspended = true
        isLoading = false
        progress = 0
        Log.navigation.info("tab ditidurkan: \(current.host() ?? "-", privacy: .public)")
        if let blank = URL(string: "about:blank") {
            webView.load(URLRequest(url: blank))
        }
    }

    /// Bangunkan tab: kembali ke halaman semula (riwayat back/forward tetap ada).
    func resumeIfSuspended() {
        guard isSuspended, let target = suspendedURL else { return }
        isSuspended = false
        suspendedURL = nil
        if webView.url?.absoluteString == "about:blank",
           let back = webView.backForwardList.backItem, back.url == target {
            webView.go(to: back)
        } else {
            load(target)
        }
    }

    // MARK: - Zoom & print

    /// Terapkan zoom yang diingat untuk situs ini.
    func applySiteZoom() {
        guard let settings = manager?.services.settings else { return }
        let value = settings.zoom(for: webView.url)
        if abs(webView.pageZoom - value) > 0.001 {
            webView.pageZoom = value
        }
        zoom = value
    }

    /// larger: true = perbesar, false = perkecil, nil = kembali ke 100%.
    func changeZoom(larger: Bool?) {
        guard let settings = manager?.services.settings, !isSuspended else { return }
        let value = larger.map { BrowserSettings.nextZoom(after: zoom, larger: $0) } ?? 1.0
        settings.setZoom(value, for: webView.url)
        manager?.siteZoomDidChange()
    }

    func printPage() {
        guard let window = webView.window, !isSuspended else { return }
        let info = (NSPrintInfo.shared.copy() as? NSPrintInfo) ?? NSPrintInfo.shared
        info.horizontalPagination = .fit
        info.verticalPagination = .automatic
        info.isHorizontallyCentered = true
        info.isVerticallyCentered = false
        let operation = webView.printOperation(with: info)
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        operation.view?.frame = webView.bounds
        operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
    }

    // MARK: - Unduhan dari menu klik kanan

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
        // Saat tidur, halaman about:blank tidak boleh menimpa judul & alamat asli.
        if isSuspended {
            isLoading = false
            progress = 0
            return
        }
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
        if navigationResponse.isForMainFrame, navigationResponse.canShowMIMEType {
            mainMIMEType = response.mimeType
        }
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

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        applySiteZoom()
        article = nil
        loginFormHost = nil
        loginFormFrame = nil
        autoFillAttempted = false
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard !isShowingErrorPage, !isSuspended else { return }
        manager?.tabDidFinishLoading(self)
        // Baca data artikel; situs yang memuat isi belakangan (mis. Scopus) dicoba lagi.
        let loadedURL = webView.url
        Task { [weak self] in
            for delay in [0.0, 2.5, 6.0] {
                if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
                guard let self, self.webView.url == loadedURL, !self.isSuspended else { return }
                // Highlight tersimpan dipasang lagi (aman diulang; yang sudah ada dilewati).
                await self.restoreHighlights()
                if self.article == nil, let info = await self.detectArticle(), info.isArticle {
                    self.article = info
                    self.checkScholarlyStatus()
                }
            }
        }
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
        // Halaman yang menutup dirinya sendiri (window.close) tidak boleh menghapus tab yang disematkan.
        guard !isPinned else { return }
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
