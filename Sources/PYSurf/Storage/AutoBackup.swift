//
//  AutoBackup.swift
//  PY-Surf
//
//  Cadangan otomatis (1.6): sehari sekali PY-Surf menyimpan file cadangan lengkap
//  (workspace, tab, referensi, catatan, bookmark, riwayat) ke folder pilihan Anda,
//  misalnya iCloud Drive atau Google Drive. 7 cadangan terbaru disimpan. Di Mac lain,
//  pulihkan lewat Pengaturan → Data → Pulihkan. Kata sandi tidak ikut (tetap di Keychain).
//

import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class AutoBackup {
    private(set) var folderName: String?
    private(set) var lastBackup: Date?
    private(set) var lastError: String?

    @ObservationIgnored private var folderURL: URL?
    @ObservationIgnored private var timer: Timer?

    private enum Keys {
        static let folder = "autoBackupFolder"
        static let last = "autoBackupLast"
    }
    static let keep = 7

    init() {
        lastBackup = UserDefaults.standard.object(forKey: Keys.last) as? Date
        Task { @MainActor [weak self] in
            self?.restoreFolder()
        }
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = tr("Pilih Folder Cadangan Otomatis", "Choose Auto-Backup Folder")
        panel.message = tr("Pilih folder di iCloud Drive (atau Google Drive/OneDrive) agar cadangan ikut tersedia di Mac lain.",
                           "Choose a folder in iCloud Drive (or Google Drive/OneDrive) so backups are available on your other Macs too.")
        panel.prompt = tr("Pilih", "Choose")
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url,
              let data = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) else { return }
        UserDefaults.standard.set(data, forKey: Keys.folder)
        restoreFolder()
        backupNow()
    }

    func turnOff() {
        timer?.invalidate()
        timer = nil
        folderURL = nil
        folderName = nil
        UserDefaults.standard.removeObject(forKey: Keys.folder)
    }

    private func restoreFolder() {
        guard let data = UserDefaults.standard.data(forKey: Keys.folder) else { return }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &stale) else { return }
        if stale, let fresh = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(fresh, forKey: Keys.folder)
        }
        folderURL = url
        folderName = url.lastPathComponent
        backupIfDue()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { _ in
            MainActor.assumeIsolated { AppServices.shared.autoBackup.backupIfDue() }
        }
    }

    func backupIfDue() {
        guard folderURL != nil else { return }
        if let last = lastBackup, Date().timeIntervalSince(last) < 23 * 3600 { return }
        backupNow()
    }

    func backupNow() {
        guard let folder = folderURL else { return }
        guard let data = DataTransfer.makeBackupData() else {
            lastError = tr("Cadangan gagal dibuat.", "The backup couldn't be created.")
            return
        }
        let granted = folder.startAccessingSecurityScopedResource()
        defer { if granted { folder.stopAccessingSecurityScopedResource() } }
        let date = Date().formatted(.iso8601.year().month().day())
        let file = folder.appendingPathComponent("PY-Surf Cadangan \(date).\(DataTransfer.backupExtension)")
        do {
            try data.write(to: file, options: .atomic)
            lastBackup = Date()
            lastError = nil
            UserDefaults.standard.set(lastBackup, forKey: Keys.last)
            prune(folder)
        } catch {
            lastError = error.localizedDescription
        }
    }

    /// Simpan hanya 7 cadangan otomatis terbaru.
    private func prune(_ folder: URL) {
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [])
            .filter { $0.hasPrefix("PY-Surf Cadangan ") && $0.hasSuffix(".\(DataTransfer.backupExtension)") }
            .sorted(by: >)
        for name in names.dropFirst(Self.keep) {
            try? FileManager.default.trashItem(at: folder.appendingPathComponent(name), resultingItemURL: nil)
        }
    }
}
