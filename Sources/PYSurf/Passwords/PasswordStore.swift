//
//  PasswordStore.swift
//  PY-Surf
//
//  Kata sandi tersimpan (1.2). Kata sandinya sendiri disimpan di Keychain Mac
//  (terenkripsi oleh macOS, item "PY-Surf: <situs>"); di disk PY-Surf hanya ada
//  daftar situs + nama pengguna (passwords-index.plist, tanpa kata sandi, dan
//  tidak ikut file cadangan). Mengisi, melihat, dan mengekspor kata sandi
//  meminta Touch ID / kata sandi Mac.
//

import AppKit
import Foundation
import LocalAuthentication
import Observation
import Security
import UniformTypeIdentifiers

struct SavedLogin: Codable, Identifiable, Hashable {
    var id = UUID()
    /// Host situs, mis. "accounts.google.com".
    var host: String
    var username: String
    var created = Date()
    var lastUsed: Date?
}

@MainActor
@Observable
final class PasswordStore {
    private(set) var logins: [SavedLogin] = []
    /// Situs yang dipilih "Jangan untuk situs ini".
    private(set) var neverSave: [String] = []

    /// Tawarkan menyimpan kata sandi setelah login.
    var offerToSave: Bool {
        didSet { UserDefaults.standard.set(offerToSave, forKey: Keys.offer) }
    }
    /// Kapan form login diisi.
    enum FillMode: String, CaseIterable, Identifiable {
        /// Hanya lewat tombol 🔑 / ⌥⌘A.
        case button
        /// Saat kotak email/kata sandi diklik (bawaan).
        case onFocus
        /// Langsung saat halaman login terbuka (hanya bila ada satu akun).
        case onLoad
        var id: String { rawValue }
    }

    var fillMode: FillMode {
        didSet { UserDefaults.standard.set(fillMode.rawValue, forKey: Keys.fillMode) }
    }

    /// Minta Touch ID / kata sandi Mac sebelum mengisi.
    var requireAuthentication: Bool {
        didSet { UserDefaults.standard.set(requireAuthentication, forKey: Keys.auth) }
    }

    /// Setelah Touch ID berhasil, tidak ditanya lagi selama 5 menit.
    @ObservationIgnored private var unlockedUntil: Date?

    private enum Keys {
        static let offer = "passwordsOfferToSave"
        static let auth = "passwordsRequireAuth"
        static let fillMode = "passwordsFillMode"
    }

    private struct IndexFile: Codable {
        var logins: [SavedLogin]
        var neverSave: [String]
    }

    private static let service = "PY-Surf"
    private let fileURL = StorageLocation.file("passwords-index.plist")

    init() {
        let defaults = UserDefaults.standard
        offerToSave = defaults.object(forKey: Keys.offer) as? Bool ?? true
        requireAuthentication = defaults.object(forKey: Keys.auth) as? Bool ?? true
        fillMode = FillMode(rawValue: defaults.string(forKey: Keys.fillMode) ?? "") ?? .onFocus
        if let data = try? Data(contentsOf: fileURL),
           let index = try? PropertyListDecoder().decode(IndexFile.self, from: data) {
            logins = index.logins
            neverSave = index.neverSave
        }
    }

    // MARK: - Cari

    /// Akun untuk host ini: yang persis sama dulu, lalu yang satu domain (mis. login.x.ac.id ↔ x.ac.id).
    func logins(for host: String) -> [SavedLogin] {
        let host = host.lowercased()
        let base = Self.baseDomain(host)
        let exact = logins.filter { $0.host == host }
        let related = logins.filter { $0.host != host && Self.baseDomain($0.host) == base }
        return (exact + related.sorted { $0.host < $1.host })
    }

    /// Akun untuk isi otomatis: yang host-nya persis sama bila ada, selain itu yang satu domain.
    func autoFillCandidates(for host: String) -> [SavedLogin] {
        let all = logins(for: host)
        let exact = all.filter { $0.host == host.lowercased() }
        return exact.isEmpty ? all : exact
    }

