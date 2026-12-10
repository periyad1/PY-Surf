//
//  ReaderView.swift
//  PY-Surf
//
//  Tampilan Mode Baca: teks artikel bersih di atas halaman aslinya.
//  Penampilnya tidak menjalankan JavaScript halaman dan tidak menyimpan cookie.
//

import AppKit
import SwiftUI
import WebKit

struct ReaderOverlay: View {
    var manager: TabManager
    let article: ReaderArticle

    @AppStorage("readerFontSize") private var fontSize = 19
    @AppStorage("readerTheme") private var themeRaw = ReaderTheme.light.rawValue
    @AppStorage("readerSerif") private var serif = true

    private var theme: ReaderTheme { ReaderTheme(rawValue: themeRaw) ?? .light }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Label(tr("Mode Baca", "Reader"), systemImage: "doc.plaintext")
                    .font(.headline)
                Spacer()
                Button {
                    fontSize = max(13, fontSize - 1)
                } label: {
                    Image(systemName: "textformat.size.smaller")
                }
                .help(tr("Perkecil huruf", "Smaller text"))
                .accessibilityLabel(tr("Perkecil huruf", "Smaller text"))
                Button {
                    fontSize = min(32, fontSize + 1)
                } label: {
                    Image(systemName: "textformat.size.larger")
                }
                .help(tr("Perbesar huruf", "Larger text"))
                .accessibilityLabel(tr("Perbesar huruf", "Larger text"))
                Button(serif ? "Serif" : "Sans") { serif.toggle() }
                    .help(tr("Ganti jenis huruf", "Switch typeface"))
                Picker("", selection: $themeRaw) {
                    ForEach(ReaderTheme.allCases) { item in
                        Text(item.title).tag(item.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Button {
                    manager.saveReaderPDF()
                } label: {
                    Image(systemName: "arrow.down.doc")
                }
                .help(tr("Simpan Mode Baca sebagai PDF (⇧⌘S)", "Save Reader as PDF (⇧⌘S)"))
                .accessibilityLabel(tr("Simpan sebagai PDF", "Save as PDF"))
                Button(tr("Tutup", "Close")) { manager.readerArticle = nil }
                    .keyboardShortcut(.cancelAction)
                    .help(tr("Kembali ke halaman asli (esc atau ⌥⌘R)", "Back to the original page (esc or ⌥⌘R)"))
            }
            .buttonStyle(.borderless)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.bar)

            Divider()

            ReaderWebView(article: article, theme: theme, fontSize: fontSize, serif: serif) { url in
                manager.readerArticle = nil
                manager.open(url)
            }
        }
    }
}

private struct ReaderWebView: NSViewRepresentable {
    let article: ReaderArticle
    let theme: ReaderTheme
    let fontSize: Int
    let serif: Bool
    let onOpenLink: (URL) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onOpenLink: onOpenLink) }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        load(webView, context: context)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.onOpenLink = onOpenLink
        if context.coordinator.loadedURL != article.pageURL || context.coordinator.loadedTitle != article.title {
            load(webView, context: context)
            return
        }
        // Tema & ukuran huruf diganti tanpa memuat ulang (posisi baca tetap).
        let family = serif
            ? "ui-serif, 'New York', 'Iowan Old Style', Georgia, serif"
            : "-apple-system, BlinkMacSystemFont, 'Helvetica Neue', sans-serif"
        let js = "document.body.className='\(theme.rawValue)';document.body.style.fontSize='\(fontSize)px';document.body.style.fontFamily=\"\(family)\";"
        webView.evaluateJavaScript(js) { _, error in
            if error != nil { load(webView, context: context) }
        }
    }

    private func load(_ webView: WKWebView, context: Context) {
        context.coordinator.loadedURL = article.pageURL
        context.coordinator.loadedTitle = article.title
        let html = Reader.html(for: article, theme: theme, fontSize: fontSize, serif: serif)
        webView.loadHTMLString(html, baseURL: article.pageURL)
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        var onOpenLink: (URL) -> Void
        var loadedURL: URL?
        var loadedTitle: String?

        init(onOpenLink: @escaping (URL) -> Void) { self.onOpenLink = onOpenLink }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            // Tautan yang diklik dibuka di tab (halaman asli), bukan di tampilan baca.
            guard navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url else {
                return .allow
            }
            if url.fragment != nil, let current = webView.url,
               url.absoluteString.hasPrefix(current.absoluteString) {
                return .allow   // lompat ke bagian di artikel yang sama
            }
            onOpenLink(url)
            return .cancel
        }
    }
}
