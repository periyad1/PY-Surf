//
//  PDFLibrary.swift
//  PY-Surf
//
//  Pustaka PDF per proyek: PDF jurnal disimpan ke folder pilihan pengguna,
//  satu subfolder per workspace, dengan nama rapi "Penulis Tahun - Judul.pdf",
//  dan dihubungkan ke referensinya.
//
//  Karena PY-Surf berjalan di sandbox, folder pustaka dipilih pengguna sekali
//  lewat panel, lalu izinnya diingat dengan security-scoped bookmark.
//  PDF diunduh lewat WKWebView tab itu sendiri, jadi login institusi
//  (IEEE, ScienceDirect, Scopus, dll.) tetap berlaku.
//

import AppKit
import Foundation
import Observation
import PDFKit
import WebKit

enum PDFSaveError: Error {
    case notPDF
    case failed(String)

    @MainActor var message: String {
        switch self {
        case .notPDF:
            return tr("Yang terunduh bukan PDF (mungkin halaman login atau penampil PDF penerbit). Buka PDF-nya di tab, lalu simpan dari sana.",
                      "The download isn't a PDF (maybe a login page or the publisher's PDF viewer). Open the PDF in a tab and save it from there.")
        case .failed(let reason):
            return tr("PDF gagal diunduh: ", "The PDF couldn't be downloaded: ") + reason
        }
    }
}

@MainActor
@Observable
final class PDFLibrary: NSObject {
    /// Folder induk pustaka (nil = belum dipilih).
    private(set) var rootURL: URL?

    private enum Keys {
        static let bookmark = "pdfLibraryBookmark"
        static let folders = "pdfLibraryFolders"
    }

    /// ID workspace → nama subfolder (tetap walau workspace diganti nama).
    @ObservationIgnored private var folderNames: [String: String]
    @ObservationIgnored private var pending: [ObjectIdentifier: PendingDownload] = [:]

    private struct PendingDownload {
        var temporaryURL: URL?
        let continuation: CheckedContinuation<Result<URL, PDFSaveError>, Never>
    }

    override init() {
        folderNames = UserDefaults.standard.dictionary(forKey: Keys.folders) as? [String: String] ?? [:]
        super.init()
        resolveBookmark()
    }

    var rootPath: String {
        guard let rootURL else { return "" }
        return (rootURL.path as NSString).abbreviatingWithTildeInPath
    }

    // MARK: - Folder pustaka

    /// Minta pengguna memilih folder pustaka. Mengembalikan false jika dibatalkan.
    @discardableResult
    func chooseRoot() -> Bool {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = tr("Pilih Folder Ini", "Choose This Folder")
        panel.message = tr("Pilih (atau buat) folder pustaka PDF PY-Surf, mis. Documents/PY-Surf. Setiap workspace mendapat subfolder sendiri.",
                           "Choose (or create) a folder for the PY-Surf PDF library, e.g. Documents/PY-Surf. Each workspace gets its own subfolder.")
        panel.directoryURL = DownloadManager.downloadsFolder
            .deletingLastPathComponent()
            .appendingPathComponent("Documents", isDirectory: true)

        guard panel.runModal() == .OK, let url = panel.url,
              let bookmark = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
        else { return false }

        UserDefaults.standard.set(bookmark, forKey: Keys.bookmark)
        rootURL = url
        return true
    }

