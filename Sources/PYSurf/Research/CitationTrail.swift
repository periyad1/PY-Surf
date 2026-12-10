//
//  CitationTrail.swift
//  PY-Surf
//
//  Jejak Sitasi (1.5): dari artikel yang punya DOI, lihat paper yang MENGUTIPNYA
//  ("Dikutip oleh", urut dari yang paling banyak dikutip) dan paper yang DIKUTIPNYA
//  ("Daftar pustaka"). Data dari OpenAlex (gratis, terbuka). Hanya nomor DOI /
//  ID OpenAlex yang dikirim. Setiap baris bisa dibuka, ditambahkan ke Referensi,
//  atau dijadikan titik jejak berikutnya (snowballing untuk tinjauan pustaka).
//

import AppKit
import Foundation
import Observation
import SwiftUI

struct TrailWork: Identifiable, Hashable, Sendable {
    let id: String          // ID OpenAlex, mis. "W2741809807"
    let title: String
    let authors: String
    let year: Int?
    let venue: String
    let doi: String
    let citedBy: Int
    let landingURL: URL?

    var openURL: URL? {
        if !doi.isEmpty, let url = URL(string: "https://doi.org/\(doi)") { return url }
        return landingURL ?? URL(string: "https://openalex.org/\(id)")
    }
}

struct CitationTrailRequest: Identifiable, Hashable {
    let doi: String
    var id: String { doi }
}

@MainActor
@Observable
final class CitationTrailModel {
    enum Mode: String, CaseIterable, Identifiable {
        case citedBy, references
        var id: String { rawValue }
    }

    private(set) var doi: String
    private(set) var title = ""
    private(set) var workID: String?
    private(set) var citedByCount = 0
    private(set) var referencesCount = 0
    private(set) var citedBy: [TrailWork] = []
    private(set) var references: [TrailWork] = []
    private(set) var isLoading = false
    private(set) var error: String?
    /// Jejak sebelumnya (untuk tombol ←).
    private(set) var history: [String] = []
    var mode: Mode = .citedBy
    var filter = ""

    @ObservationIgnored private var citedByPage = 1
    @ObservationIgnored private var referencesPage = 1
    private(set) var canLoadMoreCitedBy = false
    private(set) var canLoadMoreReferences = false

    init(doi: String) {
        self.doi = doi
    }