    func login(host: String, username: String) -> SavedLogin? {
        logins.first { $0.host == host.lowercased() && $0.username == username }
    }

    func isNeverSave(_ host: String) -> Bool {
        neverSave.contains(host.lowercased())
    }

    // MARK: - Simpan / hapus

    /// Simpan atau perbarui. Mengembalikan false bila Keychain menolak.
    @discardableResult
    func save(host: String, username: String, password: String) -> Bool {
        let host = host.lowercased()
        guard !host.isEmpty, !password.isEmpty, Keychain.set(password, service: Self.keychainService(host), account: username) else {
            return false
        }
        if let index = logins.firstIndex(where: { $0.host == host && $0.username == username }) {
            logins[index].lastUsed = Date()
        } else {
            logins.append(SavedLogin(host: host, username: username))
            logins.sort { ($0.host, $0.username) < ($1.host, $1.username) }
        }
        neverSave.removeAll { $0 == host }
        persist()
        return true
    }

    func delete(_ login: SavedLogin) {
        Keychain.delete(service: Self.keychainService(login.host), account: login.username)
        logins.removeAll { $0.id == login.id }
        persist()
    }

    func addNeverSave(_ host: String) {
        let host = host.lowercased()
        guard !neverSave.contains(host) else { return }
        neverSave.append(host)
        neverSave.sort()
        persist()
    }

    func removeNeverSave(_ host: String) {
        neverSave.removeAll { $0 == host }
        persist()
    }

    /// Kata sandi tersimpan, tanpa meminta Touch ID (untuk membandingkan saat login).
    func storedPassword(for login: SavedLogin) -> String? {
        Keychain.get(service: Self.keychainService(login.host), account: login.username)
    }

    /// Kata sandi setelah Touch ID / kata sandi Mac (bila diwajibkan).
    func password(for login: SavedLogin, reason: String) async -> String? {
        guard await unlock(reason: reason) else { return nil }
        if let index = logins.firstIndex(where: { $0.id == login.id }) {
            logins[index].lastUsed = Date()
            persist()
        }
        return storedPassword(for: login)
    }

    // MARK: - Touch ID

