//
//  PYSurfApp.swift
//  PY-Surf — Browser web native untuk macOS
//
//  Titik masuk aplikasi: jendela utama (sesi dipulihkan) dan jendela private.
//

import SwiftUI

@main
struct PYSurfApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    private let services = AppServices.shared

    var body: some Scene {
        Window("PY-Surf", id: WindowID.main) {
            BrowserWindowView(manager: services.mainManager)
        }
        .defaultSize(width: 1280, height: 820)
        .commands {
            BrowserCommands(services: services)
        }

        // Jendela private dibuat baru setiap kali dibuka; datanya hilang saat ditutup.
        Window("Jendela Private", id: WindowID.privateBrowsing) {
            PrivateWindowRoot()
        }
        .defaultSize(width: 1180, height: 780)
    }
}

enum WindowID {
    static let main = "main"
    static let privateBrowsing = "private"
}
