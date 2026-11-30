//
//  Updater.swift
//  PY-Surf
//
//  Pemeriksaan pembaruan dari GitHub Releases (repo periyad1/PY-Surf).
//
//  Berbeda dengan PY-Sys, PY-Surf berjalan di App Sandbox sehingga tidak boleh
//  mengganti dirinya sendiri di /Applications. Jadi alurnya:
//  cek versi → banner → unduh DMG ke Downloads (dengan karantina) → buka DMG →
//  pengguna menyeret PY-Surf ke Applications.
//

import AppKit
import Foundation
import Observation

private struct GitHubRelease: Decodable {
    struct Asset: Decodable {
        let name: String
        let browserDownloadURL: String

        enum CodingKeys: String, CodingKey {
            case name
            case browserDownloadURL = "browser_download_url"
        }
    }

    let tagName: String
    let body: String?
    let htmlURL: String
    let assets: [Asset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case body
        case htmlURL = "html_url"
        case assets
    }
}

@MainActor
@Observable
final class Updater {
    static let shared = Updater()
    static let repo = "periyad1/PY-Surf"

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    var autoCheck: Bool {
        didSet { UserDefaults.standard.set(autoCheck, forKey: Keys.auto) }
    }

    private(set) var isChecking = false
    private(set) var isDownloading = false
    private(set) var status: String?
    private(set) var latestVersion: String?
    private(set) var notes = ""
    private(set) var pageURL: URL?
    private(set) var downloadedDMG: URL?
    @ObservationIgnored private var dmgURL: URL?

    private var dismissedVersion: String? {
        didSet { UserDefaults.standard.set(dismissedVersion, forKey: Keys.dismissed) }
    }

    @ObservationIgnored private var timer: Timer?

    private enum Keys {
        static let auto = "updateAuto"
        static let last = "updateLast"
        static let dismissed = "updateDismissed"
    }

    var isUpdateAvailable: Bool {
        latestVersion.map { Self.isNewer($0, than: Self.currentVersion) } ?? false
    }

    var showBanner: Bool {
        isUpdateAvailable && (dismissedVersion != latestVersion || isDownloading || downloadedDMG != nil)
    }

    private init() {
        autoCheck = UserDefaults.standard.object(forKey: Keys.auto) as? Bool ?? true
        dismissedVersion = UserDefaults.standard.string(forKey: Keys.dismissed)
    }

    /// "0.10" > "0.9", "0.2.1" > "0.2.0"
    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0.filter(\.isNumber)) ?? 0 }
        let y = b.split(separator: ".").map { Int($0.filter(\.isNumber)) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0
            let q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }

    // MARK: - Pemeriksaan

    /// Cek saat PY-Surf dibuka, lalu tiap 6 jam; ke GitHub paling sering sekali sehari.
    func startAutomaticChecks() {
        checkIfDue()
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 6 * 3600, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkIfDue() }
        }
        timer.tolerance = 600
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func checkIfDue() {
        guard autoCheck else { return }
        let last = UserDefaults.standard.object(forKey: Keys.last) as? Date ?? .distantPast
        if Date().timeIntervalSince(last) > 86_000 {
            Task { await check(userInitiated: false) }
        }
    }

    /// Dari menu "Periksa Pembaruan…": tampilkan hasilnya walau tidak ada versi baru.
    func checkFromMenu() async {
        await check(userInitiated: true)
        guard !isUpdateAvailable else { return }
        let alert = NSAlert()
        alert.messageText = tr("Pembaruan PY-Surf", "PY-Surf Updates")
        alert.informativeText = status ?? tr("Tidak ada informasi.", "No information.")
        alert.runModal()
    }

    func check(userInitiated: Bool) async {
        guard !isChecking, let url = URL(string: "https://api.github.com/repos/\(Self.repo)/releases/latest") else { return }
        isChecking = true
        defer { isChecking = false }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode == 404 {
                status = tr("Belum ada rilis PY-Surf di GitHub.", "There are no PY-Surf releases on GitHub yet.")
                return
            }
            let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
            UserDefaults.standard.set(Date(), forKey: Keys.last)

            let version = release.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            latestVersion = version
            notes = release.body ?? ""
            pageURL = URL(string: release.htmlURL)
            dmgURL = release.assets
                .first { $0.name.hasSuffix(".dmg") }
                .flatMap { URL(string: $0.browserDownloadURL) }

            if isUpdateAvailable {
                status = tr("Versi \(version) tersedia (Anda memakai \(Self.currentVersion)).", "Version \(version) is available (you have \(Self.currentVersion)).")
                if userInitiated { dismissedVersion = nil }
            } else {
                status = tr("PY-Surf sudah versi terbaru (\(Self.currentVersion)).", "PY-Surf is up to date (\(Self.currentVersion)).")
            }
        } catch {
            status = tr("Gagal memeriksa pembaruan: ", "Couldn't check for updates: ") + error.localizedDescription
        }
    }

    func dismiss() {
        dismissedVersion = latestVersion
        downloadedDMG = nil
    }

    // MARK: - Unduh

    func downloadUpdate() async {
        guard let dmgURL else {
            // Rilis tanpa DMG: buka halaman rilisnya.
            if let pageURL { AppServices.shared.mainManager.newTab(url: pageURL) }
            return
        }
        isDownloading = true
        defer { isDownloading = false }
        status = tr("Mengunduh pembaruan…", "Downloading the update…")

        do {
            let (temporaryURL, _) = try await URLSession.shared.download(from: dmgURL)
            let destination = DownloadManager.uniqueDestination(for: dmgURL.lastPathComponent)
            try FileManager.default.moveItem(at: temporaryURL, to: destination)
            DownloadManager.applyQuarantine(to: destination, source: dmgURL)
            downloadedDMG = destination
            status = tr("Pembaruan sudah diunduh ke folder Downloads.", "The update was downloaded to your Downloads folder.")
            openDownloadedDMG()
        } catch {
            status = tr("Unduhan gagal: ", "Download failed: ") + error.localizedDescription
        }
    }

    func openDownloadedDMG() {
        guard let downloadedDMG else { return }
        NSWorkspace.shared.open(downloadedDMG)
    }
}
