//
//  AppServices.swift
//  PY-Surf
//
//  Layanan yang dipakai bersama oleh semua jendela:
//  unduhan, bookmark, pemblokir pelacak, dan tab manager jendela utama.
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

    /// Tab manager jendela utama (sesi disimpan & dipulihkan).
    private(set) var mainManager: TabManager!

    /// Diisi oleh jendela utama agar AppDelegate bisa memunculkannya kembali.
    var openMainWindow: (() -> Void)?

    private init() {
        mainManager = TabManager(mode: .standard, services: self)
    }
}
