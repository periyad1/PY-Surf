//
//  JournalQuality.swift
//  PY-Surf
//
//  Lencana kualitas jurnal (1.6) di halaman artikel ber-DOI:
//  - Kuartil Scopus/SJR (Q1–Q4): dari file data SCImago (scimagojr.com → Download data,
//    CSV) yang diimpor pengguna sekali; dicocokkan lewat ISSN, di Mac ini.
//  - Peringatan jurnal yang dikeluarkan (discontinued) dari Scopus: dari daftar Elsevier
//    yang diimpor pengguna (disimpan sebagai CSV); dicocokkan lewat ISSN.
//  - DOAJ, penerbit, h-index, dan rata-rata sitasi 2 tahun: dari OpenAlex (hanya DOI/ID
//    jurnal yang dikirim).
//  - SINTA: tidak punya API resmi, jadi tersedia tombol "Cek di SINTA" (cari lewat ISSN).
//

import AppKit
import Foundation
import Observation
import SwiftUI
import UniformTypeIdentifiers

struct JournalInfo: Sendable, Equatable {
    var name: String
    var publisher: String
    var issns: [String]
    var inDOAJ: Bool
    var hIndex: Int?
    var meanCitedness: Double?
}

struct SJREntry: Codable, Sendable, Equatable {
    var quartile: String   // "Q1"…"Q4"
    var sjr: String
    var title: String
}

@MainActor
@Observable
final class JournalQuality {
    /// Info jurnal per DOI (sesi ini saja).
    private(set) var infoByDOI: [String: JournalInfo] = [:]
    /// ISSN (8 karakter, tanpa tanda hubung) → kuartil SJR.
    private(set) var sjr: [String: SJREntry] = [:]
    /// ISSN jurnal yang dikeluarkan dari Scopus.
    private(set) var discontinued: Set<String> = []
    private(set) var sjrImported: Date?
    private(set) var discontinuedImported: Date?

    @ObservationIgnored private var loading: Set<String> = []
    private let sjrURL = StorageLocation.file("journal-sjr.data")
    private let discontinuedURL = StorageLocation.file("journal-discontinued.data")

    private struct SJRFile: Codable { var date: Date; var entries: [String: SJREntry] }
    private struct ListFile: Codable { var date: Date; var issns: [String] }

    init() {
        if let data = try? Data(contentsOf: sjrURL), let file = try? PropertyListDecoder().decode(SJRFile.self, from: data) {
            sjr = file.entries
            sjrImported = file.date
        }
        if let data = try? Data(contentsOf: discontinuedURL), let file = try? PropertyListDecoder().decode(ListFile.self, from: data) {
            discontinued = Set(file.issns)
            discontinuedImported = file.date
        }
    }

    // MARK: - Cari

    func info(for doi: String) -> JournalInfo? { infoByDOI[doi.lowercased()] }

    func quartile(for info: JournalInfo) -> SJREntry? {
        for issn in info.issns { if let entry = sjr[issn] { return entry } }
        return nil
    }

    func isDiscontinued(_ info: JournalInfo) -> Bool {
        info.issns.contains { discontinued.contains($0) }
    }

    func load(doi: String) async {
        let key = doi.lowercased()
        guard infoByDOI[key] == nil, !loading.contains(key) else { return }
        loading.insert(key)
        defer { loading.remove(key) }
        if let info = await Self.fetch(doi: doi) { infoByDOI[key] = info }
    }

    // MARK: - OpenAlex

