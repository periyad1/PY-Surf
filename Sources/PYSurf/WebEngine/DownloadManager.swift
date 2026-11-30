//
//  DownloadManager.swift
//  PY-Surf
//
//  Mengelola unduhan WKWebView: menyimpan ke folder Downloads dengan nama unik,
//  memantau progres, menandai file dengan atribut karantina
//  (com.apple.quarantine) agar Gatekeeper memeriksanya sebelum dibuka,
//  dan mencatatnya di riwayat unduhan (kecuali dari jendela private).
//

import AppKit
import CoreServices
import Foundation
import Observation
import WebKit

@MainActor
@Observable
final class DownloadItem: Identifiable {
    enum State: Equatable {
        case downloading
        case finished
        case failed(String)
        case cancelled
    }

    let id = UUID()
    let sourceURL: URL?
    let isPrivate: Bool
    var filename: String
    var destination: URL?
    var progress: Double = 0
    var state: State = .downloading

    /// Lokasi sementara di container PY-Surf selama mengunduh.
    @ObservationIgnored var temporaryURL: URL?
    /// Tujuan yang dipilih pengguna lewat "Simpan Sebagai…" (nil = ikuti pengaturan).
    @ObservationIgnored var chosenDestination: URL?

    @ObservationIgnored weak var download: WKDownload?
    @ObservationIgnored var progressObservation: NSKeyValueObservation?

    init(sourceURL: URL?, isPrivate: Bool, filename: String? = nil) {
        self.sourceURL = sourceURL
        self.isPrivate = isPrivate
        self.filename = filename ?? sourceURL?.lastPathComponent ?? "download"
    }
}

@MainActor
@Observable
final class DownloadManager: NSObject {
    private(set) var items: [DownloadItem] = []

    /// Riwayat permanen (jendela "Riwayat Unduhan").
    @ObservationIgnored let history = DownloadHistoryStore()

    var activeCount: Int {
        items.filter { $0.state == .downloading }.count
    }

    @ObservationIgnored private var itemsByDownload: [ObjectIdentifier: DownloadItem] = [:]

    // MARK: - Lokasi penyimpanan

    enum SaveMode: String, CaseIterable, Identifiable {
        /// Langsung ke folder Downloads.
        case downloads
        /// Tanyakan lokasi & nama setiap kali (dialog Simpan Sebagai…).
        case ask
        /// Langsung ke folder pilihan pengguna.
        case folder

        var id: String { rawValue }

        @MainActor var title: String {
            switch self {
            case .downloads: return tr("Simpan langsung ke folder Downloads", "Save straight to Downloads")
            case .ask: return tr("Tanyakan lokasi setiap kali", "Ask where to save each time")
            case .folder: return tr("Simpan langsung ke folder pilihan", "Save straight to a chosen folder")
            }
        }
    }

    var saveMode: SaveMode {
        didSet { UserDefaults.standard.set(saveMode.rawValue, forKey: "downloadSaveMode") }
    }

    /// Folder pilihan untuk mode .folder (diakses lewat security-scoped bookmark).
    private(set) var customFolder: URL?

    /// "Unduh … Sebagai…" dari menu klik kanan: tanyakan lokasi untuk unduhan berikutnya saja.
    @ObservationIgnored private var askOnceUntil: Date?

    override init() {
        saveMode = SaveMode(rawValue: UserDefaults.standard.string(forKey: "downloadSaveMode") ?? "") ?? .downloads
        super.init()
        customFolder = Self.resolveFolderBookmark()
    }

    /// Nama folder tujuan saat ini, untuk ditampilkan.
    var destinationDescription: String {
        switch saveMode {
        case .downloads: return "Downloads"
        case .ask: return tr("Ditanyakan setiap kali", "Asked each time")
        case .folder: return customFolder?.lastPathComponent ?? "Downloads"
        }
    }

    func askForNextDownload() {
        askOnceUntil = Date().addingTimeInterval(30)
    }

    private func consumeAskOnce() -> Bool {
        defer { askOnceUntil = nil }
        guard let until = askOnceUntil else { return false }
        return until > Date()
    }

