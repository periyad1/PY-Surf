//
//  ScholarlyCheck.swift
//  PY-Surf
//
//  Pemeriksaan artikel dari DOI:
//  - Open Access: adakah versi gratis yang legal (repositori, arXiv, situs penerbit)? — OpenAlex
//  - Retraksi & koreksi: apakah artikel sudah ditarik/dikoreksi? — OpenAlex + Crossref (data Retraction Watch)
//  Yang dikirim hanya DOI. Hasil disimpan sementara di Mac ini (7 hari).
//

import Foundation
import Observation

struct ScholarlyNotice: Codable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        case retraction, correction, concern, withdrawal, other
    }
    var kind: Kind
    var label: String
    var doi: String
    var date: String

    var url: URL? { doi.isEmpty ? nil : URL(string: "https://doi.org/\(doi)") }

    @MainActor
    var title: String {
        switch kind {
        case .retraction: return tr("Retraksi (artikel ditarik)", "Retraction")
        case .withdrawal: return tr("Ditarik penerbit", "Withdrawal")
        case .concern: return tr("Expression of concern (diragukan)", "Expression of concern")
        case .correction: return tr("Koreksi / erratum", "Correction / erratum")
        case .other: return label.isEmpty ? tr("Pembaruan", "Update") : label
        }
    }
}

struct ScholarlyStatus: Codable, Hashable, Sendable {
    var checkedAt = Date()
    /// Versi gratis (Open Access) yang paling baik.
    var oaURL: String?
    var oaIsPDF = false
    /// "publishedVersion", "acceptedVersion", "submittedVersion".
    var oaVersion: String?
    /// Nama repositori/jurnal yang menyimpan versi gratis.
    var oaHost: String?
    /// "gold", "green", "hybrid", "bronze", "diamond", "closed".
    var oaStatus: String?
    var isRetracted = false
    var notices: [ScholarlyNotice] = []
    var citedBy: Int?

    var isOpenAccess: Bool { oaURL != nil }
    /// Tertutup (berbayar/login) dan tidak ada versi gratis. Hanya jika OpenAlex benar-benar menjawab.
    var isClosedAccess: Bool { oaURL == nil && oaStatus != nil }
    var hasCorrection: Bool { notices.contains { $0.kind == .correction } }
    var hasConcern: Bool { notices.contains { $0.kind == .concern } }
    /// Perlu peringatan merah: ditarik, ditarik penerbit, atau diragukan.
    var isProblematic: Bool {
        let serious: [ScholarlyNotice.Kind] = [.retraction, .withdrawal, .concern]
        return isRetracted || notices.contains { serious.contains($0.kind) }
    }

    @MainActor
    var versionTitle: String? {
        switch oaVersion {
        case "publishedVersion": return tr("versi terbit", "published version")
        case "acceptedVersion": return tr("naskah diterima (accepted manuscript)", "accepted manuscript")
        case "submittedVersion": return tr("preprint", "preprint")
        default: return nil
        }
    }
}

