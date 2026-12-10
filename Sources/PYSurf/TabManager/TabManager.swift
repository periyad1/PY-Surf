//
//  TabManager.swift
//  PY-Surf
//
//  Mengelola tab satu jendela: membuat, memilih, menutup, navigasi,
//  cari di halaman, saran address bar, zoom, print, menidurkan tab
//  tidak aktif, dan (untuk jendela utama) menyimpan sesi.
//

import AppKit
import Foundation
import Observation
import WebKit

enum BrowsingMode {
    case standard
    case privateBrowsing
}

@MainActor
@Observable
final class TabManager {
    let mode: BrowsingMode
    var isPrivate: Bool { mode == .privateBrowsing }

    /// Workspace pemilik tab-tab ini (nil untuk jendela private).
    let workspaceID: UUID?

    private(set) var tabs: [BrowserTab] = []

    var selectedID: UUID? {
        didSet {
            guard oldValue != selectedID, !isRestoring else { return }
            // Split view: memilih tab yang tampil di kanan = tukar posisi kiri/kanan.
            if let splitTabID, selectedID == splitTabID { self.splitTabID = oldValue }
            readerArticle = nil   // Mode Baca milik tab sebelumnya
            tabs.first { $0.id == oldValue }?.lastActive = Date()
            if let tab = selectedTab {
                tab.lastActive = Date()
                tab.resumeIfSuspended()
            }
        }
    }

    /// Dinaikkan setiap kali address bar perlu difokuskan (⌘L, tab baru).
    private(set) var addressBarFocusRequest = 0

    // Cari di halaman
    var isFindBarVisible = false
    var findQuery = ""
    private(set) var lastFindMatched: Bool?
    private(set) var findFocusRequest = 0

    /// Panel "Catatan" di sisi kanan jendela.
    var isNotesPanelVisible = false

    /// Dinaikkan oleh menu "Buat Sitasi" (⇧⌘C) untuk membuka popover sitasi.
    private(set) var citationRequest = 0

    /// Permintaan dari menu: salin alamat / tempel & buka (ditangani address bar).
    private(set) var copyAddressRequest = 0
    private(set) var pasteAndGoRequest = 0

    /// Lembar "Cari di Workspace" (⇧⌘F).
    var isWorkspaceSearchVisible = false

    // Saran address bar
    private(set) var suggestions: [Suggestion] = []
    var selectedSuggestionIndex: Int?

    @ObservationIgnored let services: AppServices
    @ObservationIgnored private let configuration: WKWebViewConfiguration
    @ObservationIgnored private var recentlyClosed: [URL] = []
    @ObservationIgnored private var blockerObserver: NSObjectProtocol?
    @ObservationIgnored private var suspendTimer: Timer?
    @ObservationIgnored private var onlineSuggestionTask: Task<Void, Never>?

    /// Mode Baca untuk tab yang sedang dibuka (nil = tampilan halaman biasa).
    var readerArticle: ReaderArticle?
    /// Sebentar true bila halaman ini tidak bisa ditampilkan dalam Mode Baca.
    var readerUnavailable = false
    /// Split view (1.5): tab yang tampil di sebelah kanan tab aktif (nil = tidak split).
    var splitTabID: UUID? {
        didSet { splitTab?.resumeIfSuspended() }
    }
    var splitTab: BrowserTab? {
        guard let splitTabID, splitTabID != selectedID else { return nil }
        return tabs.first { $0.id == splitTabID }
    }
    /// Permintaan membuka Jejak Sitasi (1.5).
    var citationTrail: CitationTrailRequest?
    /// Jendela Peringatan Paper Baru (1.6).
    var isPaperAlertsVisible = false

    /// Tawaran "Simpan kata sandi?" setelah login (nil = tidak ada).
    var passwordOffer: PasswordOffer?
    /// Dinaikkan oleh menu Isi Kata Sandi (⌥⌘A) untuk membuka pilihan akun di tombol 🔑.
    var passwordMenuRequest = 0
    /// True selama memulihkan sesi: memilih tab tidak langsung memuatnya.
    @ObservationIgnored private var isRestoring = false

    var selectedTab: BrowserTab? {
        tabs.first { $0.id == selectedID }
    }

    /// loadSelected: false = semua tab dari sesi disiapkan "tidur" (workspace yang belum dibuka).
    init(mode: BrowsingMode, services: AppServices, workspaceID: UUID? = nil, loadSelected: Bool = true) {
        self.mode = mode
        self.services = services
        self.workspaceID = workspaceID

        let config = WKWebViewConfiguration()
        // Private: penyimpanan data di memori saja, hilang saat jendela ditutup.
        config.websiteDataStore = mode == .privateBrowsing ? .nonPersistent() : .default()
        config.preferences.isElementFullscreenEnabled = true
        // Banyak situs menyajikan versi terbaiknya untuk Safari; tambahkan penanda versi Safari.
        config.applicationNameForUserAgent = "Version/26.0 Safari/605.1.15"
        configuration = config

        blockerObserver = NotificationCenter.default.addObserver(
            forName: .contentBlockerChanged, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.tabs.forEach { $0.applyContentBlocker() }
            }
        }