    /// Pilih folder tujuan unduhan (mode .folder). Mengembalikan true bila berhasil.
    @discardableResult
    func chooseCustomFolder() -> Bool {
        let panel = NSOpenPanel()
        panel.title = tr("Pilih Folder Unduhan", "Choose Download Folder")
        panel.prompt = tr("Pilih", "Choose")
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = customFolder ?? Self.downloadsFolder
        guard panel.runModal() == .OK, let url = panel.url,
              let data = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
        else { return false }
        UserDefaults.standard.set(data, forKey: "downloadFolderBookmark")
        customFolder = url
        saveMode = .folder
        return true
    }

    private static func resolveFolderBookmark() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: "downloadFolderBookmark") else { return nil }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &stale)
        else { return nil }
        if stale, let fresh = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(fresh, forKey: "downloadFolderBookmark")
        }
        return url
    }

    /// Dialog "Simpan Sebagai…". nil = dibatalkan.
    private func askDestination(for filename: String) -> URL? {
        let panel = NSSavePanel()
        panel.title = tr("Simpan Unduhan", "Save Download")
        panel.nameFieldStringValue = filename
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        if let last = UserDefaults.standard.string(forKey: "downloadLastAskFolder") {
            panel.directoryURL = URL(fileURLWithPath: last, isDirectory: true)
        } else {
            panel.directoryURL = Self.downloadsFolder
        }
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        UserDefaults.standard.set(url.deletingLastPathComponent().path, forKey: "downloadLastAskFolder")
        return url
    }

    /// Perlu dialog untuk unduhan ini? (pengaturan "tanyakan", atau "…Sebagai…" dari menu)
    private func shouldAsk() -> Bool {
        let once = consumeAskOnce()
        return once || saveMode == .ask
    }

    /// Pindahkan file sementara ke tujuan akhirnya. Mengembalikan lokasi akhir.
    private func place(_ temporary: URL, filename: String, chosen: URL?) throws -> URL {
        if let chosen {
            // Pengguna sudah menyetujui "Ganti" di dialog bila file itu sudah ada.
            if FileManager.default.fileExists(atPath: chosen.path) {
                try FileManager.default.removeItem(at: chosen)
            }
            try FileManager.default.moveItem(at: temporary, to: chosen)
            return chosen
        }
        if saveMode == .folder, let folder = customFolder {
            let scoped = folder.startAccessingSecurityScopedResource()
            defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
            if FileManager.default.fileExists(atPath: folder.path) {
                let destination = Self.uniqueDestination(for: filename, in: folder)
                try FileManager.default.moveItem(at: temporary, to: destination)
                return destination
            }
            Log.download.error("folder unduhan pilihan tidak ada, pakai Downloads")
        }
        let destination = Self.uniqueDestination(for: filename)
        try FileManager.default.moveItem(at: temporary, to: destination)
        return destination
    }

    /// Tulis data (gambar tertanam) ke tujuan akhir.
    private func place(data: Data, filename: String, chosen: URL?) throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("PYSurfDownloads", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let temporary = folder.appendingPathComponent(filename)
        try data.write(to: temporary, options: .atomic)
        defer { try? FileManager.default.removeItem(at: folder) }
        return try place(temporary, filename: filename, chosen: chosen)
    }

    func track(_ download: WKDownload, isPrivate: Bool) {
        Log.download.info("track \(download.originalRequest?.url?.absoluteString ?? "-", privacy: .public)")
        let item = DownloadItem(sourceURL: download.originalRequest?.url, isPrivate: isPrivate)
        item.download = download
        item.progressObservation = download.progress.observe(\.fractionCompleted) { [weak item] progress, _ in
            let value = progress.fractionCompleted
            guard let item else { return }
            Task { @MainActor in item.progress = value }
        }
        items.insert(item, at: 0)
        itemsByDownload[ObjectIdentifier(download)] = item
        download.delegate = self
    }

    func cancel(_ item: DownloadItem) {
        item.state = .cancelled
        item.download?.cancel { _ in }
    }

    func showInFinder(_ item: DownloadItem) {
        guard let url = item.destination else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func open(_ item: DownloadItem) {
        guard let url = item.destination, item.state == .finished else { return }
        NSWorkspace.shared.open(url)
    }

    /// Tampilkan kegagalan di daftar unduhan (agar pengguna tahu apa yang terjadi).
    func reportFailure(filename: String, message: String, isPrivate: Bool) {
        Log.download.error("\(filename, privacy: .public): \(message, privacy: .public)")
        let item = DownloadItem(sourceURL: nil, isPrivate: isPrivate, filename: filename)
        item.state = .failed(message)
        items.insert(item, at: 0)
        record(item)
    }

    /// Simpan gambar/file yang tertanam di halaman (data:…;base64,…) langsung ke Downloads.
    func save(dataURL: URL, isPrivate: Bool) {
        let imageName = tr("Gambar", "Image")
        let text = dataURL.absoluteString
        guard text.lowercased().hasPrefix("data:"), let comma = text.firstIndex(of: ",") else {
            reportFailure(filename: imageName, message: tr("Data gambar tidak valid.", "Invalid image data."), isPrivate: isPrivate)
            return
        }
        let header = text[text.index(text.startIndex, offsetBy: 5)..<comma].lowercased()
        let payload = String(text[text.index(after: comma)...])
        let mime = header.split(separator: ";").first.map(String.init) ?? ""

        let data: Data?
        if header.hasSuffix(";base64") {
            data = Data(base64Encoded: payload.removingPercentEncoding ?? payload, options: .ignoreUnknownCharacters)
        } else {
            data = payload.removingPercentEncoding?.data(using: .utf8)
        }
        guard let data, !data.isEmpty else {
            reportFailure(filename: imageName, message: tr("Data gambar tidak bisa dibaca.", "The image data can't be read."), isPrivate: isPrivate)
            return
        }

        let extensions = [
            "image/jpeg": "jpg", "image/png": "png", "image/gif": "gif", "image/webp": "webp",
            "image/svg+xml": "svg", "image/avif": "avif", "image/heic": "heic", "application/pdf": "pdf",
        ]
        let baseName = tr("gambar", "image")
        let filename = "\(baseName).\(extensions[mime] ?? "bin")"
        var chosen: URL?
        if shouldAsk() {
            guard let picked = askDestination(for: filename) else { return }   // dibatalkan
            chosen = picked
        }
        let item = DownloadItem(sourceURL: nil, isPrivate: isPrivate, filename: chosen?.lastPathComponent ?? filename)
        items.insert(item, at: 0)
        do {
            let destination = try place(data: data, filename: filename, chosen: chosen)
            item.filename = destination.lastPathComponent
            Self.applyQuarantine(to: destination, source: nil)
            item.destination = destination
            item.progress = 1
            item.state = .finished
        } catch {
            item.state = .failed(Self.saveFailedMessage(error))
        }
        record(item)
    }

    func clearFinished() {
        items.removeAll { $0.state != .downloading }
    }

    // MARK: - Helpers

    /// Catat ke riwayat permanen (bukan untuk jendela private, bukan yang dibatalkan).
    private func record(_ item: DownloadItem) {
        guard !item.isPrivate else { return }
        switch item.state {
        case .finished:
            history.add(filename: item.filename, fileURL: item.destination, sourceURL: item.sourceURL)
        case .failed(let message):
            history.add(filename: item.filename, fileURL: nil, sourceURL: item.sourceURL, failure: message)
        case .downloading, .cancelled:
            break
        }
    }

    private func trackedItem(for download: WKDownload) -> DownloadItem? {
        itemsByDownload[ObjectIdentifier(download)]
    }

    private func finish(_ download: WKDownload) {
        itemsByDownload[ObjectIdentifier(download)]?.progressObservation = nil
        itemsByDownload[ObjectIdentifier(download)] = nil
    }

    private static func saveFailedMessage(_ error: Error) -> String {
        tr("Tidak bisa menyimpan file: ", "Can't save the file: ") + error.localizedDescription
    }

    /// Folder Downloads pengguna yang asli (/Users/<nama>/Downloads), bukan jalur
    /// container sandbox, agar file langsung terlihat di Finder.
    nonisolated static var downloadsFolder: URL {
        if let entry = getpwuid(getuid()), let home = entry.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: home), isDirectory: true)
                .appendingPathComponent("Downloads", isDirectory: true)
        }
        return FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
    }

    /// Folder Downloads + nama file unik: "laporan.pdf", "laporan (1).pdf", …
    static func uniqueDestination(for suggestedFilename: String, in folder: URL = downloadsFolder) -> URL {
        let safeName = suggestedFilename.replacingOccurrences(of: "/", with: "-")
        let base = (safeName as NSString).deletingPathExtension
        let ext = (safeName as NSString).pathExtension

        var candidate = folder.appendingPathComponent(safeName)
        var counter = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            let name = ext.isEmpty ? "\(base) (\(counter))" : "\(base) (\(counter)).\(ext)"
            candidate = folder.appendingPathComponent(name)
            counter += 1
        }
        return candidate
    }

    /// Tandai file sebagai unduhan dari internet agar Gatekeeper memeriksanya.
    static func applyQuarantine(to url: URL, source: URL?) {
        var properties: [String: Any] = [
            kLSQuarantineAgentNameKey as String: "PY-Surf",
            kLSQuarantineTypeKey as String: kLSQuarantineTypeWebDownload as String,
        ]
        if let source {
            properties[kLSQuarantineDataURLKey as String] = source
        }
        var values = URLResourceValues()
        values.quarantineProperties = properties
        var fileURL = url
        try? fileURL.setResourceValues(values)
    }
}

