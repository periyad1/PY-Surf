//
//  PYSurfApp.swift
//  PY-Surf — Browser web native untuk macOS
//
//  Titik masuk aplikasi. Fase 0: satu jendela utama dengan banyak tab.
//

import SwiftUI

@main
struct PYSurfApp: App {
    @State private var manager = TabManager()

    var body: some Scene {
        Window("PY-Surf", id: "main") {
            BrowserWindowView(manager: manager)
        }
        .defaultSize(width: 1280, height: 820)
        .commands {
            BrowserCommands(manager: manager)
        }
    }
}
