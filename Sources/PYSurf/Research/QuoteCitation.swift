//
//  QuoteCitation.swift
//  PY-Surf
//
//  "Salin dengan Sitasi": kutipan siap tempel ke naskah, mis.
//    “…teks…” (Smith et al., 2023)
//  dan bila diminta, ditambah entri daftar pustaka APA 7 lengkap (huruf miring ikut ke Word).
//

import AppKit
import Foundation

extension CitationFormatter {
    /// Sitasi dalam teks APA 7: (Smith, 2023), (Smith & Lee, 2023), (Smith et al., 2023).
    static func apaInText(_ ref: Reference) -> String {
        let year = ref.year.map(String.init) ?? "n.d."
        let families = ref.authors.map { $0.family }.filter { !$0.isEmpty }
        let who: String
        switch families.count {
        case 0:
            // Tanpa penulis: beberapa kata pertama judul dalam tanda kutip.
            let allWords = ref.title.split(separator: " ")
            let words = allWords.prefix(4).joined(separator: " ")
            let more = allWords.count > 4 ? "…" : ""
            if words.isEmpty {
                who = ref.container.isEmpty ? "Anonim" : ref.container
            } else {
                who = "“" + words + more + "”"
            }
        case 1: who = families[0]
        case 2: who = "\(families[0]) & \(families[1])"
        default: who = "\(families[0]) et al."
        }
        return "\(who), \(year)"
    }
}

@MainActor
enum QuoteCitation {
    /// Rapikan kutipan: spasi tunggal, tanpa tanda kutip di tepi.
    static func clean(_ quote: String) -> String {
        quote.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "\"“”")))
    }

    /// Salin kutipan + sitasi ke clipboard (teks biasa & HTML).
    static func copy(quote: String, reference: Reference, includeReference: Bool) {
        let body = "“\(clean(quote))” (\(CitationFormatter.apaInText(reference)))"
        var plain = body
        var html = escape(body)
        if includeReference {
            let full = CitationFormatter.apa(reference)
            plain += "\n\n" + full.plain
            html += "<br><br>" + full.html
        }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(html, forType: .html)
        pasteboard.setString(plain, forType: .string)
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    /// Referensi untuk sebuah halaman: dari daftar referensi workspace, dari DOI, atau dari data halaman.
    static func reference(doi: String, url: URL, title: String, article: ArticleInfo?,
                          workspace: UUID?, services: AppServices) async -> Reference {
        let address = url.absoluteString
        if let workspace {
            let saved = services.references.references(for: workspace).first { ref in
                (!doi.isEmpty && ref.doi.lowercased() == doi.lowercased()) || ref.url == address
            }
            if let saved { return saved }
        }
        if !doi.isEmpty, let fetched = await ArticleDetector.fetchReference(doi: doi, fallbackURL: address) {
            return fetched
        }
        if let article { return article.makeReference() }
        return Reference(kind: .webpage, title: title.isEmpty ? (url.host() ?? address) : title, authors: [],
                         container: url.host() ?? "", year: nil, month: nil, day: nil, volume: "", issue: "",
                         pages: "", publisher: "", doi: doi, url: address, accessed: Date())
    }
}

extension BrowserTab {
    /// Salin teks yang sedang dipilih di halaman, lengkap dengan sitasi.
    func copySelectionWithCitation(includeReference: Bool) async {
        guard let manager, let page = displayURL,
              let quote = await selectedText(), !quote.isEmpty else {
            NSSound.beep()
            return
        }
        let ref = await QuoteCitation.reference(doi: article?.doi ?? "", url: page, title: title, article: article,
                                                workspace: manager.isPrivate ? nil : manager.workspaceID,
                                                services: manager.services)
        QuoteCitation.copy(quote: quote, reference: ref, includeReference: includeReference)
    }

    /// Teks terpilih di halaman (kosong = tidak ada).
    func selectedText() async -> String? {
        let result = try? await webView.evaluateJavaScript("window.getSelection ? String(window.getSelection()) : ''")
        let text = (result as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return text?.isEmpty == false ? text : nil
    }
}
