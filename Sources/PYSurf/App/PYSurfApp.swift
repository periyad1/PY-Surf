//
//  PYSurfApp.swift
//  PY-Surf — Browser web native untuk macOS
//
//  Titik masuk aplikasi: jendela utama (sesi dipulihkan), jendela private,
//  dan jendela Riwayat Unduhan.
//

import SwiftUI

@main
struct PYSurfApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    private let services: AppServices

    init() {
        // Pemulihan cadangan (jika ada) diterapkan sebelum data apa pun dimuat.
        DataTransfer.applyPendingRestore()
        services = AppServices.shared
    }

    var body: some Scene {
        Window("PY-Surf", id: WindowID.main) {
            MainWindowRoot(workspaces: services.workspaces)
        }
        .defaultSize(width: 1280, height: 820)
        .commands {
            BrowserCommands(services: services)
        }

        // Jendela private dibuat baru setiap kali dibuka; datanya hilang saat ditutup.
        Window(tr("Jendela Private", "Private Window"), id: WindowID.privateBrowsing) {
            PrivateWindowRoot()
        }
        .defaultSize(width: 1180, height: 780)

        Window(tr("Riwayat", "History"), id: WindowID.history) {
            HistoryView(history: HistoryStore.shared) { url in
                services.openMainWindow?()
                services.mainManager.newTab(url: url)
            }
        }
        .defaultSize(width: 760, height: 560)

        Window(tr("Referensi", "References"), id: WindowID.references) {
            ReferencesView(store: services.references, workspaces: services.workspaces) { url in
                services.openMainWindow?()
                services.mainManager.newTab(url: url)
            }
        }
        .defaultSize(width: 820, height: 600)

        Window(tr("Riwayat Unduhan", "Download History"), id: WindowID.downloads) {
            DownloadHistoryView(history: services.downloads.history)
        }
        .defaultSize(width: 680, height: 500)

        Window(tr("Bookmark", "Bookmarks"), id: WindowID.bookmarks) {
            BookmarksWindow(store: services.bookmarks) { url in
                services.openMainWindow?()
                services.mainManager.newTab(url: url)
            }
        }
        .defaultSize(width: 820, height: 540)

        // Sambutan sebagai jendela tersendiri (bukan sheet), agar jendela browser tidak pernah terkunci.
        Window(tr("Selamat Datang di PY-Surf", "Welcome to PY-Surf"), id: WindowID.welcome) {
            WelcomeView()
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Window(tr("Tentang PY-Surf", "About PY-Surf"), id: WindowID.about) {
            AboutView()
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Settings {
            SettingsView()
        }
    }
}

enum WindowID {
    static let main = "main"
    static let privateBrowsing = "private"
    static let downloads = "downloads"
    static let history = "history"
    static let references = "references"
    static let bookmarks = "bookmarks"
    static let welcome = "welcome"
    static let about = "about"
}