    /// Minta Touch ID atau kata sandi Mac. force: selalu minta (mis. ekspor).
    func unlock(reason: String, force: Bool = false) async -> Bool {
        if !force {
            guard requireAuthentication else { return true }
            if let until = unlockedUntil, until > Date() { return true }
        }
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            // Mac tanpa kata sandi login: tidak ada yang bisa dimintakan.
            return true
        }
        do {
            let ok = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
            if ok { unlockedUntil = Date().addingTimeInterval(5 * 60) }
            return ok
        } catch {
            return false
        }
    }

    // MARK: - Impor / ekspor CSV

    struct ImportResult {
        var added = 0
        var updated = 0
        var skipped = 0
    }

    /// CSV dari Google Password Manager / Chrome / Edge (name,url,username,password),
    /// app Passwords Mac / Safari (Title,URL,Username,Password,…), atau Firefox ("url","username","password",…).
    func importCSV(from url: URL) -> ImportResult? {
        guard let text = (try? String(contentsOf: url, encoding: .utf8)) ?? (try? String(contentsOf: url, encoding: .isoLatin1)) else {
            return nil
        }
        let rows = CSV.parse(text)
        guard let header = rows.first?.map({ $0.trimmingCharacters(in: .whitespaces).lowercased() }) else { return nil }
        func column(_ names: [String]) -> Int? { header.firstIndex { names.contains($0) } }
        guard let urlColumn = column(["url", "website", "login_uri", "origin"]),
              let passwordColumn = column(["password", "login_password"]) else { return nil }
        let userColumn = column(["username", "login", "user", "login_username", "email"])

        var result = ImportResult()
        for row in rows.dropFirst() {
            guard row.count > max(urlColumn, passwordColumn) else { result.skipped += 1; continue }
            let address = row[urlColumn].trimmingCharacters(in: .whitespaces)
            let password = row[passwordColumn]
            let username = userColumn.flatMap { row.count > $0 ? row[$0] : nil } ?? ""
            guard !password.isEmpty, let host = Self.host(from: address) else { result.skipped += 1; continue }
            if let existing = login(host: host, username: username) {
                if storedPassword(for: existing) == password { result.skipped += 1; continue }
                if save(host: host, username: username, password: password) { result.updated += 1 } else { result.skipped += 1 }
            } else if save(host: host, username: username, password: password) {
                result.added += 1
            } else {
                result.skipped += 1
            }
        }
        return result
    }

    /// CSV format Chrome (name,url,username,password,note): bisa diimpor ke app Passwords Mac, Google, Chrome, Firefox.
    func exportCSV() -> String {
        var lines = ["name,url,username,password,note"]
        for login in logins {
            let password = storedPassword(for: login) ?? ""
            lines.append([login.host, "https://\(login.host)/", login.username, password, ""].map(CSV.escape).joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: - Pembantu

    private func persist() {
        let index = IndexFile(logins: logins, neverSave: neverSave)
        if let data = try? PropertyListEncoder().encode(index) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    private static func keychainService(_ host: String) -> String {
        "\(service): \(host)"
    }

    static func host(from address: String) -> String? {
        var text = address
        if !text.contains("://") { text = "https://" + text }
        guard let host = URL(string: text)?.host(), !host.isEmpty, host.contains(".") || host == "localhost" else { return nil }
        return host.lowercased()
    }

    /// Domain utama tanpa subdomain: "login.sso.telkomuniversity.ac.id" → "telkomuniversity.ac.id".
    static func baseDomain(_ host: String) -> String {
        let parts = host.lowercased().split(separator: ".").map(String.init)
        guard parts.count > 2 else { return parts.joined(separator: ".") }
        let secondLevel: Set<String> = ["ac", "co", "go", "or", "sch", "net", "web", "my", "biz", "mil", "ponpes", "desa", "com", "org", "edu", "gov", "gob"]
        let lastTwo = parts.suffix(2)
        let keep = (secondLevel.contains(lastTwo.first ?? "") && (lastTwo.last?.count ?? 0) == 2) ? 3 : 2
        return parts.suffix(keep).joined(separator: ".")
    }
}

// MARK: - Keychain

/// Item "kata sandi generik" di Keychain login Mac, milik PY-Surf.
@MainActor
enum Keychain {
    static func set(_ value: String, service: String, account: String) -> Bool {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecSuccess { return true }
        guard status == errSecItemNotFound else { return false }
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrLabel as String] = service
        item[kSecAttrDescription as String] = tr("Kata sandi situs web (PY-Surf)", "Website password (PY-Surf)")
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    static func get(service: String, account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(service: String, account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - CSV

enum CSV {
    /// Pengurai CSV sederhana: tanda kutip, koma dan baris baru di dalam kutip, "" sebagai kutip.
    static func parse(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var iterator = text.unicodeScalars.makeIterator()
        var pending: Unicode.Scalar? = nil

        func endField() { row.append(field); field = "" }
        func endRow() {
            endField()
            if !(row.count == 1 && row[0].isEmpty) { rows.append(row) }
            row = []
        }

        while let c = pending ?? iterator.next() {
            pending = nil
            if inQuotes {
                if c == "\"" {
                    if let next = iterator.next() {
                        if next == "\"" { field.unicodeScalars.append("\"") } else { inQuotes = false; pending = next }
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.unicodeScalars.append(c)
                }
            } else {
                switch c {
                case "\"": inQuotes = true
                case ",": endField()
                case "\r":
                    if let next = iterator.next(), next != "\n" { pending = next }
                    endRow()
                case "\n": endRow()
                case "\u{FEFF}": break
                default: field.unicodeScalars.append(c)
                }
            }
        }
        if !field.isEmpty || !row.isEmpty { endRow() }
        return rows
    }

    static func escape(_ value: String) -> String {
        guard value.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }) else { return value }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