    nonisolated private static func fetch(doi: String) async -> JournalInfo? {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "?#")
        guard let encoded = doi.addingPercentEncoding(withAllowedCharacters: allowed),
              let workURL = URL(string: "https://api.openalex.org/works/doi:\(encoded)?select=primary_location"),
              let work = await getJSON(workURL),
              let source = (work["primary_location"] as? [String: Any])?["source"] as? [String: Any],
              let rawID = source["id"] as? String, let sourceID = rawID.components(separatedBy: "/").last else { return nil }
        var info = JournalInfo(name: (source["display_name"] as? String) ?? "",
                               publisher: (source["host_organization_name"] as? String) ?? "",
                               issns: ((source["issn"] as? [String]) ?? []).map(normalize),
                               inDOAJ: (source["is_in_doaj"] as? Bool) ?? false,
                               hIndex: nil, meanCitedness: nil)
        if let url = URL(string: "https://api.openalex.org/sources/\(sourceID)?select=summary_stats,issn,is_in_doaj"),
           let detail = await getJSON(url) {
            let stats = detail["summary_stats"] as? [String: Any]
            info.hIndex = stats?["h_index"] as? Int
            info.meanCitedness = stats?["2yr_mean_citedness"] as? Double
            if let issns = detail["issn"] as? [String], !issns.isEmpty { info.issns = issns.map(normalize) }
            if let doaj = detail["is_in_doaj"] as? Bool { info.inDOAJ = doaj }
        }
        return info
    }

    nonisolated private static func getJSON(_ url: URL) async -> [String: Any]? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        request.setValue("PY-Surf/\(version) (https://github.com/periyad1/PY-Surf)", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    /// "1234-567x" → "1234567X".
    nonisolated static func normalize(_ issn: String) -> String {
        issn.uppercased().filter { $0.isNumber || $0 == "X" }
    }

    /// Semua ISSN dalam sebuah teks ("15424863, 00079235", "1234-5678", …).
    nonisolated static func issns(in text: String) -> [String] {
        let pattern = try? NSRegularExpression(pattern: "\\b\\d{4}-?\\d{3}[\\dXx]\\b")
        let range = NSRange(text.startIndex..., in: text)
        return (pattern?.matches(in: text, range: range) ?? []).compactMap {
            Range($0.range, in: text).map { normalize(String(text[$0])) }
        }
    }

    // MARK: - Impor

    /// File SCImago (scimagojr.com → Journal Rankings → Download data). Pemisahnya titik koma.
    func importSJR() -> String? {
        guard let url = Self.pickCSV(title: tr("Impor Data SCImago (SJR)", "Import SCImago (SJR) Data")),
              let text = Self.readText(url) else { return nil }
        let separator: Character = text.prefix(2000).contains(";") ? ";" : ","
        let rows = CSV.parse(separator == ";" ? Self.semicolonToComma(text) : text)
        guard let header = rows.first?.map({ $0.lowercased() }),
              let issnColumn = header.firstIndex(where: { $0.contains("issn") }),
              let quartileColumn = header.firstIndex(where: { $0.contains("quartile") }) else {
            return tr("File tidak dikenali. Gunakan file \"Download data\" dari scimagojr.com.", "File not recognized. Use the \"Download data\" file from scimagojr.com.")
        }
        let titleColumn = header.firstIndex { $0 == "title" }
        let sjrColumn = header.firstIndex { $0 == "sjr" }
        var entries: [String: SJREntry] = [:]
        for row in rows.dropFirst() where row.count > max(issnColumn, quartileColumn) {
            let quartile = row[quartileColumn].trimmingCharacters(in: .whitespaces).uppercased()
            guard quartile.hasPrefix("Q") else { continue }
            let entry = SJREntry(quartile: quartile,
                                 sjr: sjrColumn.flatMap { row.count > $0 ? row[$0] : nil } ?? "",
                                 title: titleColumn.flatMap { row.count > $0 ? row[$0] : nil } ?? "")
            // ISSN di file SCImago ditulis tanpa tanda hubung: "15424863, 00079235".
            for raw in row[issnColumn].split(separator: ",") {
                let issn = Self.normalize(String(raw))
                if issn.count == 8 { entries[issn] = entry }
            }
        }
        guard !entries.isEmpty else { return tr("Tidak ada data kuartil di file ini.", "No quartile data in this file.") }
        sjr = entries
        sjrImported = Date()
        if let data = try? PropertyListEncoder().encode(SJRFile(date: Date(), entries: entries)) {
            try? data.write(to: sjrURL, options: .atomic)
        }
        return tr("\(Set(entries.values.map(\.title)).count) jurnal berkuartil diimpor.", "\(Set(entries.values.map(\.title)).count) ranked journals imported.")
    }

    /// Daftar jurnal yang dikeluarkan dari Scopus (Elsevier), disimpan sebagai CSV.
    func importDiscontinued() -> String? {
        guard let url = Self.pickCSV(title: tr("Impor Daftar Jurnal Discontinued Scopus", "Import Scopus Discontinued Titles")),
              let text = Self.readText(url) else { return nil }
        let found = Set(Self.issns(in: text))
        guard !found.isEmpty else { return tr("Tidak ada ISSN di file ini.", "No ISSNs in this file.") }
        discontinued = found
        discontinuedImported = Date()
        if let data = try? PropertyListEncoder().encode(ListFile(date: Date(), issns: Array(found))) {
            try? data.write(to: discontinuedURL, options: .atomic)
        }
        return tr("\(found.count) ISSN jurnal discontinued diimpor.", "\(found.count) discontinued journal ISSNs imported.")
    }

    private static func pickCSV(title: String) -> URL? {
        let panel = NSOpenPanel()
        panel.title = title
        panel.allowedContentTypes = [.commaSeparatedText, .plainText, UTType(filenameExtension: "csv") ?? .data]
        panel.allowsMultipleSelection = false
        return panel.runModal() == .OK ? panel.url : nil
    }

    private static func readText(_ url: URL) -> String? {
        (try? String(contentsOf: url, encoding: .utf8)) ?? (try? String(contentsOf: url, encoding: .isoLatin1))
    }

    /// CSV bertitik koma → bertanda koma (koma di dalam kutip tetap aman).
    private static func semicolonToComma(_ text: String) -> String {
        var out = ""
        var inQuotes = false
        for c in text {
            if c == "\"" { inQuotes.toggle() }
            if c == ";" && !inQuotes { out.append(",") }
            else if c == "," && !inQuotes { out.append(".") }   // koma desimal "0,512" → "0.512"
            else { out.append(c) }
        }
        return out
    }
}