@MainActor
@Observable
final class ScholarlyChecker {
    /// Kunci: DOI huruf kecil.
    private(set) var statuses: [String: ScholarlyStatus] = [:]
    @ObservationIgnored private var running: [String: Task<ScholarlyStatus?, Never>] = [:]
    @ObservationIgnored private let fileURL = StorageLocation.file("scholarly-cache.json")
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private let maxAge: TimeInterval = 7 * 24 * 3600

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([String: ScholarlyStatus].self, from: data) {
            statuses = saved.filter { Date().timeIntervalSince($0.value.checkedAt) < maxAge }
        }
    }

    func status(for doi: String) -> ScholarlyStatus? {
        guard !doi.isEmpty else { return nil }
        return statuses[doi.lowercased()]
    }

    /// Periksa DOI (memakai hasil tersimpan jika masih baru).
    @discardableResult
    func check(_ doi: String, force: Bool = false) async -> ScholarlyStatus? {
        let key = doi.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return nil }
        if !force, let cached = statuses[key], Date().timeIntervalSince(cached.checkedAt) < maxAge {
            return cached
        }
        if let task = running[key] { return await task.value }

        let task = Task { () -> ScholarlyStatus? in
            async let openAlex = Self.fetchOpenAlex(key)
            async let crossref = Self.fetchCrossrefNotices(key)
            let (alex, notices) = await (openAlex, crossref)
            guard alex != nil || notices != nil else { return nil }   // dua-duanya gagal (offline?)
            var status = alex ?? ScholarlyStatus()
            status.notices = notices ?? []
            if status.notices.contains(where: { $0.kind == .retraction }) { status.isRetracted = true }
            return status
        }
        running[key] = task
        let result = await task.value
        running[key] = nil
        if let result {
            statuses[key] = result
            scheduleSave()
        }
        return result
    }

    /// Periksa banyak DOI satu per satu (mis. seluruh daftar referensi), pelan agar sopan ke server.
    func checkAll(_ dois: [String]) async {
        for doi in Set(dois.map { $0.lowercased() }) where !doi.isEmpty {
            guard !Task.isCancelled else { return }
            if let cached = statuses[doi], Date().timeIntervalSince(cached.checkedAt) < maxAge { continue }
            await check(doi)
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled, let self else { return }
            if let data = try? JSONEncoder().encode(self.statuses) {
                try? data.write(to: self.fileURL, options: .atomic)
            }
        }
    }

    // MARK: - Jaringan

    private nonisolated static func getJSON(_ url: URL) async -> [String: Any]? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        request.setValue("PY-Surf/\(version) (https://github.com/periyad1/PY-Surf)", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    private nonisolated static func encoded(_ doi: String) -> String? {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "?#")
        return doi.addingPercentEncoding(withAllowedCharacters: allowed)
    }

    /// OpenAlex: status Open Access, lokasi versi gratis terbaik, retraksi, jumlah sitasi.
    nonisolated static func fetchOpenAlex(_ doi: String) async -> ScholarlyStatus? {
        guard let path = encoded(doi),
              let url = URL(string: "https://api.openalex.org/works/doi:\(path)?select=is_retracted,open_access,best_oa_location,cited_by_count"),
              let json = await getJSON(url) else { return nil }
        return parseOpenAlex(json)
    }

    nonisolated static func parseOpenAlex(_ json: [String: Any]) -> ScholarlyStatus {
        var status = ScholarlyStatus()
        status.isRetracted = json["is_retracted"] as? Bool ?? false
        status.citedBy = json["cited_by_count"] as? Int
        let openAccess = json["open_access"] as? [String: Any]
        status.oaStatus = openAccess?["oa_status"] as? String
        let isOA = openAccess?["is_oa"] as? Bool ?? false

        if isOA {
            let best = json["best_oa_location"] as? [String: Any]
            let pdf = (best?["pdf_url"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            let landing = (best?["landing_page_url"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            let fallback = (openAccess?["oa_url"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            status.oaURL = pdf ?? landing ?? fallback
            status.oaIsPDF = pdf != nil || (fallback?.lowercased().hasSuffix(".pdf") ?? false)
            status.oaVersion = best?["version"] as? String
            status.oaHost = (best?["source"] as? [String: Any])?["display_name"] as? String
        }
        return status
    }

    /// Crossref: catatan retraksi/koreksi (termasuk dari Retraction Watch).
    nonisolated static func fetchCrossrefNotices(_ doi: String) async -> [ScholarlyNotice]? {
        guard let path = encoded(doi),
              let url = URL(string: "https://api.crossref.org/works/\(path)"),
              let json = await getJSON(url),
              let message = json["message"] as? [String: Any] else { return nil }
        return parseCrossrefNotices(message)
    }

    nonisolated static func parseCrossrefNotices(_ message: [String: Any]) -> [ScholarlyNotice] {
        let entries = message["updated-by"] as? [[String: Any]] ?? []
        var notices: [ScholarlyNotice] = []
        for entry in entries {
            let type = (entry["type"] as? String ?? "").lowercased()
            let kind: ScholarlyNotice.Kind
            switch type {
            case "retraction", "removal": kind = .retraction
            case "withdrawal": kind = .withdrawal
            case "expression_of_concern", "expression-of-concern": kind = .concern
            case "correction", "erratum", "corrigendum", "addendum": kind = .correction
            default:
                if type.contains("retract") { kind = .retraction }
                else if type.contains("concern") { kind = .concern }
                else if type.contains("correct") || type.contains("errat") { kind = .correction }
                else { continue }   // mis. "new_version": bukan peringatan
            }
            var date = ""
            if let updated = entry["updated"] as? [String: Any],
               let parts = (updated["date-parts"] as? [[Any]])?.first {
                date = parts.compactMap { ($0 as? NSNumber)?.stringValue }.joined(separator: "-")
            }
            let notice = ScholarlyNotice(kind: kind, label: entry["label"] as? String ?? "",
                                         doi: (entry["DOI"] as? String ?? "").lowercased(), date: date)
            if !notices.contains(notice) { notices.append(notice) }
        }
        // Yang paling serius di atas.
        let order: [ScholarlyNotice.Kind] = [.retraction, .withdrawal, .concern, .correction, .other]
        return notices.sorted { (order.firstIndex(of: $0.kind) ?? 9) < (order.firstIndex(of: $1.kind) ?? 9) }
    }
}

extension BrowserTab {
    /// Artikel dengan DOI terdeteksi: periksa versi gratis & retraksi (bukan di jendela private).
    func checkScholarlyStatus() {
        guard let manager, !manager.isPrivate, manager.services.settings.scholarlyChecks,
              let doi = article?.doi, !doi.isEmpty else { return }
        let checker = manager.services.scholarly
        Task { await checker.check(doi) }
    }
}
