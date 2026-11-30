//
//  TabManager.swift
//  PY-Surf
//
//  Mengelola daftar tab: membuat, memilih, menutup, dan navigasi.
//

import Foundation
import Observation
import WebKit

@MainActor
@Observable
final class TabManager {
    private(set) var tabs: [BrowserTab] = []
    var selectedID: UUID?

    /// Dinaikkan setiap kali address bar perlu difokuskan (⌘L, tab baru).
    private(set) var addressBarFocusRequest = 0

    let history = HistoryStore()

    @ObservationIgnored private let configuration: WKWebViewConfiguration
    @ObservationIgnored private var recentlyClosed: [URL] = []

    var selectedTab: BrowserTab? {
        tabs.first { $0.id == selectedID }
    }

    init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.isElementFullscreenEnabled = true
        configuration = config

        newTab(url: URLResolver.homeURL)
    }

    // MARK: - Tab

    /// Membuat tab baru. `configuration` diisi WebKit saat membuka popup.
    @discardableResult
    func newTab(url: URL? = nil, configuration popupConfiguration: WKWebViewConfiguration? = nil) -> BrowserTab {
        let tab = BrowserTab(configuration: popupConfiguration ?? configuration, manager: self)
        tabs.append(tab)
        selectedID = tab.id

        if let url {
            tab.load(url)
        } else if popupConfiguration == nil {
            focusAddressBar()
        }
        return tab
    }

    func select(_ tab: BrowserTab) {
        selectedID = tab.id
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
}
