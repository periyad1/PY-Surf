//
//  SplitView.swift
//  PY-Surf
//
//  Split view (1.5): dua tab berdampingan dalam satu jendela, mis. paper di kiri dan
//  Google Docs di kanan. Tab kiri = tab aktif (dikendalikan address bar); tab kanan
//  punya kepala kecil sendiri. Garis tengah bisa diseret. Tab di kanan tidak ditidurkan
//  selama tampil.
//

import SwiftUI

extension TabManager {
    /// ⇧⌘D: buka/tutup split view. Tanpa tab lain → tab baru di kanan.
    func toggleSplitView() {
        if splitTab != nil {
            splitTabID = nil
            return
        }
        let others = tabs.filter { $0.id != selectedID }
        if let recent = others.max(by: { $0.lastActive < $1.lastActive }) {
            splitTabID = recent.id
        } else {
            let current = selectedID
            let tab = newTab(url: URLResolver.homeURL)
            selectedID = current
            splitTabID = tab.id
        }
    }

    /// Klik kanan tab → "Buka di Sebelah Kanan".
    func openInSplit(_ tab: BrowserTab) {
        guard tab.id != selectedID else { return }
        splitTabID = tab.id
    }

    /// Jadikan tab kanan sebagai tab utama (kiri), dan sebaliknya.
    func swapSplit() {
        guard let split = splitTab else { return }
        select(split)
    }

    func closeSplit() {
        splitTabID = nil
    }
}

struct SplitPane: View {
    let manager: TabManager
    let tab: BrowserTab

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "rectangle.split.2x1").foregroundStyle(.secondary)
                Text(tab.title.isEmpty ? (tab.displayURL?.host() ?? tr("Tab Baru", "New Tab")) : tab.title)
                    .font(.caption)
                    .lineLimit(1)
                Spacer()
                Button {
                    tab.webView.goBack()
                } label: { Image(systemName: "chevron.left") }
                    .disabled(!tab.webView.canGoBack)
                    .help(tr("Kembali", "Back"))
                Button {
                    manager.swapSplit()
                } label: { Image(systemName: "arrow.left.arrow.right") }
                    .help(tr("Tukar kiri dan kanan (jadikan tab ini yang dikendalikan address bar)",
                             "Swap left and right (make this the tab the address bar controls)"))
                Button {
                    manager.closeSplit()
                } label: { Image(systemName: "xmark") }
                    .help(tr("Tutup split view (tabnya tetap ada) — ⇧⌘D", "Close split view (the tab stays open) — ⇧⌘D"))
            }
            .buttonStyle(.borderless)
            .controlSize(.small)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(nsColor: .windowBackgroundColor))
            Divider()
            ZStack {
                WebView(tab: tab)
                    .id(tab.id)
                if tab.displayURL == nil, !tab.isLoading {
                    Text(tr("Klik ⇄ untuk mengetik alamat di tab ini", "Click ⇄ to type an address in this tab"))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
