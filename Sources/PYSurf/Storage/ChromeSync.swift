//
//  ChromeSync.swift
//  PY-Surf
//
//  Sinkron dari Google Chrome di Mac yang sama (1.4), satu arah Chrome → PY-Surf:
//  riwayat halaman, kata kunci yang dicari, dan (opsional) bookmark baru.
//  Chrome Sync milik Google tertutup untuk browser lain, jadi PY-Surf membaca file
//  profil Chrome langsung (setelah pengguna mengizinkan foldernya sekali).
//  Kata sandi Chrome TIDAK dibaca (terkunci di Keychain milik Chrome); pakai
//  Ekspor/Impor CSV untuk itu.
//
//  Cara kerja: tiap 30 detik PY-Surf hanya mengecek tanggal ubah file "History" Chrome
//  (sangat ringan). Bila berubah, salinannya dibaca (Chrome mengunci file aslinya) dan
//  hanya kunjungan baru sejak sinkron terakhir yang ditambahkan.
//

import AppKit
import Foundation
import Observation
import SQLite3

@MainActor
@Observable
final class ChromeSync {
    struct SearchTerm: Codable, Hashable {
        let term: String
        let date: Date
    }

    struct Profile: Identifiable, Hashable {
        let id: String      // nama folder: "Default", "Profile 1", …
        let name: String    // nama yang tampil di Chrome
    }

    /// Folder data Chrome sudah diizinkan.
    private(set) var isConnected = false
    private(set) var profiles: [Profile] = []
    private(set) var lastSync: Date?
    private(set) var lastResult: String?
    /// Kata kunci yang dicari di Chrome (terbaru dulu), untuk saran address bar.
    private(set) var searchTerms: [SearchTerm] = []

    var profileID: String {
        didSet {
            UserDefaults.standard.set(profileID, forKey: Keys.profile)
            guard oldValue != profileID else { return }
            lastChromeTime = 0
            lastHistoryModified = nil
            syncNow()
        }
    }
    var syncBookmarks: Bool {
        didSet {
            UserDefaults.standard.set(syncBookmarks, forKey: Keys.bookmarks)
            if syncBookmarks { lastBookmarksModified = nil; syncNow() }
        }
    }

    @ObservationIgnored private var folderURL: URL?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastHistoryModified: Date?
    @ObservationIgnored private var lastBookmarksModified: Date?
    @ObservationIgnored private var isSyncing = false
    /// Waktu kunjungan Chrome terakhir yang sudah diambil (mikrodetik sejak 1601).
    @ObservationIgnored private var lastChromeTime: Int64 {
        get { (UserDefaults.standard.object(forKey: Keys.lastTime) as? NSNumber)?.int64Value ?? 0 }
        set { UserDefaults.standard.set(NSNumber(value: newValue), forKey: Keys.lastTime) }
    }
    /// Bookmark Chrome yang pernah diambil: yang Anda hapus di PY-Surf tidak muncul lagi.
    @ObservationIgnored private var importedBookmarkURLs: Set<String> = []

    private enum Keys {
        static let folder = "chromeSyncFolder"
        static let profile = "chromeSyncProfile"
        static let bookmarks = "chromeSyncBookmarks"
        static let lastTime = "chromeSyncLastTime"
    }

    private let termsURL = StorageLocation.file("chrome-searches.json")
    private let importedURL = StorageLocation.file("chrome-bookmarks-imported.json")

    init() {
        let defaults = UserDefaults.standard
        profileID = defaults.string(forKey: Keys.profile) ?? "Default"
        syncBookmarks = defaults.object(forKey: Keys.bookmarks) as? Bool ?? true
        if let data = try? Data(contentsOf: termsURL),
           let terms = try? JSONDecoder().decode([SearchTerm].self, from: data) {
            searchTerms = terms
        }
        if let data = try? Data(contentsOf: importedURL),
           let urls = try? JSONDecoder().decode(Set<String>.self, from: data) {
            importedBookmarkURLs = urls
        }
        // Setelah AppServices selesai dibuat (sinkron memakai AppServices.shared).
        Task { @MainActor [weak self] in self?.restoreFolder() }
    }