    var visible: [TrailWork] {
        let list = mode == .citedBy ? citedBy : references
        let query = filter.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return list }
        return list.filter {
            $0.title.lowercased().contains(query) || $0.authors.lowercased().contains(query) || $0.venue.lowercased().contains(query)
        }
    }

    func load() async {
        isLoading = true
        error = nil
        citedBy = []
        references = []
        citedByPage = 1
        referencesPage = 1
        defer { isLoading = false }

        guard let encoded = Self.encode(doi),
              let url = URL(string: "https://api.openalex.org/works/doi:\(encoded)?select=id,display_name,cited_by_count,referenced_works_count"),
              let json = await Self.getJSON(url),
              let id = (json["id"] as? String)?.components(separatedBy: "/").last else {
            error = tr("Artikel ini belum ada di OpenAlex, atau tidak ada koneksi internet.",
                       "This article isn't in OpenAlex yet, or there's no internet connection.")
            return
        }
        workID = id
        title = (json["display_name"] as? String) ?? ""
        citedByCount = (json["cited_by_count"] as? Int) ?? 0
        referencesCount = (json["referenced_works_count"] as? Int) ?? 0

        async let first = Self.fetchList(filter: "cites:\(id)", page: 1)
        async let second = Self.fetchList(filter: "cited_by:\(id)", page: 1)
        let (a, b) = await (first, second)
        citedBy = a.works
        references = b.works
        canLoadMoreCitedBy = a.hasMore
        canLoadMoreReferences = b.hasMore
        if referencesCount == 0, citedByCount > 0 { mode = .citedBy }
    }

    func loadMore() async {
        guard let workID, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        if mode == .citedBy {
            citedByPage += 1
            let result = await Self.fetchList(filter: "cites:\(workID)", page: citedByPage)
            citedBy += result.works
            canLoadMoreCitedBy = result.hasMore
        } else {
            referencesPage += 1
            let result = await Self.fetchList(filter: "cited_by:\(workID)", page: referencesPage)
            references += result.works
            canLoadMoreReferences = result.hasMore
        }
    }

    /// Jadikan paper lain sebagai titik jejak berikutnya.
    func follow(_ work: TrailWork) async {
        guard !work.doi.isEmpty else { return }
        history.append(doi)
        doi = work.doi
        filter = ""
        mode = .citedBy
        await load()
    }

    func back() async {
        guard let previous = history.popLast() else { return }
        doi = previous
        filter = ""
        await load()
    }

    // MARK: - OpenAlex

    nonisolated private static let fields = "id,doi,display_name,publication_year,authorships,primary_location,cited_by_count"

    nonisolated private static func fetchList(filter: String, page: Int) async -> (works: [TrailWork], hasMore: Bool) {
        let perPage = 25
        guard let url = URL(string: "https://api.openalex.org/works?filter=\(filter)&sort=cited_by_count:desc&per-page=\(perPage)&page=\(page)&select=\(fields)"),
              let json = await getJSON(url),
              let results = json["results"] as? [[String: Any]] else { return ([], false) }
        let total = ((json["meta"] as? [String: Any])?["count"] as? Int) ?? 0
        return (results.compactMap(parse), page * perPage < total)
    }

    nonisolated static func parse(_ item: [String: Any]) -> TrailWork? {
        guard let rawID = item["id"] as? String, let id = rawID.components(separatedBy: "/").last else { return nil }
        let names = (item["authorships"] as? [[String: Any]] ?? []).compactMap {
            ($0["author"] as? [String: Any])?["display_name"] as? String
        }
        let authors: String
        switch names.count {
        case 0: authors = ""
        case 1, 2: authors = names.joined(separator: ", ")
        default: authors = "\(names[0]), \(names[1]), et al."
        }
        let location = item["primary_location"] as? [String: Any]
        let venue = ((location?["source"] as? [String: Any])?["display_name"] as? String) ?? ""
        let landing = (location?["landing_page_url"] as? String).flatMap(URL.init(string:))
        var doi = (item["doi"] as? String) ?? ""
        if let range = doi.range(of: "doi.org/") { doi = String(doi[range.upperBound...]) }
        return TrailWork(id: id,
                         title: (item["display_name"] as? String) ?? "",
                         authors: authors,
                         year: item["publication_year"] as? Int,
                         venue: venue,
                         doi: doi,
                         citedBy: (item["cited_by_count"] as? Int) ?? 0,
                         landingURL: landing)
    }

    nonisolated private static func getJSON(_ url: URL) async -> [String: Any]? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        request.setValue("PY-Surf/\(version) (https://github.com/periyad1/PY-Surf)", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    nonisolated private static func encode(_ doi: String) -> String? {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "?#")
        return doi.addingPercentEncoding(withAllowedCharacters: allowed)
    }
}

// MARK: - Tampilan

struct CitationTrailView: View {
    let manager: TabManager
    @State private var model: CitationTrailModel
    @State private var added: Set<String> = []
    @State private var adding: Set<String> = []
    @Environment(\.dismiss) private var dismiss

