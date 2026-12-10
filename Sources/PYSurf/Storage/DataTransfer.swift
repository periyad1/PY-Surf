//
//  DataTransfer.swift
//  PY-Surf
//
//  Impor bookmark (HTML) dan referensi (BibTeX/RIS), serta cadangkan/pulihkan
//  semua data PY-Surf dalam satu file .pysurf-backup.
//
//  Pemulihan diterapkan saat PY-Surf dibuka berikutnya, sebelum data apa pun dimuat,
//  agar tidak tertimpa oleh penyimpanan otomatis saat aplikasi ditutup.
//

import AppKit
import Foundation
import UniformTypeIdentifiers

@MainActor
enum DataTransfer {
    static let backupExtension = "pysurf-backup"
    private static let pendingName = "pending-restore.json"

    /// Pengaturan yang ikut dicadangkan (nilai sederhana saja).
    private static let defaultsKeys = [
        "language", "citationStyle", SearchEngine.defaultsKey, "libraryProxy", "scholarlyChecks",
        "suspendInactiveTabsMinutes", "siteZoom",
    ]

    // MARK: - Impor bookmark

    static func importBookmarks(into store: BookmarkStore) -> String? {
        let panel = NSOpenPanel()
        panel.title = tr("Impor Bookmark", "Import Bookmarks")
        panel.message = tr("Pilih file bookmark HTML hasil ekspor Safari, Chrome, Edge, atau Firefox.",
                           "Choose a bookmarks HTML file exported from Safari, Chrome, Edge, or Firefox.")
        panel.allowedContentTypes = [.html]
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        guard let html = readText(url) else { return tr("File tidak bisa dibaca.", "The file couldn't be read.") }
        let entries = ReferenceImporter.parseBookmarksHTML(html)
        guard !entries.isEmpty else {
            return tr("Tidak ada bookmark di file ini.", "No bookmarks found in this file.")
        }
        let added = store.importItems(entries)
        let folders = Set(entries.compactMap { $0.folder }).count
        return tr("\(added) bookmark ditambahkan dalam \(folders) kategori (\(entries.count - added) sudah ada). Atur di Bookmark → Kelola Bookmark (⌥⌘B).",
                  "\(added) bookmarks added in \(folders) categories (\(entries.count - added) already existed). Organize them in Bookmarks → Manage Bookmarks (⌥⌘B).")
    }

    // MARK: - Impor referensi

    static func importReferences(into store: ReferenceStore, workspace: Workspace) -> String? {
        let panel = NSOpenPanel()
        panel.title = tr("Impor Referensi", "Import References")
        panel.message = tr("Pilih file BibTeX (.bib) atau RIS (.ris) dari Zotero, Mendeley, EndNote, Scopus, atau Google Scholar.",
                           "Choose a BibTeX (.bib) or RIS (.ris) file from Zotero, Mendeley, EndNote, Scopus, or Google Scholar.")
        panel.allowedContentTypes = ["bib", "ris", "txt", "bibtex"].compactMap { UTType(filenameExtension: $0) } + [.plainText]
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK, !panel.urls.isEmpty else { return nil }

        var found = 0
        var added = 0
        for url in panel.urls {
            guard let text = readText(url) else { continue }
            for ref in ReferenceImporter.parse(text) {
                found += 1
                if !store.contains(ref, in: workspace.id) { added += 1 }
                store.add(ref, to: workspace.id)
            }
        }
        guard found > 0 else {
            return tr("Tidak ada referensi yang terbaca. Pastikan formatnya BibTeX atau RIS.",
                      "No references could be read. Make sure the file is BibTeX or RIS.")
        }
        return tr("\(added) referensi baru masuk ke “\(workspace.name)” (\(found - added) diperbarui).",
                  "\(added) new references added to “\(workspace.name)” (\(found - added) updated).")
    }

