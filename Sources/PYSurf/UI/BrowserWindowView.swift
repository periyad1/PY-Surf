//
//  BrowserWindowView.swift
//  PY-Surf
//
//  Tata letak jendela utama: toolbar (navigasi + address bar),
//  baris tab, dan konten web.
//

import SwiftUI

struct BrowserWindowView: View {
    var manager: TabManager

    var body: some View {
        VStack(spacing: 0) {
            TabBarView(manager: manager)
            Divider()

            if let tab = manager.selectedTab {
                WebView(tab: tab)
                    .id(tab.id)
            } else {
                Color(nsColor: .windowBackgroundColor)
            }
        }
        .frame(minWidth: 800, minHeight: 500)
        .navigationTitle(manager.selectedTab?.title ?? "PY-Surf")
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
        }
    }
}
