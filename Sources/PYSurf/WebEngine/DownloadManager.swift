//
//  DownloadManager.swift
//  PY-Surf
//
//  Mengelola unduhan WKWebView: menyimpan ke folder Downloads dengan nama unik,
//  memantau progres, dan menandai file dengan atribut karantina
//  (com.apple.quarantine) agar Gatekeeper memeriksanya sebelum dibuka.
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
    var filename: String
    var destination: URL?
    var progress: Double = 0
    var state: State = .downloading

    /// Lokasi sementara di container PY-Surf selama mengunduh.
    @ObservationIgnored var temporaryURL: URL?

    @ObservationIgnored weak var download: WKDownload?
    @ObservationIgnored var progressObservation: NSKeyValueObservation?

    init(sourceURL: URL?) {
        self.sourceURL = sourceURL
        self.filename = sourceURL?.lastPathComponent ?? "Unduhan"
    }
}

@MainActor
@Observable
final class DownloadManager: NSObject {
    private(set) var items: [DownloadItem] = []

    var activeCount: Int {
        items.filter { $0.state == .downloading }.count
    }

    @ObservationIgnored private var itemsByDownload: [ObjectIdentifier: DownloadItem] = [:]

    func track(_ download: WKDownload) {
        let item = DownloadItem(sourceURL: download.originalRequest?.url)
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

    func clearFinished() {
        items.removeAll { $0.state != .downloading }
    }

    // MARK: - Helpers

    private func trackedItem(for download: WKDownload) -> DownloadItem? {
        itemsByDownload[ObjectIdentifier(download)]
    }

    private func finish(_ download: WKDownload) {
        itemsByDownload[ObjectIdentifier(download)]?.progressObservation = nil
        itemsByDownload[ObjectIdentifier(download)] = nil
    }

    /// Folder Downloads pengguna yang asli (/Users/<nama>/Downloads), bukan jalur
    /// container sandbox, agar file langsung terlihat di Finder.
    static var downloadsFolder: URL {
        if let entry = getpwuid(getuid()), let home = entry.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: home), isDirectory: true)
                .appendingPathComponent("Downloads", isDirectory: true)
        }
        return FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
    }

    /// Folder Downloads + nama file unik: "laporan.pdf", "laporan (1).pdf", …
    static func uniqueDestination(for suggestedFilename: String) -> URL {
        let folder = downloadsFolder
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
            trackedItem(for: download)?.state = .failed("Folder sementara tidak bisa dibuat: \(error.localizedDescription)")
            return nil
        }
        let temporary = folder.appendingPathComponent(safeName.isEmpty ? "unduhan" : safeName)
        if let item = trackedItem(for: download) {
            item.filename = temporary.lastPathComponent
            item.temporaryURL = temporary
        }
        return temporary
    }

    func downloadDidFinish(_ download: WKDownload) {
        if let item = trackedItem(for: download), let temporary = item.temporaryURL {
            item.progress = 1
            let destination = Self.uniqueDestination(for: item.filename)
            do {
                try FileManager.default.moveItem(at: temporary, to: destination)
                try? FileManager.default.removeItem(at: temporary.deletingLastPathComponent())
                item.destination = destination
                item.filename = destination.lastPathComponent
                item.state = .finished
                Self.applyQuarantine(to: destination, source: item.sourceURL)
            } catch {
                item.state = .failed("Tidak bisa menyimpan ke Downloads: \(error.localizedDescription)")
            }
        }
        finish(download)
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        if let item = trackedItem(for: download) {
            if item.state != .cancelled {
                let nsError = error as NSError
                item.state = nsError.code == NSURLErrorCancelled ? .cancelled : .failed(error.localizedDescription)
            }
            if let temporary = item.temporaryURL {
                try? FileManager.default.removeItem(at: temporary.deletingLastPathComponent())
            }
        }
        finish(download)
    }
}
