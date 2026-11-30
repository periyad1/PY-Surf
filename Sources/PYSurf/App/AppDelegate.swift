//
//  AppDelegate.swift
//  PY-Surf
//
//  Menerima link dari aplikasi lain (saat PY-Surf menjadi browser default)
//  dan menyimpan sesi sebelum aplikasi ditutup.
//

import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Updater.shared.startAutomaticChecks()
        AppServices.shared.memoryGuard.start()
        AppServices.shared.theme.applyAppearance()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        let services = AppServices.shared
        services.openMainWindow?()
        for url in urls {
            services.mainManager.newTab(url: url)
        }
        NSApp.activate()
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppServices.shared.workspaces.saveAll()
        HistoryStore.shared.saveNow()
        AppServices.shared.notes.saveNow()
    }
}
