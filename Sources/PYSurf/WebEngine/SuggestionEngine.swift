//
//  SuggestionEngine.swift
//  PY-Surf
//
//  Saran address bar saat mengetik: tab yang sedang terbuka, bookmark,
//  dan riwayat (diurutkan dari seberapa cocok, sering, dan baru dikunjungi).
//  Semua dihitung di Mac ini; tidak ada ketikan yang dikirim ke internet.
//

import Foundation

struct Suggestion: Identifiable, Hashable {
    enum Kind: Hashable {
        case search      // cari teks yang diketik
        case openTab     // pindah ke tab yang sudah terbuka
        case bookmark
        case history
    }

    let id: String
    let kind: Kind
    let title: String
    let url: URL?
    /// Untuk .openTab: tab yang dituju.
    let tabID: UUID?

    var subtitle: String {
        guard let url else { return "" }
        return SuggestionEngine.displayAddress(url)
    }
}

@MainActor
enum SuggestionEngine {
    static let limit = 8

    static func suggestions(
        for rawQuery: String,
        tabs: [BrowserTab],
        currentTabID: UUID?,
        bookmarks: [Bookmark],
        history: [HistoryEntry]
    ) -> [Suggestion] {
        let query = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return [] }

        var results: [Suggestion] = []
        var seen = Set<String>()

        func key(_ url: URL) -> String { displayAddress(url).lowercased() }

        // 1. Tab yang sudah terbuka
        for tab in tabs where tab.id != currentTabID {
            guard let url = tab.displayURL, matches(query, title: tab.title, url: url) != nil else { continue }
            guard seen.insert(key(url)).inserted else { continue }
            results.append(Suggestion(id: "tab-\(tab.id)", kind: .openTab, title: tab.title, url: url, tabID: tab.id))
            if results.count >= 3 { break }
        }

        // 2. Bookmark + riwayat, diberi skor
        struct Candidate {
            var url: URL
            var title: String
            var score: Double
            var isBookmark: Bool
        }
        var candidates: [String: Candidate] = [:]
        let now = Date()

        for bookmark in bookmarks {
            guard let match = matches(query, title: bookmark.title, url: bookmark.url) else { continue }
            let k = key(bookmark.url)
            candidates[k] = Candidate(url: bookmark.url, title: bookmark.displayTitle, score: match + 40, isBookmark: true)
        }

        for entry in history {
            guard let match = matches(query, title: entry.title, url: entry.url) else { continue }
            let k = key(entry.url)
            let days = now.timeIntervalSince(entry.visitedAt) / 86_400
            let recency = max(0, 10 - days)            // kunjungan baru lebih tinggi
            if var existing = candidates[k] {
                existing.score += 3                       // tiap kunjungan menambah skor
                if existing.title.isEmpty { existing.title = entry.title }
                candidates[k] = existing
            } else {
                candidates[k] = Candidate(url: entry.url, title: entry.title, score: match + recency, isBookmark: false)
            }
        }

        let ranked = candidates.values.sorted { $0.score > $1.score }
        for candidate in ranked {
            guard results.count < limit - 1 else { break }
            guard seen.insert(key(candidate.url)).inserted else { continue }
            results.append(Suggestion(
                id: "\(candidate.isBookmark ? "bm" : "h")-\(candidate.url.absoluteString)",
                kind: candidate.isBookmark ? .bookmark : .history,
                title: candidate.title.isEmpty ? displayAddress(candidate.url) : candidate.title,
                url: candidate.url,
                tabID: nil
            ))
        }

        // 3. Selalu ada pilihan "cari"
        if let searchURL = URLResolver.searchURL(for: rawQuery) {
            results.append(Suggestion(id: "search", kind: .search, title: rawQuery, url: searchURL, tabID: nil))
        }
        return results
    }

    /// Skor kecocokan; nil = tidak cocok. Awal alamat > awal kata judul > di tengah.
    private static func matches(_ query: String, title: String, url: URL) -> Double? {
        let address = displayAddress(url).lowercased()
        if address.hasPrefix(query) { return 100 }
        let lowerTitle = title.lowercased()
        if lowerTitle.hasPrefix(query) { return 70 }
        if lowerTitle.split(separator: " ").contains(where: { $0.hasPrefix(query) }) { return 55 }
        if address.contains(query) { return 35 }
        if lowerTitle.contains(query) { return 25 }
        return nil
    }

    /// "https://www.kompas.com/berita/" → "kompas.com/berita"
    nonisolated static func displayAddress(_ url: URL) -> String {
        var text = url.absoluteString
        for prefix in ["https://", "http://"] where text.hasPrefix(prefix) {
            text.removeFirst(prefix.count)
        }
        if text.hasPrefix("www.") { text.removeFirst(4) }
        if text.hasSuffix("/") { text.removeLast() }
        return text
    }
}
