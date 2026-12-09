//
//  Reader.swift
//  PY-Surf
//
//  Mode Baca (1.1): ambil isi artikel dari halaman dengan Readability.js (Mozilla, Apache 2.0,
//  disertakan di aplikasi), lalu tampilkan sebagai teks bersih. Skrip berjalan di dunia
//  terpisah (.defaultClient), jadi tidak bisa diganggu atau dibaca oleh skrip halaman.
//

import AppKit
import Foundation
import WebKit

struct ReaderArticle: Equatable {
    let pageURL: URL
    let title: String
    let byline: String
    let siteName: String
    let contentHTML: String
    let language: String
}

enum ReaderTheme: String, CaseIterable, Identifiable {
    case light, sepia, dark
    var id: String { rawValue }

    @MainActor var title: String {
        switch self {
        case .light: return tr("Terang", "Light")
        case .sepia: return "Sepia"
        case .dark: return tr("Gelap", "Dark")
        }
    }
}

@MainActor
enum Reader {
    /// Isi Readability.js dari bundle aplikasi (dibaca sekali).
    private static let script: String? = {
        guard let url = Bundle.main.url(forResource: "Readability", withExtension: "js") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }()

    /// Ambil artikel dari tab. nil = halaman tidak cocok untuk mode baca.
    static func extract(from tab: BrowserTab) async -> ReaderArticle? {
        guard let script, let page = tab.displayURL else { return nil }
        let body = script + """

        const doc = document.cloneNode(true);
        const article = new Readability(doc, { charThreshold: 300 }).parse();
        if (!article || !article.content) { return null; }
        return {
            title: article.title || document.title || "",
            byline: article.byline || "",
            siteName: article.siteName || "",
            content: article.content,
            lang: article.lang || document.documentElement.lang || ""
        };
        """
        let result = try? await tab.webView.callAsyncJavaScript(body, arguments: [:], in: nil, contentWorld: .defaultClient)
        guard let dict = result as? [String: Any],
              let content = dict["content"] as? String, !content.isEmpty else { return nil }
        return ReaderArticle(
            pageURL: page,
            title: (dict["title"] as? String) ?? tab.title,
            byline: (dict["byline"] as? String) ?? "",
            siteName: (dict["siteName"] as? String) ?? (page.host() ?? ""),
            contentHTML: content,
            language: (dict["lang"] as? String) ?? ""
        )
    }

    /// Halaman HTML untuk tampilan baca. JavaScript dimatikan di penampilnya;
    /// tema & ukuran huruf diganti lewat kelas & variabel CSS.
    static func html(for article: ReaderArticle, theme: ReaderTheme, fontSize: Int, serif: Bool) -> String {
        func escape(_ text: String) -> String {
            text.replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
                .replacingOccurrences(of: "\"", with: "&quot;")
        }
        let meta = [article.siteName, article.byline].filter { !$0.isEmpty }.map(escape).joined(separator: " · ")
        let lang = article.language.isEmpty ? "en" : escape(article.language)
        let family = serif
            ? "ui-serif, 'New York', 'Iowan Old Style', Georgia, serif"
            : "-apple-system, BlinkMacSystemFont, 'Helvetica Neue', sans-serif"
        return """
        <!doctype html>
        <html lang="\(lang)">
        <head>
        <meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src * data:; media-src *; style-src 'unsafe-inline'; font-src *">
        <title>\(escape(article.title))</title>
        <style>
        body { --bg:#ffffff; --fg:#1d1d1f; --muted:#6e6e73; --link:#0b63ce; --rule:#d2d2d7; }
        body.sepia { --bg:#f6efe0; --fg:#3a2f22; --muted:#7a6a55; --link:#8a4b12; --rule:#dccfb6; }
        body.dark { --bg:#1c1c1e; --fg:#e8e8ed; --muted:#9a9aa1; --link:#6cb4ff; --rule:#3a3a3c; }
        html, body { margin:0; background:var(--bg); color:var(--fg); }
        body { font-family: \(family); font-size: \(fontSize)px; line-height: 1.65; -webkit-font-smoothing: antialiased; }
        main { max-width: 42em; margin: 0 auto; padding: 3em 1.6em 6em; }
        h1.reader-title { font-size: 1.8em; line-height: 1.2; margin: 0 0 .35em; }
        .reader-meta { color: var(--muted); font-size: .85em; margin: 0 0 2.2em; padding-bottom: 1.2em; border-bottom: 1px solid var(--rule); }
        a { color: var(--link); }
        img, video, svg, figure, iframe { max-width: 100%; height: auto; }
        figure { margin: 1.5em 0; } figcaption { color: var(--muted); font-size: .85em; }
        pre, code { font-family: ui-monospace, Menlo, monospace; font-size: .88em; }
        pre { overflow-x: auto; padding: .8em 1em; background: rgba(127,127,127,.12); border-radius: 8px; }
        blockquote { margin: 1.2em 0; padding: 0 1em; color: var(--muted); border-left: 3px solid var(--rule); }
        table { border-collapse: collapse; display: block; overflow-x: auto; max-width: 100%; }
        td, th { border: 1px solid var(--rule); padding: .35em .6em; }
        hr { border: 0; border-top: 1px solid var(--rule); }
        </style>
        </head>
        <body class="\(theme.rawValue)">
        <main>
        <h1 class="reader-title">\(escape(article.title))</h1>
        \(meta.isEmpty ? "" : "<p class=\"reader-meta\">\(meta)</p>")
        \(article.contentHTML)
        </main>
        </body>
        </html>
        """
    }
}

extension TabManager {
    /// Buka/tutup Mode Baca untuk tab yang sedang dibuka.
    func toggleReader() {
        if readerArticle != nil {
            readerArticle = nil
            return
        }
        guard let tab = selectedTab, tab.displayURL != nil, !tab.isPDF, !tab.isLoading else {
            NSSound.beep()
            return
        }
        Task {
            if let article = await Reader.extract(from: tab), tab.id == selectedID {
                readerArticle = article
            } else {
                readerUnavailable = true
                try? await Task.sleep(for: .seconds(2.5))
                readerUnavailable = false
            }
        }
    }
}