    // MARK: - Hubungkan / putuskan

    /// Minta izin folder data Chrome (sekali saja).
    func connect() {
        let panel = NSOpenPanel()
        panel.title = tr("Izinkan PY-Surf membaca data Chrome", "Allow PY-Surf to read Chrome data")
        panel.message = tr("Folder \"Chrome\" sudah dipilihkan. Klik Izinkan. PY-Surf hanya membaca riwayat, pencarian, dan bookmark; tidak pernah mengubah data Chrome dan tidak membaca kata sandi.",
                           "The \"Chrome\" folder is already selected. Click Allow. PY-Surf only reads history, searches, and bookmarks; it never changes Chrome's data and doesn't read passwords.")
        panel.prompt = tr("Izinkan", "Allow")
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        let chrome = Self.realHome.appendingPathComponent("Library/Application Support/Google/Chrome", isDirectory: true)
        panel.directoryURL = chrome.deletingLastPathComponent()
        if FileManager.default.fileExists(atPath: chrome.path) {
            panel.directoryURL = chrome
        }
        guard panel.runModal() == .OK, var url = panel.url else { return }
        // Bila yang dipilih folder profil (mis. "Default"), naik satu tingkat.
        if FileManager.default.fileExists(atPath: url.appendingPathComponent("History").path) {
            profileID = url.lastPathComponent
            url = url.deletingLastPathComponent()
        }
        guard FileManager.default.fileExists(atPath: url.appendingPathComponent("Local State").path)
                || FileManager.default.fileExists(atPath: url.appendingPathComponent("Default").path) else {
            let alert = NSAlert()
            alert.messageText = tr("Ini bukan folder data Chrome", "This isn't Chrome's data folder")
            alert.informativeText = tr("Pilih folder Library → Application Support → Google → Chrome.",
                                       "Choose Library → Application Support → Google → Chrome.")
            alert.runModal()
            return
        }
        guard let data = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) else { return }
        UserDefaults.standard.set(data, forKey: Keys.folder)
        lastChromeTime = 0
        lastHistoryModified = nil
        lastBookmarksModified = nil
        restoreFolder()
    }

    func disconnect() {
        timer?.invalidate()
        timer = nil
        folderURL?.stopAccessingSecurityScopedResource()
        folderURL = nil
        isConnected = false
        UserDefaults.standard.removeObject(forKey: Keys.folder)
        lastResult = nil
    }

    /// Hapus semua yang pernah diambil dari Chrome (riwayat & pencarian; bookmark tetap).
    func removeImportedHistory() {
        HistoryStore.shared.removeAll(source: Self.source)
        searchTerms = []
        saveTerms()
        lastChromeTime = 0
    }

    private func restoreFolder() {
        guard let data = UserDefaults.standard.data(forKey: Keys.folder) else { return }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &stale),
              url.startAccessingSecurityScopedResource() else { return }
        if stale, let fresh = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(fresh, forKey: Keys.folder)
        }
        folderURL = url
        isConnected = true
        loadProfiles()
        syncNow()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in
            MainActor.assumeIsolated { ChromeSync.sharedIfConnected?.syncIfChanged() }
        }
    }

    private static var sharedIfConnected: ChromeSync? {
        let sync = AppServices.shared.chromeSync
        return sync.isConnected ? sync : nil
    }

    private func loadProfiles() {
        guard let folderURL else { return }
        var result: [Profile] = []
        if let data = try? Data(contentsOf: folderURL.appendingPathComponent("Local State")),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let cache = (json["profile"] as? [String: Any])?["info_cache"] as? [String: Any] {
            for (dir, info) in cache {
                let name = ((info as? [String: Any])?["name"] as? String) ?? dir
                result.append(Profile(id: dir, name: name))
            }
        }
        if result.isEmpty { result = [Profile(id: "Default", name: "Default")] }
        profiles = result.sorted { $0.id == "Default" ? true : ($1.id == "Default" ? false : $0.name < $1.name) }
        if !profiles.contains(where: { $0.id == profileID }), let first = profiles.first {
            profileID = first.id
        }
    }

    // MARK: - Sinkron

    func syncNow() {
        lastHistoryModified = nil
        lastBookmarksModified = nil
        syncIfChanged()
    }

    /// Hanya membaca bila file Chrome berubah sejak pengecekan terakhir.
    func syncIfChanged() {
        guard let folderURL, !isSyncing else { return }
        let profile = folderURL.appendingPathComponent(profileID, isDirectory: true)
        let history = profile.appendingPathComponent("History")
        let bookmarks = profile.appendingPathComponent("Bookmarks")
        let historyDate = Self.modified(history)
        let bookmarksDate = Self.modified(bookmarks)
        let historyChanged = historyDate != nil && historyDate != lastHistoryModified
        let bookmarksChanged = syncBookmarks && bookmarksDate != nil && bookmarksDate != lastBookmarksModified
        guard historyChanged || bookmarksChanged else { return }

        isSyncing = true
        let since = lastChromeTime
        Task.detached(priority: .utility) {
            let historyResult = historyChanged ? Self.readHistory(at: history, since: since) : nil
            let bookmarkResult = bookmarksChanged ? Self.readBookmarks(at: bookmarks) : nil
            await MainActor.run {
                self.apply(history: historyResult, bookmarks: bookmarkResult)
                if historyChanged { self.lastHistoryModified = historyDate }
                if bookmarksChanged { self.lastBookmarksModified = bookmarksDate }
                self.isSyncing = false
            }
        }
    }

    private func apply(history: HistoryRead?, bookmarks: [(url: URL, title: String, folder: String?)]?) {
        var parts: [String] = []
        if let history {
            if history.failed {
                parts.append(tr("riwayat tidak terbaca", "history couldn't be read"))
            } else {
                let added = HistoryStore.shared.importVisits(history.visits.map { ($0.url, $0.title, $0.date) }, source: Self.source)
                if !history.terms.isEmpty {
                    var merged = history.terms + searchTerms
                    var seen = Set<String>()
                    merged = merged.filter { seen.insert($0.term.lowercased()).inserted }
                    searchTerms = Array(merged.sorted { $0.date > $1.date }.prefix(2_000))
                    saveTerms()
                }
                if history.maxTime > lastChromeTime { lastChromeTime = history.maxTime }
                if added > 0 || !history.terms.isEmpty {
                    parts.append(tr("\(added) halaman, \(history.terms.count) pencarian", "\(added) pages, \(history.terms.count) searches"))
                }
            }
        }
        if let bookmarks {
            let fresh = bookmarks.filter { !importedBookmarkURLs.contains($0.url.absoluteString) }
            if !fresh.isEmpty {
                let added = AppServices.shared.bookmarks.importItems(fresh)
                importedBookmarkURLs.formUnion(fresh.map(\.url.absoluteString))
                saveImported()
                if added > 0 { parts.append(tr("\(added) bookmark", "\(added) bookmarks")) }
            } else if importedBookmarkURLs.isEmpty {
                // Sinkron pertama tanpa bookmark baru: catat semuanya sebagai sudah diambil.
                importedBookmarkURLs.formUnion(bookmarks.map(\.url.absoluteString))
                saveImported()
            }
        }
        lastSync = Date()
        if !parts.isEmpty { lastResult = tr("Baru dari Chrome: ", "New from Chrome: ") + parts.joined(separator: ", ") }
    }

    // MARK: - Membaca file Chrome

    static let source = "chrome"

    struct Visit: Sendable {
        let url: URL
        let title: String
        let date: Date
    }

    struct HistoryRead: Sendable {
        var visits: [Visit] = []
        var terms: [SearchTerm] = []
        var maxTime: Int64 = 0
        var failed = false
    }

    /// Chrome mengunci "History" selama berjalan: baca salinannya di folder sementara.
    nonisolated static func readHistory(at file: URL, since: Int64) -> HistoryRead {
        var result = HistoryRead()
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("pysurf-chrome-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: temp) }
        do {
            try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
            let copy = temp.appendingPathComponent("History")
            try FileManager.default.copyItem(at: file, to: copy)
            // Hanya WAL; file -journal yang "panas" bisa membuat salinan read-only gagal dibuka.
            for suffix in ["-wal"] {
                let side = file.deletingLastPathComponent().appendingPathComponent("History" + suffix)
                if FileManager.default.fileExists(atPath: side.path) {
                    try? FileManager.default.copyItem(at: side, to: temp.appendingPathComponent("History" + suffix))
                }
            }

            var db: OpaquePointer?
            guard sqlite3_open_v2(copy.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
                sqlite3_close(db)
                result.failed = true
                return result
            }
            defer { sqlite3_close(db) }

            // Sinkron pertama: 90 hari terakhir saja.
            let ninetyDaysAgo = chromeTime(Date().addingTimeInterval(-90 * 86_400))
            let from = since > 0 ? since : ninetyDaysAgo

            let visitsSQL = """
            SELECT u.url, u.title, v.visit_time FROM visits v JOIN urls u ON u.id = v.url
            WHERE v.visit_time > ? AND u.hidden = 0 ORDER BY v.visit_time DESC LIMIT 5000
            """
            var statement: OpaquePointer?
            if sqlite3_prepare_v2(db, visitsSQL, -1, &statement, nil) == SQLITE_OK {
                sqlite3_bind_int64(statement, 1, from)
                while sqlite3_step(statement) == SQLITE_ROW {
                    guard let rawURL = sqlite3_column_text(statement, 0),
                          let url = URL(string: String(cString: rawURL)),
                          let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { continue }
                    let title = sqlite3_column_text(statement, 1).map { String(cString: $0) } ?? ""
                    let time = sqlite3_column_int64(statement, 2)
                    result.maxTime = max(result.maxTime, time)
                    result.visits.append(Visit(url: url, title: title, date: date(fromChromeTime: time)))
                }
            } else {
                result.failed = true
            }
            sqlite3_finalize(statement)

            let termsSQL = """
            SELECT k.term, MAX(u.last_visit_time) FROM keyword_search_terms k JOIN urls u ON u.id = k.url_id
            WHERE u.last_visit_time > ? GROUP BY k.term ORDER BY 2 DESC LIMIT 2000
            """
            statement = nil
            if sqlite3_prepare_v2(db, termsSQL, -1, &statement, nil) == SQLITE_OK {
                sqlite3_bind_int64(statement, 1, from)
                while sqlite3_step(statement) == SQLITE_ROW {
                    guard let raw = sqlite3_column_text(statement, 0) else { continue }
                    let term = String(cString: raw).trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !term.isEmpty else { continue }
                    result.terms.append(SearchTerm(term: term, date: date(fromChromeTime: sqlite3_column_int64(statement, 1))))
                }
            }
            sqlite3_finalize(statement)
        } catch {
            result.failed = true
        }
        return result
    }

    /// File "Bookmarks" Chrome (JSON). Folder di bilah bookmark menjadi kategori "Chrome – <nama>".
    nonisolated static func readBookmarks(at file: URL) -> [(url: URL, title: String, folder: String?)]? {
        guard let data = try? Data(contentsOf: file),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let roots = json["roots"] as? [String: Any] else { return nil }
        var out: [(url: URL, title: String, folder: String?)] = []
        func walk(_ node: [String: Any], folder: String?) {
            let type = node["type"] as? String
            let name = (node["name"] as? String) ?? ""
            if type == "url" {
                if let raw = node["url"] as? String, let url = URL(string: raw),
                   let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                    out.append((url, name, folder))
                }
            } else if let children = node["children"] as? [[String: Any]] {
                for child in children { walk(child, folder: folder) }
            }
        }
        for key in ["bookmark_bar", "other", "synced"] {
            guard let root = roots[key] as? [String: Any], let children = root["children"] as? [[String: Any]] else { continue }
            for child in children {
                if (child["type"] as? String) == "folder" {
                    let name = (child["name"] as? String) ?? ""
                    walk(child, folder: "Chrome – " + name)
                } else {
                    walk(child, folder: "Chrome")
                }
            }
        }
        return out
    }

    // MARK: - Pembantu

    /// Waktu Chrome: mikrodetik sejak 1 Januari 1601.
    nonisolated static func date(fromChromeTime time: Int64) -> Date {
        Date(timeIntervalSince1970: Double(time) / 1_000_000 - 11_644_473_600)
    }

    nonisolated static func chromeTime(_ date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 + 11_644_473_600) * 1_000_000)
    }

    nonisolated private static func modified(_ url: URL) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
    }

    private static var realHome: URL {
        if let entry = getpwuid(getuid()), let home = entry.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: home), isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    private func saveTerms() {
        if let data = try? JSONEncoder().encode(searchTerms) { try? data.write(to: termsURL, options: .atomic) }
    }

    private func saveImported() {
        if let data = try? JSONEncoder().encode(importedBookmarkURLs) { try? data.write(to: importedURL, options: .atomic) }
    }

    /// Kata kunci Chrome yang cocok dengan ketikan (untuk saran address bar).
    func matchingTerms(_ query: String, limit: Int = 3) -> [String] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard q.count >= 2 else { return [] }
        var out: [String] = []
        for item in searchTerms where item.term.lowercased().hasPrefix(q) && item.term.lowercased() != q {
            out.append(item.term)
            if out.count >= limit { break }
        }
        return out
    }
}

