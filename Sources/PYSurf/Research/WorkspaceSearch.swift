//
//  WorkspaceSearch.swift
//  PY-Surf
//
//  Cari di Workspace (⇧⌘F): satu kotak pencarian untuk tab, referensi,
//  catatan, highlight, bookmark, dan riwayat. Semua dicari di Mac ini saja.
//

import Foundation

struct SearchHit: Identifiable {
    enum Kind: Int, CaseIterable {
        case tab, reference, highlight, note, bookmark, history

        @MainActor
        var title: String {
            switch self {
            case .tab: return tr("Tab", "Tabs")
            case .reference: return tr("Referensi", "References")
            case .highlight: return tr("Highlight", "Highlights")
            case .note: return tr("Catatan", "Notes")
            case .bookmark: return tr("Bookmark", "Bookmarks")
            case .history: return tr("Riwayat", "History")
            }
        }

        var symbol: String {
            switch self {
            case .tab: return "square.on.square"
            case .reference: return "quote.opening"
            case .highlight: return "highlighter"
            case .note: return "note.text"
            case .bookmark: return "star"
            case .history: return "clock"
            }
        }
    }

    let id = UUID()
    let kind: Kind
    /// Workspace asal (nil untuk bookmark & riwayat, yang berlaku di semua workspace).
    let workspaceID: UUID?
    let title: String
    let snippet: String
    let url: URL?
    var tabID: UUID?
    var highlightID: UUID?
    var pdfFile: String?
}

@MainActor
enum WorkspaceSearch {
    static let maxPerKind = 30

    /// Cari `query` di workspace aktif atau di semua workspace.
    static func run(_ query: String, allWorkspaces: Bool, services: AppServices) -> [SearchHit] {
        let terms = terms(of: query)
        guard !terms.isEmpty else { return [] }

        let store = services.workspaces!
        let scope = allWorkspaces ? store.workspaces.map(\.id) : [store.activeID]
        var hits: [SearchHit] = []

        for workspace in scope {
            // Tab
            var tabHits = 0
            for tab in store.tabSnapshot(for: workspace) where tabHits < maxPerKind {
                let address = tab.url.absoluteString
                guard matches(terms, in: tab.title, address) else { continue }
                hits.append(SearchHit(kind: .tab, workspaceID: workspace,
                                      title: tab.title.isEmpty ? address : tab.title,
                                      snippet: SuggestionEngine.displayAddress(tab.url),
                                      url: tab.url, tabID: tab.tabID))
                tabHits += 1
            }

            // Referensi
            for ref in services.references.references(for: workspace).prefix(5_000) {
                let authors = ref.authors.map { "\($0.given) \($0.family)" }.joined(separator: ", ")
                let year = ref.year.map(String.init) ?? ""
                guard matches(terms, in: ref.title, authors, ref.container, year, ref.doi, ref.publisher) else { continue }
                let lead = ref.authors.first.map { ref.authors.count > 1 ? "\($0.family) et al." : $0.family } ?? ""
                let detail = [lead, year, ref.container].filter { !$0.isEmpty }.joined(separator: " · ")
                let link = !ref.doiURL.isEmpty ? URL(string: ref.doiURL) : URL(string: ref.url)
                hits.append(SearchHit(kind: .reference, workspaceID: workspace,
                                      title: ref.title.isEmpty ? (ref.url.isEmpty ? ref.doi : ref.url) : ref.title,
                                      snippet: detail, url: link, pdfFile: ref.pdfFile))
            }

            // Catatan & highlight
            for note in services.notes.notes(in: workspace) {
                let page = URL(string: note.url)
                let pageTitle = note.title.isEmpty ? note.url : note.title
                for highlight in note.highlights where matches(terms, in: highlight.quote, note.title) {
                    hits.append(SearchHit(kind: .highlight, workspaceID: workspace,
                                          title: "“\(snippet(of: highlight.quote, around: terms, width: 140))”",
                                          snippet: pageTitle, url: page, highlightID: highlight.id))
                }
                if matches(terms, in: note.text, note.title, note.url) {
                    let body = note.text.trimmingCharacters(in: .whitespacesAndNewlines)
                    hits.append(SearchHit(kind: .note, workspaceID: workspace, title: pageTitle,
                                          snippet: body.isEmpty ? note.url : snippet(of: body, around: terms, width: 160),
                                          url: page))
                }
            }
        }

        // Bookmark & riwayat berlaku untuk semua workspace.
        for bookmark in services.bookmarks.items
        where matches(terms, in: bookmark.title, bookmark.url.absoluteString, bookmark.folder ?? "") {
            let address = SuggestionEngine.displayAddress(bookmark.url)
            hits.append(SearchHit(kind: .bookmark, workspaceID: nil, title: bookmark.displayTitle,
                                  snippet: bookmark.folder.map { "\($0) · \(address)" } ?? address, url: bookmark.url))
        }

        var seen = Set<String>()
        var historyHits = 0
        for entry in HistoryStore.shared.entries where historyHits < maxPerKind {
            guard matches(terms, in: entry.title, entry.url.absoluteString),
                  seen.insert(entry.url.absoluteString).inserted else { continue }
            hits.append(SearchHit(kind: .history, workspaceID: nil,
                                  title: entry.title.isEmpty ? entry.url.absoluteString : entry.title,
                                  snippet: SuggestionEngine.displayAddress(entry.url) + " · "
                                      + entry.visitedAt.formatted(date: .abbreviated, time: .omitted),
                                  url: entry.url))
            historyHits += 1
        }

        // Batasi jumlah per jenis agar daftar tetap ringan.
        var counts: [SearchHit.Kind: Int] = [:]
        var limited: [SearchHit] = []
        for hit in hits {
            let count = counts[hit.kind, default: 0]
            guard count < 100 else { continue }
            counts[hit.kind] = count + 1
            limited.append(hit)
        }
        return limited.sorted { $0.kind.rawValue < $1.kind.rawValue }
    }