    private func resolveBookmark() {
        guard let data = UserDefaults.standard.data(forKey: Keys.bookmark) else { return }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope,
                                 relativeTo: nil, bookmarkDataIsStale: &stale) else { return }
        rootURL = url
        if stale, let fresh = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(fresh, forKey: Keys.bookmark)
        }
    }

    /// Jalankan `body` dengan izin akses ke folder pustaka.
    private func withAccess<T>(_ body: (URL) throws -> T) rethrows -> T? {
        guard let root = rootURL else { return nil }
        let granted = root.startAccessingSecurityScopedResource()
        defer { if granted { root.stopAccessingSecurityScopedResource() } }
        return try body(root)
    }

    func folderName(for workspace: Workspace) -> String {
        if let existing = folderNames[workspace.id.uuidString] { return existing }
        let name = Self.sanitize(workspace.name).isEmpty ? "Workspace" : Self.sanitize(workspace.name)
        folderNames[workspace.id.uuidString] = name
        UserDefaults.standard.set(folderNames, forKey: Keys.folders)
        return name
    }

    // MARK: - Nama berkas

    /// "Periyadi 2024 - Fatigue Detection for Drivers.pdf"
    static func fileName(for reference: Reference?, fallback: String) -> String {
        guard let reference else {
            let base = (fallback as NSString).deletingPathExtension
            return (sanitize(base).isEmpty ? "dokumen" : sanitize(base)) + ".pdf"
        }
        let who = [reference.authors.first?.family ?? "", reference.year.map(String.init) ?? ""]
            .filter { !$0.isEmpty }.joined(separator: " ")
        let title = String(reference.title.prefix(90))
        let base = [who, title].filter { !$0.isEmpty }.joined(separator: " - ")
        return (sanitize(base).isEmpty ? "dokumen" : sanitize(base)) + ".pdf"
    }

    static func sanitize(_ text: String) -> String {
        let forbidden = CharacterSet(charactersIn: "/\\:?%*|\"<>\n\r\t")
        let cleaned = text.components(separatedBy: forbidden).joined(separator: "-")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: " .-"))
        return String(cleaned.prefix(150))
    }

    // MARK: - Simpan, buka, tampilkan

    /// Pindahkan PDF (dari folder sementara) ke folder workspace. Mengembalikan jalur relatif.
    func store(temporaryFile: URL, name: String, workspace: Workspace, source: URL?) throws -> String {
        let folderName = folderName(for: workspace)
        let result: String? = try withAccess { root in
            let folder = root.appendingPathComponent(folderName, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

            let base = (name as NSString).deletingPathExtension
            var destination = folder.appendingPathComponent(name)
            var counter = 2
            while FileManager.default.fileExists(atPath: destination.path) {
                destination = folder.appendingPathComponent("\(base) (\(counter)).pdf")
                counter += 1
            }
            try FileManager.default.moveItem(at: temporaryFile, to: destination)
            DownloadManager.applyQuarantine(to: destination, source: source)
            return "\(folderName)/\(destination.lastPathComponent)"
        }
        guard let result else { throw PDFSaveError.failed(tr("folder pustaka belum dipilih", "no library folder chosen")) }
        return result
    }

    /// Isi PDF di pustaka (untuk Anotasi PDF, 1.6).
    func readFile(_ relativePath: String) -> Data? {
        withAccess { try? Data(contentsOf: $0.appendingPathComponent(relativePath)) } ?? nil
    }

    /// Tulis ulang PDF di pustaka (mis. setelah dianotasi).
    func writeFile(_ data: Data, to relativePath: String) -> Bool {
        (withAccess { root -> Bool in
            (try? data.write(to: root.appendingPathComponent(relativePath), options: .atomic)) != nil
        } ?? false) ?? false
    }

    func fileExists(_ relativePath: String) -> Bool {
        withAccess { FileManager.default.fileExists(atPath: $0.appendingPathComponent(relativePath).path) } ?? false
    }

    func open(_ relativePath: String) {
        _ = withAccess { root in
            _ = NSWorkspace.shared.open(root.appendingPathComponent(relativePath))
        }
    }

    func reveal(_ relativePath: String) {
        _ = withAccess { root in
            NSWorkspace.shared.activateFileViewerSelecting([root.appendingPathComponent(relativePath)])
        }
    }

    func openFolder(for workspace: Workspace) {
        let name = folderName(for: workspace)
        _ = withAccess { root in
            let folder = root.appendingPathComponent(name, isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            _ = NSWorkspace.shared.open(folder)
        }
    }

    // MARK: - Unduh lewat tab (login tetap berlaku)

    func download(_ url: URL, using webView: WKWebView) async -> Result<URL, PDFSaveError> {
        await withCheckedContinuation { continuation in
            webView.startDownload(using: URLRequest(url: url)) { [weak self] download in
                guard let self else {
                    continuation.resume(returning: .failure(.failed("PY-Surf")))
                    return
                }
                self.pending[ObjectIdentifier(download)] = PendingDownload(temporaryURL: nil, continuation: continuation)
                download.delegate = self
            }
        }
    }

    private func complete(_ download: WKDownload, with result: Result<URL, PDFSaveError>) {
        guard let entry = pending.removeValue(forKey: ObjectIdentifier(download)) else { return }
        entry.continuation.resume(returning: result)
    }

    // MARK: - DOI dari isi PDF

    /// Cari DOI di dua halaman pertama PDF (biasanya tertulis di kepala/kaki halaman).
    nonisolated static func doiFromPDF(at url: URL) -> String {
        guard let document = PDFDocument(url: url) else { return "" }
        var text = ""
        for index in 0..<min(document.pageCount, 2) {
            text += (document.page(at: index)?.string ?? "") + "\n"
        }
        return ArticleDetector.normalizeDOI(text)
    }

    nonisolated static func isPDF(_ url: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? handle.close() }
        let header = (try? handle.read(upToCount: 1024)) ?? Data()
        return header.range(of: Data("%PDF".utf8)) != nil
    }
}

