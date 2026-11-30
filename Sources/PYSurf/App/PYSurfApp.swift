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
    private let services = AppServices.shared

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
    }
}

enum WindowID {
    static let main = "main"
    static let privateBrowsing = "private"
    static let downloads = "downloads"
    static let history = "history"
    static let references = "references"
}