    private static func readText(_ url: URL) -> String? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
    }

    // MARK: - Cadangkan

    static func backup() -> String? {
        guard let data = makeBackupData() else {
            return tr("Cadangan gagal dibuat.", "The backup couldn't be created.")
        }

        let panel = NSSavePanel()
        panel.title = tr("Cadangkan Data PY-Surf", "Back Up PY-Surf Data")
        let date = Date().formatted(.iso8601.year().month().day())
        panel.nameFieldStringValue = "PY-Surf \(date).\(backupExtension)"
        panel.allowedContentTypes = [UTType(filenameExtension: backupExtension) ?? .json]
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        do {
            try data.write(to: url, options: .atomic)
            return tr("Cadangan tersimpan: \(url.lastPathComponent)", "Backup saved: \(url.lastPathComponent)")
        } catch {
            return tr("Cadangan gagal disimpan: \(error.localizedDescription)", "The backup couldn't be saved: \(error.localizedDescription)")
        }
    }

    /// Isi file cadangan (dipakai juga oleh Cadangan Otomatis, 1.6).
    static func makeBackupData() -> Data? {
        // Pastikan data terbaru sudah tertulis.
        let services = AppServices.shared
        services.workspaces.saveAll()
        HistoryStore.shared.saveNow()
        services.notes.saveNow()

        var files: [String: String] = [:]
        let folder = StorageLocation.folder
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        for name in names where name.hasSuffix(".json") && name != pendingName {
            if let data = try? Data(contentsOf: folder.appendingPathComponent(name)) {
                files[name] = data.base64EncodedString()
            }
        }
        var defaults: [String: Any] = [:]
        for key in defaultsKeys {
            if let value = UserDefaults.standard.object(forKey: key),
               JSONSerialization.isValidJSONObject([key: value]) {
                defaults[key] = value
            }
        }
        let payload: [String: Any] = [
            "format": "pysurf-backup",
            "version": 1,
            "created": ISO8601DateFormatter().string(from: Date()),
            "app": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
            "files": files,
            "defaults": defaults,
        ]
        return try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted])
    }

    // MARK: - Pulihkan

    static func restore() -> String? {
        let panel = NSOpenPanel()
        panel.title = tr("Pulihkan Data PY-Surf", "Restore PY-Surf Data")
        panel.allowedContentTypes = [UTType(filenameExtension: backupExtension) ?? .json, .json]
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        guard let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["format"] as? String == "pysurf-backup",
              json["files"] is [String: String] else {
            return tr("Ini bukan file cadangan PY-Surf.", "This isn't a PY-Surf backup file.")
        }

        let alert = NSAlert()
        alert.messageText = tr("Pulihkan dari cadangan ini?", "Restore from this backup?")
        alert.informativeText = tr(
            "Workspace, tab, referensi, catatan, bookmark, dan riwayat saat ini akan diganti dengan isi cadangan (\(json["created"] as? String ?? "")). PY-Surf akan ditutup; buka lagi untuk memakai data yang dipulihkan.",
            "Current workspaces, tabs, references, notes, bookmarks, and history will be replaced with the backup (\(json["created"] as? String ?? "")). PY-Surf will quit; open it again to use the restored data.")
        alert.alertStyle = .warning
        alert.addButton(withTitle: tr("Pulihkan & Tutup", "Restore & Quit"))
        alert.addButton(withTitle: tr("Batal", "Cancel"))
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }

        do {
            try data.write(to: StorageLocation.file(pendingName), options: .atomic)
        } catch {
            return tr("Gagal menyiapkan pemulihan: \(error.localizedDescription)", "Couldn't prepare the restore: \(error.localizedDescription)")
        }
        NSApp.terminate(nil)
        return nil
    }

    /// Dipanggil paling awal saat aplikasi dibuka, sebelum data apa pun dimuat.
    static func applyPendingRestore() {
        let pending = StorageLocation.file(pendingName)
        guard let data = try? Data(contentsOf: pending) else { return }
        defer { try? FileManager.default.removeItem(at: pending) }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let files = json["files"] as? [String: String], !files.isEmpty else { return }

        let folder = StorageLocation.folder
        let manager = FileManager.default
        // Hapus data lama (hanya file .json milik PY-Surf).
        for name in (try? manager.contentsOfDirectory(atPath: folder.path)) ?? []
        where name.hasSuffix(".json") && name != pendingName {
            try? manager.removeItem(at: folder.appendingPathComponent(name))
        }
        for (name, base64) in files {
            // Nama file saja; jangan sampai keluar dari folder data.
            guard !name.contains("/"), !name.contains(".."), name.hasSuffix(".json"),
                  let content = Data(base64Encoded: base64) else { continue }
            try? content.write(to: folder.appendingPathComponent(name), options: .atomic)
        }
        if let defaults = json["defaults"] as? [String: Any] {
            for key in defaultsKeys {
                if let value = defaults[key] { UserDefaults.standard.set(value, forKey: key) }
            }
        }
    }
}