// MARK: - WKDownloadDelegate

extension PDFLibrary: WKDownloadDelegate {
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String) async -> URL? {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("PYSurfPDF", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = suggestedFilename.replacingOccurrences(of: "/", with: "-")
        let destination = folder.appendingPathComponent(name.isEmpty ? "dokumen.pdf" : name)
        pending[ObjectIdentifier(download)]?.temporaryURL = destination
        return destination
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let temporary = pending[ObjectIdentifier(download)]?.temporaryURL else {
            complete(download, with: .failure(.failed("?")))
            return
        }
        complete(download, with: Self.isPDF(temporary) ? .success(temporary) : .failure(.notPDF))
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        complete(download, with: .failure(.failed(error.localizedDescription)))
    }
}

// MARK: - Alur "Simpan PDF ke Proyek"

@MainActor
enum ResearchActions {
    struct SaveResult {
        var reference: Reference?
        var message: String
        var succeeded: Bool
    }

    /// Unduh PDF, cari datanya (DOI), simpan ke folder workspace, dan hubungkan ke referensi.
    static func savePDF(from pdfURL: URL, tab: BrowserTab, knownReference: Reference?) async -> SaveResult {
        let services = AppServices.shared
        guard let manager = tab.manager, !manager.isPrivate, let workspaceID = manager.workspaceID,
              let workspace = services.workspaces.workspaces.first(where: { $0.id == workspaceID }) else {
            return SaveResult(reference: knownReference,
                              message: tr("Simpan PDF tidak tersedia di jendela private.", "Saving PDFs isn't available in private windows."),
                              succeeded: false)
        }

        let library = services.pdfLibrary
        if library.rootURL == nil, !library.chooseRoot() {
            return SaveResult(reference: knownReference,
                              message: tr("Folder pustaka PDF belum dipilih.", "No PDF library folder was chosen."),
                              succeeded: false)
        }

        let downloaded = await library.download(pdfURL, using: tab.webView)
        let temporary: URL
        switch downloaded {
        case .success(let url): temporary = url
        case .failure(let error): return SaveResult(reference: knownReference, message: error.message, succeeded: false)
        }

        var reference = knownReference
        if reference == nil {
            var doi = ArticleDetector.normalizeDOI(pdfURL.absoluteString)
            if doi.isEmpty { doi = PDFLibrary.doiFromPDF(at: temporary) }
            if !doi.isEmpty {
                reference = await ArticleDetector.fetchReference(doi: doi, fallbackURL: pdfURL.absoluteString)
            }
        }

        let name = PDFLibrary.fileName(for: reference, fallback: temporary.lastPathComponent)
        do {
            let relative = try library.store(temporaryFile: temporary, name: name, workspace: workspace, source: pdfURL)
            try? FileManager.default.removeItem(at: temporary.deletingLastPathComponent())
            if var ref = reference {
                ref.pdfFile = relative
                services.references.add(ref, to: workspaceID)
                reference = ref
            }
            let file = (relative as NSString).lastPathComponent
            let note = reference == nil
                ? tr(" (DOI tidak ditemukan; PDF disimpan tanpa referensi)", " (no DOI found; saved without a reference)")
                : ""
            return SaveResult(reference: reference,
                              message: tr("PDF disimpan ke “\(workspace.name)”: \(file)", "PDF saved to “\(workspace.name)”: \(file)") + note,
                              succeeded: true)
        } catch {
            let reason = (error as? PDFSaveError)?.message ?? error.localizedDescription
            return SaveResult(reference: reference, message: reason, succeeded: false)
        }
    }
}