// MARK: - WKDownloadDelegate

extension DownloadManager: WKDownloadDelegate {
    func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String
    ) async -> URL? {
        // WebKit menulis file lewat proses jaringan terpisah. Folder sementara milik
        // PY-Surf selalu diizinkan sandbox; setelah selesai, PY-Surf sendiri yang
        // memindahkannya ke ~/Downloads.
        let safeName = suggestedFilename.replacingOccurrences(of: "/", with: "-")
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("PYSurfDownloads", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            if let item = trackedItem(for: download) {
                item.state = .failed(tr("Folder sementara tidak bisa dibuat: ", "Can't create a temporary folder: ") + error.localizedDescription)
                record(item)
            }
            return nil
        }
        let temporary = folder.appendingPathComponent(safeName.isEmpty ? "download" : safeName)
        Log.download.info("tujuan sementara \(temporary.path, privacy: .public) (item ada: \(self.trackedItem(for: download) != nil))")
        // Tanyakan lokasi dulu (pengaturan "tanyakan", atau "…Sebagai…" dari menu klik kanan).
        var chosen: URL?
        if shouldAsk() {
            guard let picked = askDestination(for: temporary.lastPathComponent) else {
                try? FileManager.default.removeItem(at: folder)
                if let item = trackedItem(for: download) {
                    item.state = .cancelled
                    items.removeAll { $0.id == item.id }
                }
                return nil   // dibatalkan: unduhan tidak dimulai
            }
            chosen = picked
        }
        if let item = trackedItem(for: download) {
            item.filename = chosen?.lastPathComponent ?? temporary.lastPathComponent
            item.temporaryURL = temporary
            item.chosenDestination = chosen
        }
        return temporary
    }

    func downloadDidFinish(_ download: WKDownload) {
        if let item = trackedItem(for: download), let temporary = item.temporaryURL {
            item.progress = 1
            do {
                let destination = try place(temporary, filename: temporary.lastPathComponent, chosen: item.chosenDestination)
                Log.download.info("selesai, disimpan di \(destination.path, privacy: .public)")
                try? FileManager.default.removeItem(at: temporary.deletingLastPathComponent())
                item.destination = destination
                item.filename = destination.lastPathComponent
                item.state = .finished
                Self.applyQuarantine(to: destination, source: item.sourceURL)
            } catch {
                Log.download.error("pindah gagal: \(error.localizedDescription, privacy: .public)")
                item.state = .failed(Self.saveFailedMessage(error))
            }
            record(item)
        }
        finish(download)
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        Log.download.error("unduhan gagal: \(error.localizedDescription, privacy: .public)")
        if let item = trackedItem(for: download) {
            if item.state != .cancelled {
                let nsError = error as NSError
                item.state = nsError.code == NSURLErrorCancelled ? .cancelled : .failed(error.localizedDescription)
            }
            if let temporary = item.temporaryURL {
                try? FileManager.default.removeItem(at: temporary.deletingLastPathComponent())
            }
            record(item)
        }
        finish(download)
    }
}
