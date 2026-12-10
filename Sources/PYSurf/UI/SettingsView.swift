//
//  SettingsView.swift
//  PY-Surf
//
//  Jendela Pengaturan (⌘,): Umum, Riset, Tampilan, Privasi & RAM, Kata Sandi, Data.
//

import AppKit
import Observation
import SwiftUI

/// Membuka jendela Pengaturan dari kode mana pun (didengarkan oleh jendela browser).
@MainActor
@Observable
final class SettingsWindow {
    static let shared = SettingsWindow()
    private(set) var requests = 0
    var selection: SettingsTab = .general

    static func open(_ tab: SettingsTab? = nil) {
        if let tab { shared.selection = tab }
        shared.requests += 1
    }
}

enum SettingsTab: Hashable {
    case general, research, appearance, privacy, passwords, data
}

struct SettingsView: View {
    private let services = AppServices.shared

    var body: some View {
        @Bindable var window = SettingsWindow.shared
        TabView(selection: $window.selection) {
            GeneralSettings(services: services)
                .tabItem { Label(tr("Umum", "General"), systemImage: "gearshape") }
                .tag(SettingsTab.general)
            ResearchSettings(services: services)
                .tabItem { Label(tr("Riset", "Research"), systemImage: "graduationcap") }
                .tag(SettingsTab.research)
            AppearanceSettings(theme: services.theme)
                .tabItem { Label(tr("Tampilan", "Appearance"), systemImage: "paintpalette") }
                .tag(SettingsTab.appearance)
            PrivacySettings(services: services)
                .tabItem { Label(tr("Privasi & RAM", "Privacy & RAM"), systemImage: "hand.raised") }
                .tag(SettingsTab.privacy)
            PasswordSettings(store: services.passwords)
                .tabItem { Label(tr("Kata Sandi", "Passwords"), systemImage: "key") }
                .tag(SettingsTab.passwords)
            DataSettings(services: services)
                .tabItem { Label(tr("Data", "Data"), systemImage: "externaldrive") }
                .tag(SettingsTab.data)
        }
        .frame(width: 560)
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Umum

private struct GeneralSettings: View {
    let services: AppServices
    @Bindable private var language = Language.shared

    init(services: AppServices) {
        self.services = services
    }

    var body: some View {
        @Bindable var settings = services.settings
        Form {
            Picker("Bahasa / Language", selection: $language.choice) {
                ForEach(Language.Choice.allCases) { choice in
                    Text(choice.title).tag(choice)
                }
            }

            Picker(tr("Mesin pencari", "Search engine"), selection: $settings.searchEngine) {
                ForEach(SearchEngine.allCases) { engine in
                    Text(engine.name).tag(engine)
                }
            }
            Text(tr("Dipakai saat mengetik kata kunci di address bar. Pilih Google Scholar jika sebagian besar pencarian Anda untuk literatur.",
                    "Used when you type keywords in the address bar. Choose Google Scholar if most of your searches are for literature."))
                .font(.caption)
                .foregroundStyle(.secondary)

            Toggle(tr("Saran pencarian online saat mengetik", "Online search suggestions while typing"), isOn: $settings.searchSuggestions)
            Text(tr("Kata kunci yang diketik dikirim ke mesin pencari di atas untuk mendapat usulan. Tidak pernah di jendela private, dan tidak untuk alamat atau DOI.",
                    "Typed keywords are sent to the search engine above to get suggestions. Never in private windows, and never for addresses or DOIs."))
                .font(.caption)
                .foregroundStyle(.secondary)

            DownloadLocationSettings(downloads: services.downloads)

            Toggle(tr("Periksa pembaruan otomatis", "Check for updates automatically"), isOn: Binding(
                get: { Updater.shared.autoCheck },
                set: { Updater.shared.autoCheck = $0 }
            ))

            Toggle(tr("Alat pengembang (Periksa Elemen)", "Developer tools (Inspect Element)"), isOn: $settings.developerTools)
            Text(tr("Menambahkan \"Periksa Elemen\" di menu klik kanan untuk melihat kode halaman. Biarkan mati bila tidak diperlukan.",
                    "Adds \"Inspect Element\" to the right-click menu to view a page's code. Leave it off if you don't need it."))
                .font(.caption)
                .foregroundStyle(.secondary)

            LabeledContent(tr("Browser default", "Default browser")) {
                Button(tr("Jadikan PY-Surf Browser Default…", "Make PY-Surf the Default Browser…")) {
                    NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpenURLsWithScheme: "http") { _ in }
                }
            }

            LabeledContent(tr("Versi", "Version")) {
                Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Riset

private struct ResearchSettings: View {
    let services: AppServices
    @State private var proxyDraft = ""

    var body: some View {
        @Bindable var settings = services.settings
        @Bindable var references = services.references
        Form {
            JournalDataSection(quality: services.journals)
            Section(tr("Sitasi", "Citations")) {
                Picker(tr("Gaya sitasi", "Citation style"), selection: $references.preferredStyle) {
                    ForEach(CitationStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
                Toggle(tr("Periksa versi gratis & retraksi artikel", "Check articles for free versions & retractions"),
                       isOn: $settings.scholarlyChecks)
                Text(tr("Hanya nomor DOI yang dikirim ke OpenAlex dan Crossref. Tidak berjalan di jendela private.",
                        "Only the DOI is sent to OpenAlex and Crossref. Never runs in private windows."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(tr("Proxy perpustakaan kampus", "University library proxy")) {
                TextField(tr("Alamat proxy", "Proxy address"), text: $proxyDraft,
                          prompt: Text(verbatim: "https://ezproxy.kampus.ac.id/login?url="))
                    .onSubmit { saveProxy() }
                HStack {
                    Button(tr("Simpan", "Save")) { saveProxy() }
                    if !settings.libraryProxy.isEmpty {
                        Button(tr("Hapus", "Clear")) {
                            proxyDraft = ""
                            saveProxy()
                        }
                    }
                    Spacer()
                    if settings.hasLibraryProxy {
                        Label(tr("Aktif", "Active"), systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else if !proxyDraft.isEmpty {
                        Label(tr("Alamat tidak valid", "Invalid address"), systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }
                Text(tr("Tanyakan alamat ini ke perpustakaan kampus Anda (biasanya diawali \"ezproxy\" dan diakhiri \"login?url=\"). Setelah diisi, artikel berbayar bisa dibuka lewat login kampus: lencana \"Berbayar\" → Buka lewat Perpustakaan, atau ⌥⌘P.",
                        "Ask your university library for this address (it usually starts with \"ezproxy\" and ends with \"login?url=\"). Once set, paywalled articles can be opened with your campus login: the \"Paywalled\" badge → Open via Library, or ⌥⌘P."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section(tr("Pustaka PDF", "PDF library")) {
                LabeledContent(tr("Folder", "Folder")) {
                    Text(services.pdfLibrary.rootURL?.path ?? tr("Belum dipilih", "Not chosen"))
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(.secondary)
                }
                Button(services.pdfLibrary.rootURL == nil ? tr("Pilih Folder…", "Choose Folder…") : tr("Ganti Folder…", "Change Folder…")) {
                    _ = services.pdfLibrary.chooseRoot()
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { proxyDraft = settings.libraryProxy }
    }

    private func saveProxy() {
        let text = proxyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        services.settings.libraryProxy = BrowserSettings.proxyPrefix(text) ?? text
        proxyDraft = services.settings.libraryProxy
    }
}

// MARK: - Tampilan

private struct AppearanceSettings: View {
    @Bindable var theme: ThemeSettings

    var body: some View {
        Form {
            Picker(tr("Mode tampilan", "Appearance"), selection: $theme.appearance) {
                ForEach(ThemeSettings.Appearance.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            Picker(tr("Latar", "Background"), selection: $theme.background) {
                ForEach(ThemeSettings.Background.allCases) { background in
                    Text(background.title).tag(background)
                }
            }
            HStack {
                Button(tr("Pilih Gambar Tema…", "Choose Theme Image…")) { theme.chooseImage() }
                if theme.image != nil {
                    Button(tr("Hapus Gambar", "Remove Image")) { theme.removeImage() }
                }
            }
            if theme.hasBackground {
                ThemeBackdrop(theme: theme)
                    .frame(height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Privasi & RAM

private struct PrivacySettings: View {
    let services: AppServices
    @State private var confirmClear = false

    var body: some View {
        @Bindable var settings = services.settings
        Form {
            Section(tr("Privasi", "Privacy")) {
                Toggle(tr("Blokir pelacak & iklan", "Block trackers & ads"), isOn: Binding(
                    get: { services.contentBlocker.isEnabled },
                    set: { services.contentBlocker.isEnabled = $0 }
                ))
                Button(tr("Hapus Semua Riwayat Penjelajahan…", "Clear All Browsing History…"), role: .destructive) {
                    confirmClear = true
                }
                .confirmationDialog(tr("Hapus semua riwayat?", "Clear all history?"), isPresented: $confirmClear) {
                    Button(tr("Hapus Riwayat", "Clear History"), role: .destructive) { HistoryStore.shared.clear() }
                } message: {
                    Text(tr("Referensi, catatan, dan bookmark tidak ikut terhapus.", "References, notes, and bookmarks are kept."))
                }
            }

            Section(tr("Hemat RAM", "Save RAM")) {
                Toggle(tr("Tampilkan pemakaian RAM di toolbar", "Show RAM usage in the toolbar"), isOn: $settings.showRAMIndicator)
                Picker(tr("Tidurkan tab tidak aktif", "Put inactive tabs to sleep"), selection: $settings.suspendAfterMinutes) {
                    ForEach(BrowserSettings.suspendChoices, id: \.self) { minutes in
                        Text(BrowserSettings.suspendTitle(minutes)).tag(minutes)
                    }
                }
                Text(tr("Tab yang tidur tidak memakai RAM dan dimuat lagi saat dibuka. Saat RAM Mac menipis, semua tab latar langsung ditidurkan.",
                        "Sleeping tabs use no RAM and reload when you open them. When your Mac runs low on memory, all background tabs sleep right away."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Data

private struct DataSettings: View {
    let services: AppServices
    @State private var message: String?

    var body: some View {
        Form {
            Section(tr("Impor", "Import")) {
                LabeledContent(tr("Bookmark dari Safari/Chrome/Firefox", "Bookmarks from Safari/Chrome/Firefox")) {
                    Button(tr("Impor File HTML…", "Import HTML File…")) {
                        message = DataTransfer.importBookmarks(into: services.bookmarks)
                    }
                }
                LabeledContent(tr("Referensi dari Zotero/Mendeley", "References from Zotero/Mendeley")) {
                    Button(tr("Impor BibTeX/RIS…", "Import BibTeX/RIS…")) {
                        message = DataTransfer.importReferences(into: services.references, workspace: services.workspaces.active)
                    }
                }
                Text(tr("Referensi masuk ke workspace aktif (\(services.workspaces.active.name)). Cara mengekspor dari aplikasi lain ada di Panduan (menu Bantuan).",
                        "References go into the active workspace (\(services.workspaces.active.name)). How to export from other apps is in the Guide (Help menu)."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ChromeSyncSection(sync: services.chromeSync)

            AutoBackupSection(backup: services.autoBackup)

            Section(tr("Cadangan", "Backup")) {
                LabeledContent(tr("Semua workspace, tab, referensi, catatan, bookmark, riwayat", "All workspaces, tabs, references, notes, bookmarks, history")) {
                    Button(tr("Cadangkan…", "Back Up…")) { message = DataTransfer.backup() }
                }
                LabeledContent(tr("Pulihkan dari file cadangan (data sekarang diganti)", "Restore from a backup file (replaces current data)")) {
                    Button(tr("Pulihkan…", "Restore…")) { message = DataTransfer.restore() }
                }
                Text(tr("File PDF tidak ikut dicadangkan; salin saja folder pustaka PDF Anda.",
                        "PDF files aren't included; just copy your PDF library folder."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let message {
                Label(message, systemImage: "info.circle")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Lokasi unduhan (dipakai di Pengaturan dan panel Unduhan)

struct DownloadLocationSettings: View {
    @Bindable var downloads: DownloadManager

    var body: some View {
        Picker(tr("Lokasi unduhan", "Download location"), selection: Binding(
            get: { downloads.saveMode },
            set: { mode in
                if mode == .folder, downloads.customFolder == nil {
                    downloads.chooseCustomFolder()   // belum ada folder: pilih dulu
                } else {
                    downloads.saveMode = mode
                }
            }
        )) {
            ForEach(DownloadManager.SaveMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        }
        if downloads.saveMode == .folder {
            LabeledContent(tr("Folder", "Folder")) {
                HStack {
                    Text(downloads.customFolder?.path ?? "–")
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(.secondary)
                    Button(tr("Ganti…", "Change…")) { downloads.chooseCustomFolder() }
                }
            }
        }
        Text(tr("Klik kanan → \"Unduh … Sebagai…\" selalu menanyakan lokasi, apa pun pilihan di atas.",
                "Right-click → \"Download … As…\" always asks where to save, whatever you choose above."))
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}

// MARK: - Sinkron dari Chrome (1.4)

private struct ChromeSyncSection: View {
    let sync: ChromeSync

    var body: some View {
        @Bindable var sync = sync
        Section(tr("Sinkron dari Google Chrome", "Sync from Google Chrome")) {
            if sync.isConnected {
                if sync.profiles.count > 1 {
                    Picker(tr("Profil Chrome", "Chrome profile"), selection: $sync.profileID) {
                        ForEach(sync.profiles) { profile in
                            Text(profile.name).tag(profile.id)
                        }
                    }
                }
                Toggle(tr("Ambil juga bookmark baru dari Chrome", "Also bring in new Chrome bookmarks"), isOn: $sync.syncBookmarks)
                LabeledContent(tr("Tab yang sedang terbuka di Chrome", "Tabs open in Chrome right now")) {
                    Button(tr("Ambil Tab dari Chrome", "Get Tabs from Chrome")) {
                        sync.importOpenTabs(into: AppServices.shared.mainManager)
                    }
                }
                HStack {
                    Button(tr("Sinkron Sekarang", "Sync Now")) { sync.syncNow() }
                    Button(tr("Hapus Riwayat dari Chrome", "Remove Chrome History")) { sync.removeImportedHistory() }
                    Spacer()
                    Button(tr("Putuskan", "Disconnect")) { sync.disconnect() }
                }
                if let result = sync.lastResult {
                    Text(result).font(.caption).foregroundStyle(.secondary)
                } else if let date = sync.lastSync {
                    Text(tr("Terakhir dicek: ", "Last checked: ") + date.formatted(date: .omitted, time: .shortened))
                        .font(.caption).foregroundStyle(.secondary)
                }
            } else {
                LabeledContent(tr("Riwayat, pencarian, dan bookmark Chrome di Mac ini", "Chrome history, searches, and bookmarks on this Mac")) {
                    Button(tr("Hubungkan Chrome…", "Connect Chrome…")) { sync.connect() }
                }
            }
            Text(tr("Satu arah, Chrome → PY-Surf, otomatis tiap ±30 detik. Yang Anda cari di Chrome muncul sebagai saran di address bar PY-Surf. Kata sandi Chrome tidak dibaca (pakai Impor CSV di Pengaturan → Kata Sandi). Akun Google / Chrome di perangkat lain tidak bisa disinkron.",
                    "One way, Chrome → PY-Surf, automatically every ~30 seconds. What you search in Chrome shows up as suggestions in PY-Surf's address bar. Chrome passwords aren't read (use Import CSV in Settings → Passwords). Your Google account / Chrome on other devices can't be synced."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Cadangan otomatis (1.6)

private struct AutoBackupSection: View {
    let backup: AutoBackup

    var body: some View {
        Section(tr("Cadangan otomatis", "Automatic backup")) {
            if let folder = backup.folderName {
                LabeledContent(tr("Folder", "Folder")) {
                    HStack {
                        Text(folder).foregroundStyle(.secondary)
                        Button(tr("Ganti…", "Change…")) { backup.chooseFolder() }
                        Button(tr("Matikan", "Turn Off")) { backup.turnOff() }
                    }
                }
                LabeledContent(tr("Cadangan terakhir", "Last backup")) {
                    HStack {
                        Text(backup.lastBackup?.formatted(date: .abbreviated, time: .shortened) ?? "—").foregroundStyle(.secondary)
                        Button(tr("Cadangkan Sekarang", "Back Up Now")) { backup.backupNow() }
                    }
                }
                if let error = backup.lastError {
                    Text(error).font(.caption).foregroundStyle(.orange)
                }
            } else {
                LabeledContent(tr("Sehari sekali ke folder pilihan (mis. iCloud Drive)", "Once a day to a folder you choose (e.g. iCloud Drive)")) {
                    Button(tr("Pilih Folder…", "Choose Folder…")) { backup.chooseFolder() }
                }
            }
            Text(tr("Menyimpan 7 cadangan terbaru. Di Mac lain: Pulihkan dari file cadangan terbaru di folder itu. Kata sandi tidak ikut (tetap di Keychain).",
                    "Keeps the 7 latest backups. On another Mac: Restore from the newest backup in that folder. Passwords aren't included (they stay in the Keychain)."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
