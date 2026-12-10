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

    private func sendToAI(_ prompt: AIPrompt) {
        guard !manager.isPrivate else { NSSound.beep(); return }
        manager.services.aiPanel.send(prompt, from: manager)
    }

    var body: some Commands {
        // MARK: Menu aplikasi
        CommandGroup(replacing: .appInfo) {
            Button(tr("Tentang PY-Surf", "About PY-Surf")) { openWindow(id: WindowID.about) }
        }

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

            Picker(tr("Tidurkan Tab Tidak Aktif", "Put Inactive Tabs to Sleep"), selection: Binding(
                get: { services.settings.suspendAfterMinutes },
                set: { services.settings.suspendAfterMinutes = $0 }
            )) {
                ForEach(BrowserSettings.suspendChoices, id: \.self) { minutes in
                    Text(BrowserSettings.suspendTitle(minutes)).tag(minutes)
                }
            }

            Toggle(tr("Periksa Versi Gratis & Retraksi Artikel", "Check Articles for Free Versions & Retractions"), isOn: Binding(
                get: { services.settings.scholarlyChecks },
                set: { services.settings.scholarlyChecks = $0 }
            ))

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

        // MARK: Menu Bantuan
        CommandGroup(replacing: .help) {
            Button(tr("Panduan PY-Surf", "PY-Surf Guide")) {
                openWindow(id: WindowID.main)
                services.mainManager.openOrSelect(WelcomeGuide.guideURL)
            }
            .keyboardShortcut("?", modifiers: .command)

            Button(tr("Kirim Masukan atau Laporkan Masalah…", "Send Feedback or Report a Problem…")) {
                if let url = FeedbackLink.url() {
                    openWindow(id: WindowID.main)
                    services.mainManager.newTab(url: url)
                }
            }

            Button(tr("Tampilkan Sambutan", "Show Welcome")) {
                WelcomeGuide.shared.show()
                openWindow(id: WindowID.welcome)
            }

            Divider()

            Button(tr("Laporkan Masalah / Usulan…", "Report a Problem / Suggestion…")) {
                openWindow(id: WindowID.main)
                services.mainManager.openOrSelect(WelcomeGuide.issuesURL)
            }

            Button(tr("Dukung Pengembangan PY-Surf…", "Support PY-Surf Development…")) {
                openWindow(id: WindowID.about)
            }

            Button(tr("PY-Surf di GitHub", "PY-Surf on GitHub")) {
                openWindow(id: WindowID.main)
                services.mainManager.openOrSelect(WelcomeGuide.projectURL)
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

            Button(manager.selectedTab?.isPinned == true ? tr("Lepas Sematan Tab", "Unpin Tab") : tr("Sematkan Tab", "Pin Tab")) {
                manager.togglePinSelectedTab()
            }
            .disabled(manager.isPrivate || manager.selectedTab == nil)

            Button(tr("Tutup Tab", "Close Tab")) { manager.closeSelectedTab() }
                .keyboardShortcut("w", modifiers: .command)

            Button(tr("Buka Kembali Tab yang Ditutup", "Reopen Closed Tab")) { manager.reopenClosedTab() }
                .keyboardShortcut("t", modifiers: [.command, .shift])
        }

        CommandGroup(replacing: .printItem) {
            Button(tr("Simpan Halaman sebagai PDF…", "Save Page as PDF…")) { manager.saveSelectedPage(as: .pdf) }
                .keyboardShortcut("s", modifiers: [.command, .shift])
            Button(tr("Simpan Halaman sebagai Arsip Web…", "Save Page as Web Archive…")) { manager.saveSelectedPage(as: .webArchive) }

            Divider()

            Button(tr("Cetak…", "Print…")) { manager.printPage() }
                .keyboardShortcut("p", modifiers: .command)
        }

        // MARK: Menu View — zoom
        CommandGroup(after: .toolbar) {
            Button(manager.readerArticle != nil ? tr("Tutup Mode Baca", "Close Reader") : tr("Mode Baca", "Show Reader")) {
                manager.toggleReader()
            }
            .keyboardShortcut("r", modifiers: [.command, .option])
            .disabled(manager.selectedTab?.displayURL == nil)

            Divider()

            // Tanpa .disabled: status menu tidak selalu ikut diperbarui (lihat 1.1.0).
            Button(tr("Panel AI", "AI Panel")) {
                guard !manager.isPrivate else { NSSound.beep(); return }
                manager.services.aiPanel.isVisible.toggle()
            }
            .keyboardShortcut("i", modifiers: [.command, .option])

            Menu(tr("Kirim ke AI", "Send to AI")) {
                ForEach(AIPrompt.allCases) { prompt in
                    if prompt == .summarize {
                        Button(prompt.title) { sendToAI(prompt) }
                            .keyboardShortcut("i", modifiers: [.command, .option, .shift])
                    } else {
                        Button(prompt.title) { sendToAI(prompt) }
                    }
                }
            }

            Divider()

            Button(tr("Ukuran Asli", "Actual Size")) { manager.resetZoom() }
                .keyboardShortcut("0", modifiers: .command)

            Button(tr("Perbesar", "Zoom In")) { manager.zoomIn() }
                .keyboardShortcut("+", modifiers: .command)

            Button(tr("Perkecil", "Zoom Out")) { manager.zoomOut() }
                .keyboardShortcut("-", modifiers: .command)

            Divider()

            Menu(tr("Tema", "Theme")) {
                Picker(tr("Mode Tampilan", "Appearance"), selection: Binding(
                    get: { services.theme.appearance },
                    set: { services.theme.appearance = $0 }
                )) {
                    ForEach(ThemeSettings.Appearance.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }

                Picker(tr("Latar", "Background"), selection: Binding(
                    get: { services.theme.background },
                    set: { value in
                        if value == .image, services.theme.image == nil {
                            services.theme.chooseImage()
                        } else {
                            services.theme.background = value
                        }
                    }
                )) {
                    ForEach(ThemeSettings.Background.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }

                Divider()

                Button(tr("Pilih Gambar Tema…", "Choose Theme Image…")) { services.theme.chooseImage() }
                Button(tr("Hapus Gambar Tema", "Remove Theme Image")) { services.theme.removeImage() }
                    .disabled(services.theme.image == nil)
            }

            Divider()

            let counts = services.memoryGuard.tabCounts
            Text(tr("Tab: \(counts.awake) aktif · \(counts.asleep) tidur", "Tabs: \(counts.awake) awake · \(counts.asleep) asleep"))

            Button(tr("Tidurkan Semua Tab Latar", "Put All Background Tabs to Sleep")) {
                services.memoryGuard.sleepAllBackgroundTabs()
            }
            .keyboardShortcut("s", modifiers: [.command, .option])

            Divider()
        }

        // MARK: Menu Edit — cari di halaman
        CommandGroup(after: .pasteboard) {
            Divider()

            Button(tr("Salin Alamat Halaman", "Copy Page Address")) { manager.requestCopyAddress() }
                .keyboardShortcut("c", modifiers: [.command, .control])
                .disabled(manager.selectedTab?.displayURL == nil)

            Button(tr("Tempel dan Buka", "Paste and Go")) { manager.requestPasteAndGo() }
                .keyboardShortcut("v", modifiers: [.command, .control])

            Divider()

            Button(tr("Cari di Halaman…", "Find on Page…")) { manager.showFindBar() }
                .keyboardShortcut("f", modifiers: .command)

            Button(tr("Cari Berikutnya", "Find Next")) { manager.find(backwards: false) }
                .keyboardShortcut("g", modifiers: .command)

            Button(tr("Cari Sebelumnya", "Find Previous")) { manager.find(backwards: true) }
                .keyboardShortcut("g", modifiers: [.command, .shift])

            Divider()

            // Tanpa .disabled: status menu tidak selalu ikut diperbarui; tanpa akun → bunyi "tuk".
            Button(tr("Isi Kata Sandi", "Fill In Password")) { manager.fillLoginFromMenu() }
                .keyboardShortcut("a", modifiers: [.command, .option])

            Button(tr("Kata Sandi…", "Passwords…")) { SettingsWindow.open(.passwords) }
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

            Menu(tr("Pilih Tab", "Select Tab")) {
                ForEach(1...9, id: \.self) { n in
                    Button(n == 9 ? tr("Tab Terakhir", "Last Tab") : tr("Tab \(n)", "Tab \(n)")) {
                        manager.selectTab(number: n)
                    }
                    .keyboardShortcut(KeyEquivalent(Character(String(n))), modifiers: .command)
                }
            }

            Button(tr("Cari Tab…", "Search Tabs…")) {
                openWindow(id: WindowID.main)
                services.mainManager.isWorkspaceSearchVisible = true
            }
            .keyboardShortcut("a", modifiers: [.command, .shift])

            Divider()

            // Tanpa .disabled: status menu tidak selalu ikut diperbarui (lihat 1.1.0).
            Button(tr("Split View", "Split View")) {
                guard manager.tabs.count > 0 else { NSSound.beep(); return }
                manager.toggleSplitView()
            }
            .keyboardShortcut("d", modifiers: [.command, .shift])

            Button(tr("Tukar Kiri–Kanan", "Swap Left and Right")) { manager.swapSplit() }

            Divider()

            Button(tr("Ambil Tab dari Chrome", "Get Tabs from Chrome")) {
                guard !manager.isPrivate else { NSSound.beep(); return }
                services.chromeSync.importOpenTabs(into: manager)
            }
        }

        // MARK: Menu Workspace
        CommandMenu(tr("Workspace", "Workspace")) {
            let workspaces = services.workspaces!
            ForEach(Array(workspaces.workspaces.enumerated()), id: \.element.id) { index, workspace in
                Button(workspace.id == workspaces.activeID ? "✓ \(workspace.name)" : workspace.name) {
                    openWindow(id: WindowID.main)
                    workspaces.activate(workspace.id)
                }
                .keyboardShortcut(index < 9 ? KeyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .control) : nil)
            }

            Divider()

            Button(tr("Workspace Baru…", "New Workspace…")) {
                openWindow(id: WindowID.main)
                workspaces.beginCreate()
            }
            .keyboardShortcut("n", modifiers: [.command, .control])

            Button(tr("Ubah Workspace Ini…", "Edit This Workspace…")) {
                openWindow(id: WindowID.main)
                workspaces.beginEditActive()
            }

            if !manager.isPrivate, let tab = manager.selectedTab {
                Divider()
                MoveTabToWorkspaceMenu(workspaces: workspaces, tab: tab, source: manager)
            }
        }

        // MARK: Menu Riset
        CommandMenu(tr("Riset", "Research")) {
            Button(tr("Cari di Workspace…", "Search Workspace…")) {
                openWindow(id: WindowID.main)
                services.mainManager.isWorkspaceSearchVisible = true
            }
            .keyboardShortcut("f", modifiers: [.command, .shift])

            Divider()

            Button(tr("Buat Sitasi Halaman Ini…", "Cite This Page…")) { manager.requestCitation() }
                .keyboardShortcut("c", modifiers: [.command, .shift])

            Button(tr("Simpan PDF ke Proyek…", "Save PDF to Project…")) { manager.requestCitation() }
                .disabled(manager.isPrivate)

            Button(tr("Jejak Sitasi…", "Citation Trail…")) { manager.showCitationTrail() }
                .keyboardShortcut("j", modifiers: [.command, .shift])

            Button(tr("Anotasi PDF…", "Annotate PDF…")) {
                guard let tab = manager.selectedTab, tab.isPDF else { NSSound.beep(); return }
                PDFAnnotator.open(tab: tab)
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])

            Button(tr("Peringatan Paper Baru…", "New Paper Alerts…")) {
                openWindow(id: WindowID.main)
                services.mainManager.isPaperAlertsVisible = true
            }
            .keyboardShortcut("k", modifiers: [.command, .shift])

            Divider()

            Button(tr("Buka Lewat Perpustakaan Kampus", "Open via University Library")) { manager.openSelectedViaLibrary() }
                .keyboardShortcut("p", modifiers: [.command, .option])
                .disabled(manager.selectedTab?.displayURL == nil)

            Button(tr("Salin Teks Terpilih dengan Sitasi", "Copy Selection with Citation")) {
                if let tab = manager.selectedTab {
                    Task { await tab.copySelectionWithCitation(includeReference: false) }
                }
            }
            .keyboardShortcut("c", modifiers: [.command, .shift, .option])

            Button(tr("Highlight Teks Terpilih", "Highlight Selected Text")) { manager.highlightSelection() }
                .keyboardShortcut("h", modifiers: [.command, .shift])
                .disabled(manager.isPrivate)

            Button(manager.isNotesPanelVisible ? tr("Sembunyikan Catatan Halaman", "Hide Page Notes") : tr("Tampilkan Catatan Halaman", "Show Page Notes")) {
                manager.isNotesPanelVisible.toggle()
            }
            .keyboardShortcut("n", modifiers: [.command, .option])

            Button(tr("Ekspor Catatan Workspace (Markdown)…", "Export Workspace Notes (Markdown)…")) {
                let workspace = services.workspaces.active
                services.notes.exportMarkdown(for: workspace, references: services.references.references(for: workspace.id))
            }

            Button(tr("Referensi Workspace…", "Workspace References…")) { openWindow(id: WindowID.references) }
                .keyboardShortcut("r", modifiers: [.command, .shift])

            Divider()

            let library = services.pdfLibrary
            Text(library.rootURL == nil
                 ? tr("Folder pustaka PDF: belum dipilih", "PDF library folder: not chosen")
                 : tr("Folder pustaka PDF: ", "PDF library folder: ") + library.rootPath)

            Button(library.rootURL == nil ? tr("Pilih Folder Pustaka PDF…", "Choose PDF Library Folder…") : tr("Ganti Folder Pustaka PDF…", "Change PDF Library Folder…")) {
                library.chooseRoot()
            }

            Button(tr("Buka Folder PDF Workspace Ini", "Open This Workspace's PDF Folder")) {
                if library.rootURL != nil || library.chooseRoot() {
                    library.openFolder(for: services.workspaces.active)
                }
            }

            Divider()

            Picker(tr("Gaya Sitasi", "Citation Style"), selection: Binding(
                get: { services.references.preferredStyle },
                set: { services.references.preferredStyle = $0 }
            )) {
                ForEach(CitationStyle.allCases) { style in
                    Text(style.title).tag(style)
                }
            }
        }

        // MARK: Menu Riwayat
        CommandMenu(tr("Riwayat", "History")) {
            Button(tr("Tampilkan Semua Riwayat", "Show All History")) { openWindow(id: WindowID.history) }
                .keyboardShortcut("y", modifiers: .command)

            Button(tr("Riwayat Unduhan…", "Download History…")) { openWindow(id: WindowID.downloads) }
                .keyboardShortcut("l", modifiers: [.command, .option])

            Divider()

            let recent = Array(HistoryStore.shared.entries.prefix(12))
            if recent.isEmpty {
                Text(tr("Belum ada riwayat", "No history yet"))
            } else {
                ForEach(recent) { entry in
                    Button(entry.title.isEmpty ? SuggestionEngine.displayAddress(entry.url) : entry.title) {
                        manager.newTab(url: entry.url)
                    }
                }
            }
        }

        // MARK: Menu Bookmark
        CommandMenu(tr("Bookmark", "Bookmarks")) {
            Button(tr("Tambah / Hapus Bookmark", "Add / Remove Bookmark")) { manager.toggleBookmark() }
                .keyboardShortcut("d", modifiers: .command)

            Button(tr("Kelola Bookmark & Kategori…", "Manage Bookmarks & Categories…")) { openWindow(id: WindowID.bookmarks) }
                .keyboardShortcut("b", modifiers: [.command, .option])

            Divider()

            let bookmarks = services.bookmarks
            if bookmarks.items.isEmpty {
                Text(tr("Belum ada bookmark", "No bookmarks yet"))
            } else {
                // Satu submenu per kategori, lalu bookmark tanpa kategori.
                ForEach(bookmarks.folders, id: \.self) { folder in
                    let inFolder = bookmarks.items(in: folder)
                    if !inFolder.isEmpty {
                        Menu(folder) {
                            ForEach(inFolder) { bookmark in
                                Button(bookmark.displayTitle) { manager.newTab(url: bookmark.url) }
                            }
                            Divider()
                            Button(tr("Buka Semua di Tab Baru", "Open All in New Tabs")) {
                                inFolder.forEach { manager.newTab(url: $0.url) }
                            }
                        }
                    }
                }
                if bookmarks.hasUncategorized, !bookmarks.folders.isEmpty {
                    Divider()
                }
                ForEach(bookmarks.items(in: nil)) { bookmark in
                    Button(bookmark.displayTitle) { manager.newTab(url: bookmark.url) }
                }
            }
        }
    }
}