        // Kata sandi tersimpan: deteksi form login & tawaran simpan (dunia JS terpisah).
        PasswordBridge.install(on: config, manager: self)

        services.memoryGuard.register(self)
        restoreOrOpenHome(loadSelected: loadSelected)
        startSuspendTimer()
    }

    // MARK: - Sesi

    /// Hanya tab yang aktif yang langsung dimuat; tab lain menunggu sampai dibuka
    /// (membuka PY-Surf dengan banyak tab tetap cepat dan hemat RAM).
    private func restoreOrOpenHome(loadSelected: Bool) {
        isRestoring = true
        defer { isRestoring = false }
        if mode == .standard, let session = SessionStore.load(workspace: workspaceID), !session.urls.isEmpty {
            let selectedIndex = min(max(session.selectedIndex, 0), session.urls.count - 1)
            var selected: BrowserTab?
            for (index, url) in session.urls.enumerated() {
                let tab = makeTab()
                tab.isPinned = session.pinned?[safe: index] ?? false
                if index == selectedIndex { selected = tab }
                if index == selectedIndex && loadSelected {
                    tab.load(url)
                } else {
                    tab.prepareSuspended(url: url, title: session.titles?[safe: index])
                }
            }
            // Tab yang disematkan selalu di depan.
            tabs = tabs.filter(\.isPinned) + tabs.filter { !$0.isPinned }
            selectedID = (selected ?? tabs[0]).id
        } else if loadSelected {
            newTab(url: URLResolver.homeURL)
        } else {
            let tab = makeTab()
            tab.prepareSuspended(url: URLResolver.homeURL, title: nil)
            selectedID = tab.id
        }
    }

    /// Tambah tab "tidur" (mis. dipindahkan dari workspace lain); dimuat saat dibuka.
    func appendSuspendedTab(url: URL, title: String, pinned: Bool = false) {
        let tab = makeTab()
        tab.prepareSuspended(url: url, title: title)
        if pinned {
            tab.isPinned = true
            tabs.removeAll { $0.id == tab.id }
            tabs.insert(tab, at: pinnedCount)
        }
    }

    func saveSession() {
        guard mode == .standard else { return }
        let saved = tabs.compactMap { tab -> (url: URL, title: String, pinned: Bool, id: UUID)? in
            guard let url = tab.displayURL, url.scheme == "http" || url.scheme == "https" else { return nil }
            return (url: url, title: tab.title, pinned: tab.isPinned, id: tab.id)
        }
        let selected = saved.firstIndex { $0.id == selectedID } ?? 0
        SessionStore.save(Session(urls: saved.map { $0.url }, selectedIndex: selected,
                                  titles: saved.map { $0.title }, pinned: saved.map { $0.pinned }),
                          workspace: workspaceID)
    }

    // MARK: - Tab yang disematkan

    var pinnedCount: Int { tabs.filter(\.isPinned).count }

    /// Sematkan / lepas sematan. Tab yang disematkan dipindah ke kelompok paling kiri.
    func togglePin(_ tab: BrowserTab) {
        guard mode == .standard, let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        tabs.remove(at: index)
        tab.isPinned.toggle()
        // Disematkan: di akhir kelompok tersemat. Dilepas: tepat setelah kelompok tersemat.
        tabs.insert(tab, at: pinnedCount)
        saveSession()
    }

    func togglePinSelectedTab() {
        if let tab = selectedTab { togglePin(tab) }
    }

    // MARK: - Tab

    private func makeTab(configuration popupConfiguration: WKWebViewConfiguration? = nil) -> BrowserTab {
        let tab = BrowserTab(configuration: popupConfiguration ?? configuration, manager: self)
        if services.settings.developerTools { DeveloperTools.apply(true, to: tab.webView) }
        tabs.append(tab)
        return tab
    }

    /// Membuat tab baru. `configuration` diisi WebKit saat membuka popup.
    @discardableResult
    func newTab(url: URL? = nil, configuration popupConfiguration: WKWebViewConfiguration? = nil) -> BrowserTab {
        let tab = makeTab(configuration: popupConfiguration)
        selectedID = tab.id

        if let url {
            tab.load(url)
        } else if popupConfiguration == nil {
            focusAddressBar()
        }
        saveSession()
        return tab
    }

    func select(_ tab: BrowserTab) {
        selectedID = tab.id
        saveSession()
    }

    /// Tutup tab. Tab yang disematkan hanya ditutup bila `force` (mis. dipindah ke workspace lain).
    func close(_ tab: BrowserTab, force: Bool = false) {
        guard let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        if tab.isPinned && !force {
            NSSound.beep()   // lepas sematan dulu untuk menutupnya
            return
        }

        if let url = tab.displayURL { recentlyClosed.append(url) }
        tab.webView.stopLoading()
        tabs.remove(at: index)
        if splitTabID == tab.id { splitTabID = nil }

        if tabs.isEmpty {
            newTab()
        } else if selectedID == tab.id {
            selectedID = tabs[min(index, tabs.count - 1)].id
        }
        saveSession()
    }

    func closeSelectedTab() {
        if let tab = selectedTab { close(tab) }
    }

    func reopenClosedTab() {
        guard let url = recentlyClosed.popLast() else { return }
        newTab(url: url)
    }

    /// ⌘1–⌘8: tab ke-n; ⌘9: tab terakhir (seperti Safari & Chrome).
    func selectTab(number n: Int) {
        guard !tabs.isEmpty else { return }
        let index = n >= 9 ? tabs.count - 1 : n - 1
        guard tabs.indices.contains(index) else { return }
        select(tabs[index])
    }

    /// Seret & lepas: taruh tab `id` di posisi `target`. Tab tersemat hanya diurutkan
    /// di antara tab tersemat, tab biasa di antara tab biasa.
    func moveTab(id: UUID, to target: BrowserTab) {
        guard id != target.id,
              let from = tabs.firstIndex(where: { $0.id == id }),
              let to = tabs.firstIndex(where: { $0.id == target.id }) else { return }
        let tab = tabs[from]
        guard tab.isPinned == target.isPinned else { return }
        tabs.remove(at: from)
        tabs.insert(tab, at: to)
        saveSession()
    }

    func selectNextTab() { moveSelection(by: 1) }
    func selectPreviousTab() { moveSelection(by: -1) }

    private func moveSelection(by offset: Int) {
        guard let current = tabs.firstIndex(where: { $0.id == selectedID }), !tabs.isEmpty else { return }
        let next = (current + offset + tabs.count) % tabs.count
        selectedID = tabs[next].id
    }

    /// Dipanggil tab setelah halaman selesai dimuat.
    func tabDidFinishLoading(_ tab: BrowserTab) {
        if !isPrivate, let url = tab.url {
            HistoryStore.shared.record(url: url, title: tab.title)
        }
        saveSession()
    }

    // MARK: - Tidurkan tab tidak aktif (hemat RAM)

    private func startSuspendTimer() {
        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.suspendInactiveTabs() }
        }
        timer.tolerance = 15
        RunLoop.main.add(timer, forMode: .common)
        suspendTimer = timer
    }

    /// Tidurkan semua tab, termasuk yang sedang dipilih (saat workspace ditinggalkan).
    func suspendAllTabs() {
        for tab in tabs where !tab.isSuspended {
            Task { await tab.suspendIfIdle(allowSelected: true) }
        }
    }

    /// Tidurkan semua tab latar sekarang juga (menu, tekanan memori, atau permintaan PY-Sys).
    func suspendAllBackgroundTabs() {
        for tab in tabs where tab.id != selectedID && !tab.isSuspended {
            Task { await tab.suspendIfIdle() }
        }
    }

    private func suspendInactiveTabs() {
        let minutes = services.settings.suspendAfterMinutes
        guard minutes > 0 else { return }
        let limit = Date().addingTimeInterval(-Double(minutes) * 60)
        for tab in tabs where tab.id != selectedID && !tab.isSuspended && tab.lastActive < limit {
            Task { await tab.suspendIfIdle() }
        }
    }

    // MARK: - Navigasi

    /// Membuka teks dari address bar: URL langsung atau kata kunci pencarian.
    func open(input: String) {
        guard let url = URLResolver.url(from: input) else { return }
        open(url)
    }

    func open(_ url: URL) {
        if let tab = selectedTab {
            tab.load(url)
        } else {
            newTab(url: url)
        }
    }

    func goBack() { selectedTab?.webView.goBack() }
    func goForward() { selectedTab?.webView.goForward() }
    func reload() { selectedTab?.webView.reload() }

    func reloadOrStop() {
        guard let tab = selectedTab else { return }
        if tab.isLoading {
            tab.webView.stopLoading()
        } else {
            tab.webView.reload()
        }
    }

    func focusAddressBar() {
        addressBarFocusRequest += 1
    }

    /// Buka halaman ini lewat proxy perpustakaan kampus (Pengaturan → Riset).
    func openSelectedViaLibrary() {
        guard let page = selectedTab?.displayURL else { return }
        guard let url = services.settings.libraryURL(for: page) else {
            SettingsWindow.open()
            return
        }
        newTab(url: url)
    }

    func requestCopyAddress() { copyAddressRequest += 1 }
    func requestPasteAndGo() { pasteAndGoRequest += 1 }

    /// Pilih tab yang sudah membuka alamat ini; jika belum ada, buka di tab baru.
    @discardableResult
    func openOrSelect(_ url: URL) -> BrowserTab {
        let key = NotesStore.key(for: url)
        let existing = tabs.first { tab in
            guard let address = tab.displayURL else { return false }
            return NotesStore.key(for: address) == key
        }
        if let existing {
            select(existing)
            return existing
        }
        if let current = selectedTab, current.displayURL == nil, !current.isLoading {
            // Tab baru yang masih kosong: pakai saja.
            current.load(url)
            return current
        }
        return newTab(url: url)
    }

    func requestCitation() {
        citationRequest += 1
    }

    func highlightSelection(color: HighlightColor = .yellow) {
        guard let tab = selectedTab else { return }
        Task { await tab.highlightSelection(color: color) }
    }

    // MARK: - Saran address bar

    func updateSuggestions(for query: String) {
        suggestions = SuggestionEngine.suggestions(
            for: query,
            tabs: tabs,
            currentTabID: selectedID,
            bookmarks: services.bookmarks.items,
            history: isPrivate ? [] : Array(HistoryStore.shared.entries.prefix(4_000)),
            searchHistory: isPrivate ? [] : services.chromeSync.matchingTerms(query)
        )
        selectedSuggestionIndex = nil
        fetchOnlineSuggestions(for: query)
    }

    func clearSuggestions() {
        onlineSuggestionTask?.cancel()
        suggestions = []
        selectedSuggestionIndex = nil
    }

    /// Tambahkan saran dari mesin pencari (dengan jeda 180 ms agar tidak dikirim per huruf).
    private func fetchOnlineSuggestions(for query: String) {
        onlineSuggestionTask?.cancel()
        guard !isPrivate, services.settings.searchSuggestions, OnlineSuggestions.isSearchLike(query) else { return }
        let engine = services.settings.searchEngine
        onlineSuggestionTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled else { return }
            let words = await OnlineSuggestions.fetch(query, engine: engine)
            guard !Task.isCancelled, let self, !words.isEmpty, !self.suggestions.isEmpty else { return }
            let extra = words.compactMap { word -> Suggestion? in
                guard let url = URLResolver.searchURL(for: word) else { return nil }
                return Suggestion(id: "web-\(word)", kind: .search, title: word, url: url, tabID: nil)
            }
            let known = Set(self.suggestions.map(\.id))
            self.suggestions += extra.filter { !known.contains($0.id) }
        }
    }

    func moveSuggestionSelection(by offset: Int) {
        guard !suggestions.isEmpty else { return }
        if let current = selectedSuggestionIndex {
            let next = current + offset
            selectedSuggestionIndex = next < 0 ? nil : min(next, suggestions.count - 1)
        } else if offset > 0 {
            selectedSuggestionIndex = 0
        }
    }

    func choose(_ suggestion: Suggestion) {
        clearSuggestions()
        switch suggestion.kind {
        case .openTab:
            if let id = suggestion.tabID, tabs.contains(where: { $0.id == id }) {
                selectedID = id
                saveSession()
            }
        case .search, .bookmark, .history:
            if let url = suggestion.url { open(url) }
        }
    }

    // MARK: - Bookmark

    var isSelectedBookmarked: Bool {
        guard let url = selectedTab?.displayURL else { return false }
        return services.bookmarks.contains(url)
    }

    func toggleBookmark() {
        guard let tab = selectedTab, let url = tab.displayURL else { return }
        services.bookmarks.toggle(url: url, title: tab.title)
    }

    // MARK: - Zoom & print

    func zoomIn() { selectedTab?.changeZoom(larger: true) }
    func zoomOut() { selectedTab?.changeZoom(larger: false) }
    func resetZoom() { selectedTab?.changeZoom(larger: nil) }
    func printPage() { selectedTab?.printPage() }

    /// Zoom situs berubah: terapkan ke semua tab yang membuka situs yang sama.
    func siteZoomDidChange() {
        tabs.filter { !$0.isSuspended }.forEach { $0.applySiteZoom() }
    }

    // MARK: - Cari di halaman

    func showFindBar() {
        isFindBarVisible = true
        findFocusRequest += 1
    }

    func hideFindBar() {
        isFindBarVisible = false
        lastFindMatched = nil
    }

    func find(backwards: Bool) {
        guard let webView = selectedTab?.webView else { return }
        if !isFindBarVisible || findQuery.isEmpty {
            showFindBar()
            return
        }
        let config = WKFindConfiguration()
        config.backwards = backwards
        config.wraps = true
        config.caseSensitive = false
        webView.find(findQuery, configuration: config) { [weak self] result in
            self?.lastFindMatched = result.matchFound
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
