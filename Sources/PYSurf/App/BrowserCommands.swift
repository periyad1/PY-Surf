//
//  BrowserCommands.swift
//  PY-Surf
//
//  Menu dan shortcut keyboard. Perintah berlaku untuk jendela yang sedang aktif
//  (utama atau private). Semua teks mengikuti pilihan bahasa (ID/EN).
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
            Button(tr("Periksa Pembaruan…", "Check for Updates…")) {
                Task { await Updater.shared.checkFromMenu() }
            }

            Toggle(tr("Periksa Pembaruan Otomatis", "Check for Updates Automatically"), isOn: Binding(
                get: { Updater.shared.autoCheck },
                set: { Updater.shared.autoCheck = $0 }
            ))
        }

        CommandGroup(after: .appSettings) {
            Picker("Bahasa / Language", selection: Binding(
                get: { Language.shared.choice },
                set: { Language.shared.choice = $0 }
            )) {
                ForEach(Language.Choice.allCases) { choice in
                    Text(choice.title).tag(choice)
                }
            }

            Toggle(tr("Blokir Pelacak & Iklan", "Block Trackers & Ads"), isOn: Binding(
                get: { services.contentBlocker.isEnabled },
                set: { services.contentBlocker.isEnabled = $0 }
            ))

            Button(tr("Jadikan Browser Default…", "Set as Default Browser…")) {
                // macOS menampilkan dialog konfirmasi; http & https ikut berubah.
                NSWorkspace.shared.setDefaultApplication(
                    at: Bundle.main.bundleURL,
                    toOpenURLsWithScheme: "http"
                ) { _ in }
            }
        }

        // MARK: Menu File
        CommandGroup(replacing: .newItem) {
            Button(tr("Tab Baru", "New Tab")) { manager.newTab() }
                .keyboardShortcut("t", modifiers: .command)

            Button(tr("Jendela Utama", "Main Window")) { openWindow(id: WindowID.main) }
                .keyboardShortcut("n", modifiers: .command)

            Button(tr("Jendela Private Baru", "New Private Window")) { openWindow(id: WindowID.privateBrowsing) }
                .keyboardShortcut("n", modifiers: [.command, .shift])

            Divider()

            Button(tr("Tutup Tab", "Close Tab")) { manager.closeSelectedTab() }
                .keyboardShortcut("w", modifiers: .command)

            Button(tr("Buka Kembali Tab yang Ditutup", "Reopen Closed Tab")) { manager.reopenClosedTab() }
                .keyboardShortcut("t", modifiers: [.command, .shift])
        }

        // MARK: Menu Edit — cari di halaman
        CommandGroup(after: .pasteboard) {
            Divider()

            Button(tr("Cari di Halaman…", "Find on Page…")) { manager.showFindBar() }
                .keyboardShortcut("f", modifiers: .command)

            Button(tr("Cari Berikutnya", "Find Next")) { manager.find(backwards: false) }
                .keyboardShortcut("g", modifiers: .command)

            Button(tr("Cari Sebelumnya", "Find Previous")) { manager.find(backwards: true) }
                .keyboardShortcut("g", modifiers: [.command, .shift])
        }

        // MARK: Menu Navigasi
        CommandMenu(tr("Navigasi", "Navigate")) {
            Button(tr("Buka Lokasi…", "Open Location…")) { manager.focusAddressBar() }
                .keyboardShortcut("l", modifiers: .command)

            Divider()

            Button(tr("Kembali", "Back")) { manager.goBack() }
                .keyboardShortcut("[", modifiers: .command)

            Button(tr("Maju", "Forward")) { manager.goForward() }
                .keyboardShortcut("]", modifiers: .command)

            Button(tr("Muat Ulang", "Reload")) { manager.reload() }
                .keyboardShortcut("r", modifiers: .command)

            Divider()

            Button(tr("Tab Berikutnya", "Next Tab")) { manager.selectNextTab() }
                .keyboardShortcut(.tab, modifiers: .control)

            Button(tr("Tab Sebelumnya", "Previous Tab")) { manager.selectPreviousTab() }
                .keyboardShortcut(.tab, modifiers: [.control, .shift])
        }

        // MARK: Menu Riwayat
        CommandMenu(tr("Riwayat", "History")) {
            Button(tr("Riwayat Unduhan…", "Download History…")) { openWindow(id: WindowID.downloads) }
                .keyboardShortcut("l", modifiers: [.command, .option])
        }

        // MARK: Menu Bookmark
        CommandMenu(tr("Bookmark", "Bookmarks")) {
            Button(tr("Tambah / Hapus Bookmark", "Add / Remove Bookmark")) { manager.toggleBookmark() }
                .keyboardShortcut("d", modifiers: .command)

            Divider()

            if services.bookmarks.items.isEmpty {
                Text(tr("Belum ada bookmark", "No bookmarks yet"))
            } else {
                ForEach(services.bookmarks.items) { bookmark in
                    Button(bookmark.displayTitle) { manager.newTab(url: bookmark.url) }
                }
            }
        }
    }
}
