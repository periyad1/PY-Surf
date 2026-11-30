//
//  BrowserCommands.swift
//  PY-Surf
//
//  Menu dan shortcut keyboard. Perintah berlaku untuk jendela yang sedang aktif
//  (utama atau private).
//

import AppKit
import SwiftUI

struct TabManagerKey: FocusedValueKey {
    typealias Value = TabManager
}

extension FocusedValues {
    var tabManager: TabManager? {
        get { self[TabManagerKey.self] }
        set { self[TabManagerKey.self] = newValue }
    }
}

struct BrowserCommands: Commands {
    let services: AppServices

    @FocusedValue(\.tabManager) private var focusedManager
    @Environment(\.openWindow) private var openWindow

    private var manager: TabManager { focusedManager ?? services.mainManager }

    var body: some Commands {
        // MARK: Menu aplikasi
        CommandGroup(after: .appInfo) {
            Button("Periksa Pembaruan…") {
                Task { await Updater.shared.checkFromMenu() }
            }

            Toggle("Periksa Pembaruan Otomatis", isOn: Binding(
                get: { Updater.shared.autoCheck },
                set: { Updater.shared.autoCheck = $0 }
            ))
        }

        CommandGroup(after: .appSettings) {
            Toggle("Blokir Pelacak & Iklan", isOn: Binding(
                get: { services.contentBlocker.isEnabled },
                set: { services.contentBlocker.isEnabled = $0 }
            ))

            Button("Jadikan Browser Default…") {
                // macOS menampilkan dialog konfirmasi; http & https ikut berubah.
                NSWorkspace.shared.setDefaultApplication(
                    at: Bundle.main.bundleURL,
                    toOpenURLsWithScheme: "http"
                ) { _ in }
            }
        }

        // MARK: Menu File
        CommandGroup(replacing: .newItem) {
            Button("Tab Baru") { manager.newTab() }
                .keyboardShortcut("t", modifiers: .command)

            Button("Jendela Utama") { openWindow(id: WindowID.main) }
                .keyboardShortcut("n", modifiers: .command)

            Button("Jendela Private Baru") { openWindow(id: WindowID.privateBrowsing) }
                .keyboardShortcut("n", modifiers: [.command, .shift])

            Divider()

            Button("Tutup Tab") { manager.closeSelectedTab() }
                .keyboardShortcut("w", modifiers: .command)

            Button("Buka Kembali Tab yang Ditutup") { manager.reopenClosedTab() }
                .keyboardShortcut("t", modifiers: [.command, .shift])
        }

        // MARK: Menu Edit — cari di halaman
        CommandGroup(after: .pasteboard) {
            Divider()

            Button("Cari di Halaman…") { manager.showFindBar() }
                .keyboardShortcut("f", modifiers: .command)

            Button("Cari Berikutnya") { manager.find(backwards: false) }
                .keyboardShortcut("g", modifiers: .command)

            Button("Cari Sebelumnya") { manager.find(backwards: true) }
                .keyboardShortcut("g", modifiers: [.command, .shift])
        }

        // MARK: Menu Navigasi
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

        // MARK: Menu Bookmark
        CommandMenu("Bookmark") {
            Button("Tambah / Hapus Bookmark") { manager.toggleBookmark() }
                .keyboardShortcut("d", modifiers: .command)

            Divider()

            if services.bookmarks.items.isEmpty {
                Text("Belum ada bookmark")
            } else {
                ForEach(services.bookmarks.items) { bookmark in
                    Button(bookmark.displayTitle) { manager.newTab(url: bookmark.url) }
                }
            }
        }
    }
}