// MARK: - Lencana di address bar

struct JournalBadge: View {
    let doi: String
    let manager: TabManager
    @State private var showDetail = false

    private var quality: JournalQuality { manager.services.journals }

    var body: some View {
        // HStack (bukan Group) agar .task tetap berjalan walau belum ada isinya.
        HStack(spacing: 0) {
            if let info = quality.info(for: doi) {
                let quartile = quality.quartile(for: info)
                let flagged = quality.isDiscontinued(info)
                Button {
                    showDetail.toggle()
                } label: {
                    HStack(spacing: 4) {
                        if flagged {
                            Label("Scopus ✕", systemImage: "exclamationmark.octagon.fill")
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.red, in: Capsule())
                        }
                        if let quartile {
                            Text(quartile.quartile)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Self.color(quartile.quartile), in: Capsule())
                        } else if !flagged {
                            Image(systemName: "building.columns")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.caption)
                }
                .buttonStyle(.borderless)
                .focusable(false)
                .help(tr("Kualitas jurnal: ", "Journal quality: ") + info.name)
                .popover(isPresented: $showDetail, arrowEdge: .bottom) {
                    JournalDetail(info: info, quartile: quartile, flagged: flagged, manager: manager)
                }
            }
        }
        .task(id: doi) {
            guard manager.services.settings.scholarlyChecks else { return }
            await quality.load(doi: doi)
        }
    }

    static func color(_ quartile: String) -> Color {
        switch quartile {
        case "Q1": return Color(red: 0.13, green: 0.55, blue: 0.27)
        case "Q2": return Color(red: 0.45, green: 0.62, blue: 0.13)
        case "Q3": return Color(red: 0.85, green: 0.55, blue: 0.05)
        default: return Color(red: 0.80, green: 0.30, blue: 0.10)
        }
    }
}

private struct JournalDetail: View {
    let info: JournalInfo
    let quartile: SJREntry?
    let flagged: Bool
    let manager: TabManager