    // MARK: - Pencocokan

    /// Kata-kata pencarian, tanpa beda huruf besar/kecil dan aksen.
    static func terms(of query: String) -> [String] {
        fold(query).split(whereSeparator: \.isWhitespace).map(String.init)
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    /// Semua kata harus ada (di bidang mana saja).
    static func matches(_ terms: [String], in fields: String...) -> Bool {
        let haystack = fold(fields.joined(separator: " \u{1F} "))
        return terms.allSatisfy { haystack.contains($0) }
    }

    /// Potongan teks di sekitar kata pertama yang cocok.
    static func snippet(of text: String, around terms: [String], width: Int) -> String {
        let clean = text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        guard clean.count > width else { return clean }
        let folded = fold(clean)
        guard folded.count == clean.count,
              let range = terms.lazy.compactMap({ folded.range(of: $0) }).first else {
            return String(clean.prefix(width)) + "…"
        }
        let offset = folded.distance(from: folded.startIndex, to: range.lowerBound)
        let start = max(0, min(offset - width / 3, clean.count - width))
        let from = clean.index(clean.startIndex, offsetBy: start)
        let to = clean.index(from, offsetBy: width)
        let middle = String(clean[from..<to])
        let head = start > 0 ? "…" : ""
        let tail = to < clean.endIndex ? "…" : ""
        return head + middle + tail
    }

    // MARK: - Membuka hasil

    static func open(_ hit: SearchHit, services: AppServices) {
        let store = services.workspaces!
        if let workspace = hit.workspaceID, workspace != store.activeID {
            store.activate(workspace)
        }
        let manager = store.activeManager

        switch hit.kind {
        case .tab:
            if let tabID = hit.tabID, let tab = manager.tabs.first(where: { $0.id == tabID }) {
                manager.select(tab)
            } else if let url = hit.url {
                manager.openOrSelect(url)
            }

        case .reference:
            if let file = hit.pdfFile {
                services.pdfLibrary.open(file)
            } else if let url = hit.url {
                manager.openOrSelect(url)
            }

        case .note:
            guard let url = hit.url else { return }
            manager.openOrSelect(url)
            manager.isNotesPanelVisible = true

        case .highlight:
            guard let url = hit.url else { return }
            let tab = manager.openOrSelect(url)
            manager.isNotesPanelVisible = true
            guard let id = hit.highlightID, let workspace = manager.workspaceID,
                  let highlight = services.notes.note(for: url, workspace: workspace)?
                      .highlights.first(where: { $0.id == id }) else { return }
            Task { @MainActor in
                // Tunggu halaman selesai dimuat (maks. ±15 detik), lalu lompat ke highlight.
                for _ in 0..<60 {
                    if !tab.isLoading, tab.displayURL != nil, !tab.isSuspended { break }
                    try? await Task.sleep(for: .milliseconds(250))
                }
                try? await Task.sleep(for: .milliseconds(500))
                await tab.scrollToHighlight(highlight)
            }

        case .bookmark, .history:
            if let url = hit.url { manager.openOrSelect(url) }
        }
    }
}
