//
//  BrowserWindowView.swift
//  PY-Surf
//
//  Tata letak jendela: toolbar (navigasi, address bar, unduhan),
//  baris tab, bar pencarian, dan konten web.
//

import SwiftUI

struct BrowserWindowView: View {
    var manager: TabManager

    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings
    @State private var showDownloads = false

    private var downloads: DownloadManager { manager.services.downloads }

    /// Isi tab aktif: halaman web, Tab Baru, atau Mode Baca.
    @ViewBuilder
    private func mainPane(_ tab: BrowserTab) -> some View {
        ZStack {
            WebView(tab: tab)
                .id(tab.id)
            // Tab baru yang masih kosong: tampilkan halaman Tab Baru.
            if tab.displayURL == nil, !tab.isLoading {
                StartPage(manager: manager)
            }
            // Mode Baca menutupi halaman aslinya (tetap termuat di bawah).
            if let article = manager.readerArticle, article.pageURL == tab.displayURL {
                ReaderOverlay(manager: manager, article: article)
            }
            if manager.readerUnavailable {
                Label(tr("Halaman ini tidak bisa ditampilkan dalam Mode Baca", "This page can't be shown in Reader"),
                      systemImage: "doc.plaintext")
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.regularMaterial, in: Capsule())
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 16)
                    .transition(.opacity)
            }
        }
    }


    var body: some View {
        VStack(spacing: 0) {
            if !manager.isPrivate {
                UpdateBanner()
            }
            TabBarView(manager: manager)
            Divider()

            if manager.isFindBarVisible {
                FindBarView(manager: manager)
                Divider()
            }

            if let offer = manager.passwordOffer, offer.tabID == manager.selectedID {
                PasswordOfferBanner(manager: manager, offer: offer)
                    .id(offer.host + offer.username + offer.password)
                Divider()
            }

            HStack(spacing: 0) {
                if let tab = manager.selectedTab, let split = manager.splitTab {
                    // Split view (1.5): tab aktif di kiri, tab kedua di kanan; garis tengah bisa diseret.
                    HSplitView {
                        mainPane(tab)
                            .frame(minWidth: 320, maxWidth: .infinity, maxHeight: .infinity)
                        SplitPane(manager: manager, tab: split)
                            .frame(minWidth: 320, maxWidth: .infinity, maxHeight: .infinity)
                    }
                } else if let tab = manager.selectedTab {
                    mainPane(tab)
                } else {
                    Color(nsColor: .windowBackgroundColor)
                }
                // Panel AI di kanan (tidak di jendela private).
                if !manager.isPrivate, manager.services.aiPanel.isVisible {
                    AIPanelResizeHandle(model: manager.services.aiPanel)
                    AIPanelView(model: manager.services.aiPanel, manager: manager)
                }
            }
        }
        .overlay(alignment: .top) {
            if !manager.suggestions.isEmpty {
                SuggestionsView(manager: manager)
                    .padding(.top, 4)
            }
        }
        .frame(minWidth: 800, minHeight: 500)
        .sheet(item: Binding(get: { manager.citationTrail }, set: { manager.citationTrail = $0 })) { request in
            CitationTrailView(manager: manager, doi: request.doi)
        }
        .sheet(isPresented: Binding(get: { manager.isPaperAlertsVisible }, set: { manager.isPaperAlertsVisible = $0 })) {
            PaperAlertsView(manager: manager)
        }
        .navigationTitle(windowTitle)
        .focusedSceneValue(\.tabManager, manager)
        .onAppear {
            if !manager.isPrivate {
                manager.services.openMainWindow = { openWindow(id: WindowID.main) }
                manager.services.openBookmarksWindow = { openWindow(id: WindowID.bookmarks) }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .pySurfDeveloperToolsChanged)) { _ in
            manager.applyDeveloperTools(manager.services.settings.developerTools)
        }
        .onChange(of: SettingsWindow.shared.requests) {
            openSettings()
        }
        .sheet(isPresented: Bindable(manager).isWorkspaceSearchVisible) {
            WorkspaceSearchView(manager: manager)
        }
        .inspector(isPresented: Bindable(manager).isNotesPanelVisible) {
            NotesPanel(manager: manager)
                .inspectorColumnWidth(min: 260, ideal: 300, max: 420)
        }
        .toolbar {
            if !manager.isPrivate {
                ToolbarItem(placement: .navigation) {
                    WorkspaceMenu(workspaces: manager.services.workspaces)
                }
            }

            ToolbarItemGroup(placement: .navigation) {
                Button {
                    manager.goBack()
                } label: {
                    Label(tr("Kembali", "Back"), systemImage: "chevron.left")
                }
                .disabled(!(manager.selectedTab?.canGoBack ?? false))
                .help(tr("Kembali (⌘[)", "Back (⌘[)"))

                Button {
                    manager.goForward()
                } label: {
                    Label(tr("Maju", "Forward"), systemImage: "chevron.right")
                }
                .disabled(!(manager.selectedTab?.canGoForward ?? false))
                .help(tr("Maju (⌘])", "Forward (⌘])"))

                let isLoading = manager.selectedTab?.isLoading ?? false
                Button {
                    manager.reloadOrStop()
                } label: {
                    Label(isLoading ? tr("Hentikan", "Stop") : tr("Muat Ulang", "Reload"),
                          systemImage: isLoading ? "xmark" : "arrow.clockwise")
                }
                .help(isLoading ? tr("Hentikan", "Stop") : tr("Muat Ulang (⌘R)", "Reload (⌘R)"))
            }

            ToolbarItem(placement: .principal) {
                AddressBarView(manager: manager)
                    .frame(minWidth: 360, idealWidth: 640, maxWidth: 820)
            }

            if manager.services.settings.showRAMIndicator {
                ToolbarItem(placement: .primaryAction) {
                    RAMIndicator(manager: manager)
                }
            }

            if !manager.isPrivate {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        manager.isWorkspaceSearchVisible = true
                    } label: {
                        Label(tr("Cari di Workspace", "Search Workspace"), systemImage: "text.magnifyingglass")
                    }
                    .help(tr("Cari tab, referensi, catatan, dan highlight (⇧⌘F)",
                             "Search tabs, references, notes, and highlights (⇧⌘F)"))
                }
            }

            if !manager.isPrivate {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        manager.services.aiPanel.isVisible.toggle()
                    } label: {
                        Label(tr("Panel AI", "AI Panel"), systemImage: "sparkles")
                    }
                    .help(tr("Panel AI: Gemini, ChatGPT, Claude, dan lainnya di samping halaman (⌥⌘I)",
                             "AI panel: Gemini, ChatGPT, Claude, and more beside the page (⌥⌘I)"))
                }
            }

            ToolbarItem(placement: .primaryAction) {
                Button {
                    manager.isNotesPanelVisible.toggle()
                } label: {
                    Label(tr("Catatan", "Notes"), systemImage: "note.text")
                }
                .help(tr("Catatan & highlight halaman ini (⌥⌘N)", "Notes & highlights for this page (⌥⌘N)"))
            }

            ToolbarItem(placement: .primaryAction) {
                Button {
                    showDownloads.toggle()
                } label: {
                    Label(tr("Unduhan", "Downloads"),
                          systemImage: downloads.activeCount > 0 ? "arrow.down.circle.fill" : "arrow.down.circle")
                }
                .help(tr("Unduhan", "Downloads"))
                .popover(isPresented: $showDownloads, arrowEdge: .bottom) {
                    DownloadsView(downloads: downloads)
                }
            }
        }
    }

    private var windowTitle: String {
        let title = manager.selectedTab?.title ?? "PY-Surf"
        if manager.isPrivate { return "Private · \(title)" }
        if let workspace = manager.services.workspaces.workspace(for: manager),
           manager.services.workspaces.workspaces.count > 1 {
            return "\(workspace.name) — \(title)"
        }
        return title
    }
}

/// Jendela private: tab manager dibuat baru setiap kali jendela dibuka
/// dan dibuang bersama seluruh datanya saat jendela ditutup.
struct PrivateWindowRoot: View {
    @State private var manager: TabManager?

    var body: some View {
        Group {
            if let manager {
                BrowserWindowView(manager: manager)
            } else {
                Color(nsColor: .windowBackgroundColor)
                    .frame(minWidth: 800, minHeight: 500)
            }
        }
        .onAppear {
            if manager == nil {
                manager = TabManager(mode: .privateBrowsing, services: .shared)
            }
        }
    }
}
