//
//  BrowserCommands.swift
//  PY-Surf
//
//  Menu dan shortcut keyboard standar browser di macOS.
//

import SwiftUI

struct BrowserCommands: Commands {
    let manager: TabManager

    var body: some Commands {
        // Menu File: menggantikan "New Window" bawaan dengan perintah tab.
        CommandGroup(replacing: .newItem) {
            Button("Tab Baru") { manager.newTab() }
                .keyboardShortcut("t", modifiers: .command)

            Button("Tutup Tab") { manager.closeSelectedTab() }
                .keyboardShortcut("w", modifiers: .command)

            Button("Buka Kembali Tab yang Ditutup") { manager.reopenClosedTab() }
                .keyboardShortcut("t", modifiers: [.command, .shift])
        }

        CommandMenu("Navigasi") {
            Button("Buka Lokasi…") { manager.focusAddressBar() }
                .keyboardShortcut("l", modifiers: .command)

            Divider()

            Button("Kembali") { manager.goBack() }
                .keyboardShortcut("[", modifiers: .command)

            Button("Maju") { manager.goForward() }
                .keyboardShortcut("]", modifiers: .command)

            Button("Muat Ulang") { manager.reload() }
                .keyboardShortcut("r", modifiers: .command)

            Divider()

            Button("Tab Berikutnya") { manager.selectNextTab() }
                .keyboardShortcut(.tab, modifiers: .control)

            Button("Tab Sebelumnya") { manager.selectPreviousTab() }
                .keyboardShortcut(.tab, modifiers: [.control, .shift])
        }
    }
}
