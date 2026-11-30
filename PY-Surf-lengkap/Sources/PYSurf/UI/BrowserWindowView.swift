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
    @State private var showDownloads = false

    private var downloads: DownloadManager { manager.services.downloads }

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

            if let tab = manager.selectedTab {
                WebView(tab: tab)
                    .id(tab.id)
            } else {
                Color(nsColor: .windowBackgroundColor)
            }
        }
        .frame(minWidth: 800, minHeight: 500)
        .navigationTitle(windowTitle)
        .focusedSceneValue(\.tabManager, manager)
        .onAppear {
            if !manager.isPrivate {
                manager.services.openMainWindow = { openWindow(id: WindowID.main) }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button {
                    manager.goBack()
                } label: {
                    Label("Kembali", systemImage: "chevron.left")
                }
                .disabled(!(manager.selectedTab?.canGoBack ?? false))
                .help("Kembali (⌘[)")

                Button {
                    manager.goForward()
                } label: {
                    Label("Maju", systemImage: "chevron.right")
                }
                .disabled(!(manager.selectedTab?.canGoForward ?? false))
                .help("Maju (⌘])")

                let isLoading = manager.selectedTab?.isLoading ?? false
                Button {
                    manager.reloadOrStop()
                } label: {
                    Label(isLoading ? "Hentikan" : "Muat Ulang",
                          systemImage: isLoading ? "xmark" : "arrow.clockwise")
                }
                .help(isLoading ? "Hentikan" : "Muat Ulang (⌘R)")
            }

            ToolbarItem(placement: .principal) {
                AddressBarView(manager: manager)
                    .frame(minWidth: 360, idealWidth: 640, maxWidth: 820)
            }

            ToolbarItem(placement: .primaryAction) {
                Button {
                    showDownloads.toggle()
                } label: {
                    Label("Unduhan",
                          systemImage: downloads.activeCount > 0 ? "arrow.down.circle.fill" : "arrow.down.circle")
                }
                .help("Unduhan")
                .popover(isPresented: $showDownloads, arrowEdge: .bottom) {
                    DownloadsView(downloads: downloads)
                }
            }
        }
    }

    private var windowTitle: String {
        let title = manager.selectedTab?.title ?? "PY-Surf"
        return manager.isPrivate ? "Private · \(title)" : title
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