    init(manager: TabManager, doi: String) {
        self.manager = manager
        _model = State(initialValue: CitationTrailModel(doi: doi))
    }

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                if !model.history.isEmpty {
                    Button {
                        Task { await model.back() }
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .help(tr("Kembali ke jejak sebelumnya", "Back to the previous trail"))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr("Jejak Sitasi", "Citation Trail")).font(.caption).foregroundStyle(.secondary)
                    Text(model.title.isEmpty ? model.doi : model.title)
                        .font(.headline)
                        .lineLimit(2)
                    Text("DOI: \(model.doi)").font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                }
                Spacer()
                Button(tr("Selesai", "Done")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            HStack {
                Picker("", selection: $model.mode) {
                    Text(tr("Dikutip oleh (\(model.citedByCount))", "Cited by (\(model.citedByCount))")).tag(CitationTrailModel.Mode.citedBy)
                    Text(tr("Daftar pustaka (\(model.referencesCount))", "References (\(model.referencesCount))")).tag(CitationTrailModel.Mode.references)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Spacer()
                TextField(tr("Saring judul, penulis, jurnal", "Filter title, author, journal"), text: $model.filter)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 240)
            }

            if let error = model.error {
                Text(error).foregroundStyle(.orange).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if model.isLoading && model.visible.isEmpty {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if model.visible.isEmpty {
                Text(model.mode == .citedBy
                     ? tr("Belum ada paper yang mengutip artikel ini di OpenAlex.", "No papers citing this article in OpenAlex yet.")
                     : tr("Daftar pustaka artikel ini belum tersedia di OpenAlex.", "This article's references aren't available in OpenAlex yet."))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(model.visible) { work in
                        row(work)
                    }
                    let canMore = model.mode == .citedBy ? model.canLoadMoreCitedBy : model.canLoadMoreReferences
                    if canMore && model.filter.isEmpty {
                        Button(model.isLoading ? tr("Memuat…", "Loading…") : tr("Muat lagi", "Load more")) {
                            Task { await model.loadMore() }
                        }
                        .disabled(model.isLoading)
                    }
                }
            }

            Text(tr("Diurutkan dari yang paling banyak dikutip. Data: OpenAlex (terbuka).", "Sorted by most cited. Data: OpenAlex (open)."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 720, height: 560)
        .task { await model.load() }
    }

    private func row(_ work: TrailWork) -> some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(work.title).font(.callout.bold()).lineLimit(2)
                Text([work.authors, work.year.map(String.init) ?? "", work.venue].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(tr("Dikutip \(work.citedBy)×", "Cited \(work.citedBy)×"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(tr("Buka", "Open")) {
                if let url = work.openURL { manager.newTab(url: url) }
            }
            Button {
                Task { await addToReferences(work) }
            } label: {
                if added.contains(work.id) {
                    Label(tr("Ditambahkan", "Added"), systemImage: "checkmark")
                } else if adding.contains(work.id) {
                    ProgressView().controlSize(.small)
                } else {
                    Label(tr("Referensi", "Reference"), systemImage: "plus")
                }
            }
            .disabled(work.doi.isEmpty || added.contains(work.id) || adding.contains(work.id) || manager.isPrivate)
            .help(tr("Tambahkan ke Referensi workspace ini", "Add to this workspace's References"))
            Button {
                Task { await model.follow(work) }
            } label: {
                Image(systemName: "arrow.triangle.branch")
            }
            .disabled(work.doi.isEmpty)
            .help(tr("Telusuri jejak sitasi paper ini", "Follow this paper's citation trail"))
        }
        .buttonStyle(.borderless)
        .padding(.vertical, 3)
    }

    private func addToReferences(_ work: TrailWork) async {
        adding.insert(work.id)
        defer { adding.remove(work.id) }
        let fallback = work.openURL?.absoluteString ?? ""
        guard let reference = await ArticleDetector.fetchReference(doi: work.doi, fallbackURL: fallback) else {
            NSSound.beep()
            return
        }
        manager.services.references.add(reference, to: manager.workspaceID ?? manager.services.workspaces.active.id)
        added.insert(work.id)
    }
}

extension TabManager {
    /// ⇧⌘J: Jejak Sitasi untuk artikel di tab aktif (butuh DOI).
    func showCitationTrail() {
        guard let doi = selectedTab?.article?.doi, !doi.isEmpty else {
            NSSound.beep()
            return
        }
        citationTrail = CitationTrailRequest(doi: doi)
    }
}
