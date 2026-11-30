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

    /// Folder Downloads + nama file unik: "laporan.pdf", "laporan (1).pdf", …
    private static func uniqueDestination(for suggestedFilename: String) -> URL {
        let folder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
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
    private static func applyQuarantine(to url: URL, source: URL?) {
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
        let destination = Self.uniqueDestination(for: suggestedFilename)
        if let item = trackedItem(for: download) {
            item.filename = destination.lastPathComponent
            item.destination = destination
        }
        return destination
    }

    func downloadDidFinish(_ download: WKDownload) {
        if let item = trackedItem(for: download) {
            item.progress = 1
            item.state = .finished
            if let destination = item.destination {
                Self.applyQuarantine(to: destination, source: item.sourceURL)
            }
        }
        finish(download)
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        if let item = trackedItem(for: download), item.state != .cancelled {
            let nsError = error as NSError
            item.state = nsError.code == NSURLErrorCancelled ? .cancelled : .failed(error.localizedDescription)
        }
        finish(download)
    }
}