// MARK: - Ambil tab yang terbuka di Chrome (1.5)

extension ChromeSync {
    /// Semua tab yang sedang terbuka di Chrome menjadi tab "tidur" di PY-Surf (dimuat saat dibuka,
    /// jadi tidak langsung memakan RAM). Memakai AppleScript; macOS meminta izin sekali.
    func importOpenTabs(into manager: TabManager) {
        guard NSRunningApplication.runningApplications(withBundleIdentifier: "com.google.Chrome").first != nil else {
            Self.inform(tr("Chrome tidak sedang berjalan", "Chrome isn't running"),
                        tr("Buka Chrome dulu, lalu coba lagi.", "Open Chrome first, then try again."))
            return
        }
        let source = """
        tell application id "com.google.Chrome"
            set out to ""
            repeat with w in windows
                repeat with t in tabs of w
                    set out to out & (URL of t) & tab & (title of t) & linefeed
                end repeat
            end repeat
            return out
        end tell
        """
        var error: NSDictionary?
        guard let result = NSAppleScript(source: source)?.executeAndReturnError(&error), error == nil else {
            let code = (error?[NSAppleScript.errorNumber] as? Int) ?? 0
            if code == -1743 {
                Self.inform(tr("PY-Surf belum diizinkan mengakses Chrome", "PY-Surf isn't allowed to control Chrome yet"),
                            tr("Buka Pengaturan Sistem → Privasi & Keamanan → Otomasi, lalu nyalakan Google Chrome di bawah PY-Surf.",
                               "Open System Settings → Privacy & Security → Automation, then turn on Google Chrome under PY-Surf."))
            } else {
                Self.inform(tr("Tab Chrome tidak bisa diambil", "Couldn't get Chrome's tabs"),
                            (error?[NSAppleScript.errorMessage] as? String) ?? "")
            }
            return
        }
        let open = Set(manager.tabs.compactMap { $0.displayURL?.absoluteString })
        var added = 0
        for line in (result.stringValue ?? "").split(separator: "\n") {
            let parts = line.split(separator: "\t", maxSplits: 1).map(String.init)
            guard let raw = parts.first, let url = URL(string: raw),
                  let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
                  !open.contains(url.absoluteString) else { continue }
            manager.appendSuspendedTab(url: url, title: parts.count > 1 ? parts[1] : (url.host() ?? raw))
            added += 1
        }
        manager.saveSession()
        Self.inform(added > 0 ? tr("\(added) tab dari Chrome ditambahkan", "\(added) tabs added from Chrome")
                              : tr("Tidak ada tab baru", "No new tabs"),
                    added > 0 ? tr("Tab-tab itu \"tidur\" dan baru dimuat saat Anda membukanya, jadi tidak langsung memakan RAM.",
                                   "They're asleep and only load when you open them, so they don't use RAM right away.")
                              : tr("Semua tab Chrome sudah terbuka di PY-Surf.", "All of Chrome's tabs are already open in PY-Surf."))
    }

    private static func inform(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.runModal()
    }
}