    private var firstISSN: String {
        guard let issn = info.issns.first, issn.count == 8 else { return "" }
        return String(issn.prefix(4)) + "-" + String(issn.suffix(4))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(info.name).font(.headline)
            if !info.publisher.isEmpty { Text(info.publisher).font(.caption).foregroundStyle(.secondary) }
            if !firstISSN.isEmpty { Text("ISSN \(firstISSN)").font(.caption.monospaced()).foregroundStyle(.secondary).textSelection(.enabled) }

            if flagged {
                Label(tr("Jurnal ini ada di daftar yang DIKELUARKAN dari Scopus (discontinued). Hati-hati memilihnya sebagai rujukan atau tujuan publikasi.",
                         "This journal is on Scopus's DISCONTINUED list. Be careful using it as a source or a publication target."),
                      systemImage: "exclamationmark.octagon.fill")
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 6) {
                GridRow {
                    Text(tr("Kuartil SJR", "SJR quartile")).foregroundStyle(.secondary)
                    if let quartile {
                        Text("\(quartile.quartile) · SJR \(quartile.sjr)")
                    } else {
                        Text(manager.services.journals.sjr.isEmpty ? tr("impor data SCImago dulu", "import SCImago data first") : tr("tidak terindeks", "not indexed"))
                            .foregroundStyle(.secondary)
                    }
                }
                GridRow {
                    Text("DOAJ").foregroundStyle(.secondary)
                    Text(info.inDOAJ ? tr("Ya (open access terverifikasi)", "Yes (verified open access)") : tr("Tidak", "No"))
                }
                if let h = info.hIndex {
                    GridRow { Text("h-index").foregroundStyle(.secondary); Text("\(h)") }
                }
                if let mean = info.meanCitedness {
                    GridRow { Text(tr("Rata-rata sitasi 2 th", "2-yr mean citedness")).foregroundStyle(.secondary); Text(String(format: "%.2f", mean)) }
                }
            }
            .font(.callout)

            HStack {
                if !firstISSN.isEmpty {
                    Button(tr("Cek di SINTA", "Check SINTA")) {
                        open("https://sinta.kemdiktisaintek.go.id/journals?q=\(firstISSN)")
                    }
                    Button("SCImago") {
                        open("https://www.scimagojr.com/journalsearch.php?q=\(firstISSN.replacingOccurrences(of: "-", with: ""))")
                    }
                }
                Button("Scopus") {
                    open("https://www.scopus.com/sources?query=\(info.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")")
                }
            }
            .controlSize(.small)

            if manager.services.journals.sjr.isEmpty || manager.services.journals.discontinued.isEmpty {
                Button(tr("Atur data kuartil & daftar discontinued…", "Set up quartile data & discontinued list…")) {
                    SettingsWindow.open(.research)
                }
                .buttonStyle(.link)
                .font(.caption)
            }
            Text(tr("Data: OpenAlex, SCImago, Elsevier. Peringkat SINTA dicek langsung di situs SINTA.",
                    "Data: OpenAlex, SCImago, Elsevier. SINTA ranks are checked on the SINTA site."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(width: 360)
    }

    private func open(_ address: String) {
        if let url = URL(string: address) { manager.newTab(url: url) }
    }
}

// MARK: - Pengaturan → Riset

struct JournalDataSection: View {
    let quality: JournalQuality
    @State private var message: String?

    var body: some View {
        Section(tr("Kualitas jurnal", "Journal quality")) {
            LabeledContent(tr("Kuartil Scopus (SJR)", "Scopus quartiles (SJR)")) {
                HStack {
                    if let date = quality.sjrImported {
                        Text(date.formatted(date: .abbreviated, time: .omitted)).foregroundStyle(.secondary)
                    }
                    Button(tr("Impor File SCImago…", "Import SCImago File…")) { message = quality.importSJR() }
                }
            }
            LabeledContent(tr("Jurnal discontinued Scopus", "Scopus discontinued titles")) {
                HStack {
                    if let date = quality.discontinuedImported {
                        Text(date.formatted(date: .abbreviated, time: .omitted)).foregroundStyle(.secondary)
                    }
                    Button(tr("Impor Daftar (CSV)…", "Import List (CSV)…")) { message = quality.importDiscontinued() }
                }
            }
            if let message { Text(message).font(.caption).foregroundStyle(.secondary) }
            Text(tr("SJR: buka scimagojr.com → Journal Rankings → Download data (gratis), lalu impor filenya. Discontinued: unduh daftar \"Discontinued titles\" dari situs Scopus (Elsevier), buka di Excel/Numbers, simpan sebagai CSV, lalu impor. Perbarui setahun sekali.",
                    "SJR: open scimagojr.com → Journal Rankings → Download data (free), then import the file. Discontinued: download the \"Discontinued titles\" list from the Scopus (Elsevier) site, open it in Excel/Numbers, save as CSV, then import. Update once a year."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
