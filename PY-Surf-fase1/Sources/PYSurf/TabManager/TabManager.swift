//
//  TabManager.swift
//  PY-Surf
//
//  Mengelola tab satu jendela: membuat, memilih, menutup, navigasi,
//  cari di halaman, dan (untuk jendela utama) menyimpan sesi.
//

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

    private(set) var tabs: [BrowserTab] = []
    var selectedID: UUID?

    /// Dinaikkan setiap kali address bar perlu difokuskan (⌘L, tab baru).
    private(set) var addressBarFocusRequest = 0

    // Cari di halaman
    var isFindBarVisible = false
    var findQuery = ""
    private(set) var lastFindMatched: Bool?
    private(set) var findFocusRequest = 0

    @ObservationIgnored let services: AppServices
    @ObservationIgnored private let configuration: WKWebViewConfiguration
    @ObservationIgnored private var recentlyClosed: [URL] = []
    @ObservationIgnored private var blockerObserver: NSObjectProtocol?

    var selectedTab: BrowserTab? {
        tabs.first { $0.id == selectedID }
    }

    init(mode: BrowsingMode, services: AppServices) {
        self.mode = mode
        self.services = services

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

        restoreOrOpenHome()
    }

    // MARK: - Sesi

    private func restoreOrOpenHome() {
        if mode == .standard, let session = SessionStore.load(), !session.urls.isEmpty {
            for url in session.urls {
                let tab = makeTab()
                tab.load(url)
            }
            let index = min(max(session.selectedIndex, 0), tabs.count - 1)
            selectedID = tabs[index].id
        } else {
            newTab(url: URLResolver.homeURL)
        }
    }

    func saveSession() {
        guard mode == .standard else { return }
        let urls = tabs.compactMap(\.url).filter { $0.scheme == "http" || $0.scheme == "https" }
        let selected = tabs.firstIndex { $0.id == selectedID } ?? 0
        SessionStore.save(Session(urls: urls, selectedIndex: selected))
    }

    // MARK: - Tab

    private func makeTab(configuration popupConfiguration: WKWebViewConfiguration? = nil) -> BrowserTab {
        let tab = BrowserTab(configuration: popupConfiguration ?? configuration, manager: self)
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

    func close(_ tab: BrowserTab) {
        guard let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }

        if let url = tab.url { recentlyClosed.append(url) }
        tab.webView.stopLoading()
        tabs.remove(at: index)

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

    // MARK: - Navigasi

    /// Membuka teks dari address bar: URL langsung atau kata kunci pencarian.
    func open(input: String) {
        guard let url = URLResolver.url(from: input) else { return }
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

    // MARK: - Bookmark

    var isSelectedBookmarked: Bool {
        guard let url = selectedTab?.url else { return false }
        return services.bookmarks.contains(url)
    }

    func toggleBookmark() {
        guard let tab = selectedTab, let url = tab.url else { return }
        services.bookmarks.toggle(url: url, title: tab.title)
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
