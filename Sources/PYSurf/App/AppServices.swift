//
//  AppServices.swift
//  PY-Surf
//
//  Layanan yang dipakai bersama oleh semua jendela:
//  unduhan, bookmark, pemblokir pelacak, pengaturan, penjaga RAM,
//  dan workspace (tab manager jendela utama per proyek).
//

import Foundation

@MainActor
final class AppServices {
    static let shared = AppServices()

    let downloads = DownloadManager()
    let bookmarks = BookmarkStore()
    let contentBlocker = ContentBlocker()
    let settings = BrowserSettings()
    let memoryGuard = MemoryGuard()
    let references = ReferenceStore()
    let pdfLibrary = PDFLibrary()
    let notes = NotesStore()
    let theme = ThemeSettings()
    let scholarly = ScholarlyChecker()
    let passwords = PasswordStore()
    let aiPanel = AIPanelModel()
    let chromeSync = ChromeSync()
    let journals = JournalQuality()
    let paperAlerts = PaperAlertStore()
    let autoBackup = AutoBackup()

    /// Workspace per proyek; jendela utama menampilkan workspace aktif.
    private(set) var workspaces: WorkspaceStore!

    /// Tab manager workspace yang sedang aktif di jendela utama.
    var mainManager: TabManager { workspaces.activeManager }

    /// Diisi oleh jendela utama agar AppDelegate bisa memunculkannya kembali.
    var openMainWindow: (() -> Void)?

    /// Diisi oleh jendela utama: membuka jendela Kelola Bookmark.
    var openBookmarksWindow: (() -> Void)?

    private init() {
        workspaces = WorkspaceStore(services: self)
        _ = workspaces.activeManager
    }
}
